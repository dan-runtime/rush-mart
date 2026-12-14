extends RefCounted
## Discreet RFC 5545 .ics reminder exporter for iPhone Safari and desktop.
## By default every alert is anonymous ("Store Check-In #NN"), so nothing a player
## typed can show on a lock screen. Tab names and amounts are exported only when
## the player opts in. Private manager notes are never exported.

const DISCREET_DESCRIPTION := "Your shop has a scheduled monthly task."
const MAX_LINE_OCTETS := 75

static func escape_ics(text: String) -> String:
	return text.replace("\\", "\\\\").replace(";", "\\;").replace(",", "\\,").replace("\r\n", "\\n").replace("\n", "\\n").replace("\r", "\\n")

static func days_in_month(year: int, month: int) -> int:
	if month == 2: return 29 if year % 4 == 0 and (year % 100 != 0 or year % 400 == 0) else 28
	return 30 if month in [4, 6, 9, 11] else 31

## Monthly rule that lands on the last day of shorter months instead of skipping them.
static func rrule_for(day: int) -> String:
	match clampi(day, 1, 31):
		29: return "RRULE:FREQ=MONTHLY;BYMONTHDAY=28,29;BYSETPOS=-1"
		30: return "RRULE:FREQ=MONTHLY;BYMONTHDAY=28,29,30;BYSETPOS=-1"
		31: return "RRULE:FREQ=MONTHLY;BYMONTHDAY=-1"
	return "RRULE:FREQ=MONTHLY;BYMONTHDAY=%d" % clampi(day, 1, 31)

## Folds one content line to at most 75 UTF-8 octets per physical line. Continuation
## lines start with a single space and a multi-byte character is never split.
static func fold_line(line: String) -> String:
	var out := ""
	var current := ""
	var octets := 0
	for i in line.length():
		var ch := line[i]
		var size := ch.to_utf8_buffer().size()
		if octets + size > MAX_LINE_OCTETS:
			out += current + "\r\n"
			current = " "
			octets = 1
		current += ch
		octets += size
	return out + current

static func tab_uid(tab: Dictionary, index: int) -> String:
	var uid := str(tab.get("uid", ""))
	if uid == "": uid = "tab-%d-%d" % [index, int(tab.get("day", 1))]
	var safe := ""
	for i in uid.length():
		var ch := uid[i]
		safe += ch if (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or ch in ["_", "-"] else "-"
	return safe

## Stable anonymous number for a tab: taken from its uid, so it does not change
## when the Clipboard is reordered or a single tab is exported on its own.
static func check_in_number(tab: Dictionary, index: int) -> int:
	var parts := str(tab.get("uid", "")).split("_")
	if parts.size() == 3 and parts[1].is_valid_int() and parts[1].to_int() >= 0: return parts[1].to_int() + 1
	return index + 1

static func summary_for(tab: Dictionary, index: int, include_details := false) -> String:
	if include_details: return "Rush Mart 24/7 · " + str(tab.get("title", "Store Tab"))
	return "Rush Mart 24/7 · Store Check-In #%02d" % check_in_number(tab, index)

static func description_for(tab: Dictionary, include_details := false) -> String:
	if include_details: return "Monthly store check-in · %d C · Day %d" % [int(tab.get("amount", 0)), int(tab.get("day", 1))]
	return DISCREET_DESCRIPTION

## local_now / utc_now accept Time datetime dictionaries so tests can pin the date.
static func build_ics(tabs: Array, include_details := false, local_now := {}, utc_now := {}) -> String:
	if local_now.is_empty(): local_now = Time.get_datetime_dict_from_system(false)
	if utc_now.is_empty(): utc_now = Time.get_datetime_dict_from_system(true)
	var year: int = int(local_now.year)
	var month: int = int(local_now.month)
	var last_day := days_in_month(year, month)
	var stamp := "%04d%02d%02dT%02d%02d%02dZ" % [int(utc_now.year), int(utc_now.month), int(utc_now.day),
		int(utc_now.get("hour", 0)), int(utc_now.get("minute", 0)), int(utc_now.get("second", 0))]
	var lines: Array[String] = [
		"BEGIN:VCALENDAR",
		"VERSION:2.0",
		"PRODID:-//Rush Mart 24-7//Store Reminders//EN",
		"CALSCALE:GREGORIAN",
		"X-WR-CALNAME:Rush Mart 24/7 Store Schedule"
	]
	for i in tabs.size():
		var tab: Dictionary = tabs[i]
		var day: int = clampi(int(tab.get("day", 1)), 1, 31)
		var alert_day: int = clampi(int(tab.get("notice", day)), 1, day)
		var start_day := mini(alert_day, last_day)
		var title := escape_ics(summary_for(tab, i, include_details))
		lines.append("BEGIN:VEVENT")
		lines.append("UID:%s@rushmart247.local" % tab_uid(tab, i))
		lines.append("DTSTAMP:%s" % stamp)
		lines.append("DTSTART:%04d%02d%02dT090000" % [year, month, start_day])
		lines.append("DTEND:%04d%02d%02dT091500" % [year, month, start_day])
		lines.append(rrule_for(alert_day))
		lines.append("SUMMARY:%s" % title)
		lines.append("DESCRIPTION:%s" % escape_ics(description_for(tab, include_details)))
		lines.append("BEGIN:VALARM")
		lines.append("TRIGGER:-PT0M")
		lines.append("ACTION:DISPLAY")
		lines.append("DESCRIPTION:%s" % title)
		lines.append("END:VALARM")
		lines.append("END:VEVENT")
	lines.append("END:VCALENDAR")
	var out := ""
	for line: String in lines:
		out += fold_line(line) + "\r\n"
	return out

static func export_tabs(tabs: Array, include_details := false, filename := "rush_mart_reminders.ics") -> Dictionary:
	if tabs.is_empty():
		return {"ok": false, "message": "Add at least one store tab first."}
	var ics := build_ics(tabs, include_details)
	var kind := "named" if include_details else "discreet"
	var plural := "s" if tabs.size() != 1 else ""
	if OS.has_feature("web"):
		var b64 := Marshalls.utf8_to_base64(ics)
		var js := "(function(){var b=atob('%s');var a=new Uint8Array(b.length);for(var i=0;i<b.length;i++)a[i]=b.charCodeAt(i);var blob=new Blob([a],{type:'text/calendar;charset=utf-8'});var u=URL.createObjectURL(blob);var l=document.createElement('a');l.href=u;l.download='%s';document.body.appendChild(l);l.click();setTimeout(function(){URL.revokeObjectURL(u);l.remove();},1500);})();" % [b64, filename]
		JavaScriptBridge.eval(js)
		return {"ok": true, "message": "Opening iPhone Calendar import (%d %s reminder%s)!" % [tabs.size(), kind, plural]}
	var save_path := "user://" + filename
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "message": "Could not write reminder file."}
	f.store_string(ics)
	f.close()
	return {"ok": true, "path": save_path, "message": "Saved %d %s reminder%s to %s" % [tabs.size(), kind, plural, filename]}
