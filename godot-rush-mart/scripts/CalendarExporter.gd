extends RefCounted
## Stealth RFC 5545 .ics Calendar Reminder Exporter for iPhone Safari & Desktop.
## Strictly uses only stealth store tab titles and due days — NEVER exports private notes or real-world lender names.

static func escape_ics(text: String) -> String:
	return text.replace("\\", "\\\\").replace(";", "\\;").replace(",", "\\,").replace("\n", "\\n")

static func build_ics(tabs: Array) -> String:
	var now := Time.get_date_dict_from_system()
	var year: int = int(now.year)
	var month: int = int(now.month)
	var lines: Array[String] = [
		"BEGIN:VCALENDAR",
		"VERSION:2.0",
		"PRODID:-//Rush Mart 24-7//Store Reminders//EN",
		"CALSCALE:GREGORIAN",
		"X-WR-CALNAME:Rush Mart 24/7 Store Schedule"
	]
	for i in tabs.size():
		var tab: Dictionary = tabs[i]
		var day: int = clampi(int(tab.get("day", 1)), 1, 28)
		var notice: int = clampi(int(tab.get("notice", day)), 1, day)
		var start_day := mini(notice, 28)
		var dtstart := "%04d%02d%02dT090000" % [year, month, start_day]
		var dtend := "%04d%02d%02dT091500" % [year, month, start_day]
		var title := escape_ics("Rush Mart 24/7 · " + str(tab.get("title", "Store Tab")))
		var desc := escape_ics("Monthly store check-in · %d C · Day %d" % [int(tab.get("amount", 0)), int(tab.get("day", 1))])
		lines.append("BEGIN:VEVENT")
		lines.append("UID:rushmart-tab-%d-%d@rushmart247.local" % [i, int(tab.get("day", 1))])
		lines.append("DTSTAMP:%04d%02d%02dT080000Z" % [year, month, int(now.day)])
		lines.append("DTSTART:%s" % dtstart)
		lines.append("DTEND:%s" % dtend)
		lines.append("RRULE:FREQ=MONTHLY;BYMONTHDAY=%d" % start_day)
		lines.append("SUMMARY:%s" % title)
		lines.append("DESCRIPTION:%s" % desc)
		lines.append("BEGIN:VALARM")
		lines.append("TRIGGER:-PT0M")
		lines.append("ACTION:DISPLAY")
		lines.append("DESCRIPTION:%s" % title)
		lines.append("END:VALARM")
		lines.append("END:VEVENT")
	lines.append("END:VCALENDAR")
	return "\r\n".join(lines) + "\r\n"

static func export_tabs(tabs: Array, filename := "rush_mart_reminders.ics") -> Dictionary:
	if tabs.is_empty():
		return {"ok": false, "message": "Add at least one store tab first."}
	var ics := build_ics(tabs)
	if OS.has_feature("web"):
		var b64 := Marshalls.utf8_to_base64(ics)
		var js := "(function(){var b=atob('%s');var a=new Uint8Array(b.length);for(var i=0;i<b.length;i++)a[i]=b.charCodeAt(i);var blob=new Blob([a],{type:'text/calendar;charset=utf-8'});var u=URL.createObjectURL(blob);var l=document.createElement('a');l.href=u;l.download='%s';document.body.appendChild(l);l.click();setTimeout(function(){URL.revokeObjectURL(u);l.remove();},1500);})();" % [b64, filename]
		JavaScriptBridge.eval(js)
		return {"ok": true, "message": "Opening iPhone Calendar import (%d stealth reminder%s)!" % [tabs.size(), "s" if tabs.size() != 1 else ""]}
	var save_path := "user://" + filename
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "message": "Could not write reminder file."}
	f.store_string(ics)
	f.close()
	return {"ok": true, "path": save_path, "message": "Saved %d stealth reminder%s to %s" % [tabs.size(), "s" if tabs.size() != 1 else "", filename]}
