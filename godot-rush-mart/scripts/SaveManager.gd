extends RefCounted

const PATH := "user://rush_mart_cozy_save.json"
const TABS := [
	["Store Power & Coolers", 5000, 7, "Keep the cold aisle running."],
	["POS & Store Wi-Fi", 1699, 8, "For the register and the shop connection."],
	["Supplier Tab #1", 250, 18, "Set aside the snack delivery allotment."],
	["Express Restock A", 100, 23, "First of two restock tabs today."],
	["Express Restock B", 40, 23, "Second of two restock tabs today."],
	["Supplier Tab #3", 140, 27, "For the drinks delivery."],
	["Store Expansion Reserve", 5000, 28, "Check the expansion reserve."],
	["Supplier Tab #4", 70, 30, "For the coffee delivery."],
	["Store Space Lease", 10000, 31, "Set aside the space costs on Dec 26."]
]

var ftue_version := 1
var ftue_step := "prologue"
var ftue_completed := false
var ftue_skipped := false
var ftue_tip_pending := false
var ftue_features_seen: Array = []
var independent_sales := 0
var low_stock_tipped := false
var coins := 150
var customers_served := 0
var decor := [false, false, false, false, false, false, false, false, false, false, false, false, false]
var staff := [0, 0, 0, 0]
var stock := [6, 6, 6, 6, 6, 6, 6, 6]
var sound_enabled := true
var expenses: Array = []
var board := ["", "", "", "", "", "", "", "", "", "", "", ""]
var bag: Array = []
var parts := {}
var recipes: Array = []
var crates := 3
var cafe_rating := 0
var crate_ready := {}
var story_step := 0
var story_xp := 0
var story_pending := 0
var mochi_petted := false
var tabs_ever_settled := 0
var last_played_unix := 0
var offline_coins := 0
var offline_seconds := 0
var tickets := 2
var daily_streak := 0
var last_daily_date := ""
var gacha_pity := 0
var gacha_pulls := 0
var mochi_outfits: Array = []
var equipped_outfit := ""
var charms: Array = []
var recipe_scrolls := 0
var menu_stars := {}
var codex_visits := {}
var codex_mementos: Array = []
var store_stars := 1.0
var deliveries_done := 0
var fevers_triggered := 0
var coffees_2star_served := 0
var mochi_pets := 0
var promos_used := 0
var side_quests_claimed: Array = []
var lighting_mode := 0
var monthly_tab_rewards := {}
var tab_seq := 0
var ics_include_details := false
var sim_phase := 0.12
var post_gold_count := 0
var post_gold_progress := 0
var last_custom_bonus_date := ""
var persist := true
var path := PATH

func taken_uids(tabs: Array) -> Dictionary:
	var taken := {}
	for tab: Variant in tabs:
		if tab is Dictionary and str(tab.get("uid", "")) != "": taken[str(tab.uid)] = true
	return taken

## Every Clipboard tab owns a persistent uid. The counter only moves forward, so
## reordering, editing or deleting tabs never hands an old uid to another tab.
func next_tab_uid(day: int, taken: Dictionary) -> String:
	var uid := "tab_%d_%d" % [tab_seq, day]
	tab_seq += 1
	while taken.has(uid):
		uid = "tab_%d_%d" % [tab_seq, day]
		tab_seq += 1
	return uid

## The counter part of a "tab_<n>_<day>" uid, or -1 for any other shape.
static func uid_number(uid: String) -> int:
	var parts := uid.split("_")
	if parts.size() == 3 and parts[0] == "tab" and parts[1].is_valid_int(): return maxi(-1, parts[1].to_int())
	return -1

func make_tab(title: String, amount: int, day: int, note: String, authored := false, uid := "") -> Dictionary:
	if uid == "": uid = next_tab_uid(day, taken_uids(expenses))
	return {"uid": uid, "title": title, "amount": amount, "day": day, "note": note, "settled": false, "settled_month": "", "notice": day, "authored": authored}

func _init(load_disk := true, save_path := PATH) -> void:
	persist = load_disk
	path = save_path
	for row in TABS:
		expenses.append(make_tab(row[0], row[1], row[2], row[3], true))
	expenses.back()["notice"] = 26
	if not persist:
		return
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(candidate))
		if parsed is Dictionary:
			restore(parsed)
			break

static func month_key() -> String:
	var now := Time.get_date_dict_from_system()
	return "%04d-%02d" % [now.year, now.month]

func erase() -> Error:
	if not persist: return OK
	# Remove fallback copies first so a reload cannot recover the old shop.
	for candidate: String in [path + ".tmp", path + ".bak", path]:
		if not FileAccess.file_exists(candidate): continue
		var result := DirAccess.remove_absolute(candidate)
		if result != OK: return result
	if OS.has_feature("web"): JavaScriptBridge.force_fs_sync()
	return OK

func restore(data: Dictionary) -> void:
	var legacy := not data.has("ftue_version") and not data.has("ftue_step")
	ftue_version = 1
	ftue_skipped = bool(data.get("ftue_skipped", false))
	ftue_completed = legacy or ftue_skipped or bool(data.get("ftue_completed", false))
	ftue_step = "free_play" if ftue_completed else str(data.get("ftue_step", "prologue"))
	ftue_tip_pending = not ftue_completed and bool(data.get("ftue_tip_pending", false))
	ftue_features_seen = ["all"] if legacy or ftue_skipped else []
	if not legacy and not ftue_skipped and data.get("ftue_features_seen") is Array:
		ftue_features_seen = data.ftue_features_seen.duplicate()
	independent_sales = maxi(0, int(data.get("independent_sales", 0)))
	low_stock_tipped = bool(data.get("low_stock_tipped", false))
	coins = maxi(0, int(data.get("coins", coins)))
	customers_served = maxi(0, int(data.get("customers_served", 0)))
	story_step = clampi(int(data.get("story_step", 0)), 0, 10)
	story_xp = maxi(0, int(data.get("story_xp", 0)))
	story_pending = clampi(int(data.get("story_pending", 0 if story_step == 0 else -1)), -1, 4)
	var max_scene := 4 if story_step == 10 else (3 if story_step >= 8 else (2 if story_step >= 6 else (1 if story_step >= 3 else 0)))
	if story_pending > max_scene: story_pending = -1
	mochi_petted = bool(data.get("mochi_petted", false))
	last_played_unix = maxi(0, int(data.get("last_played_unix", 0)))
	offline_coins = maxi(0, int(data.get("offline_coins", 0)))
	offline_seconds = clampi(int(data.get("offline_seconds", 0)), 0, 28800)
	tickets = maxi(0, int(data.get("tickets", 2)))
	daily_streak = clampi(int(data.get("daily_streak", 0)), 0, 7)
	last_daily_date = str(data.get("last_daily_date", ""))
	gacha_pity = clampi(int(data.get("gacha_pity", 0)), 0, 10)
	gacha_pulls = maxi(0, int(data.get("gacha_pulls", 0)))
	if data.get("mochi_outfits") is Array: mochi_outfits = data.mochi_outfits
	equipped_outfit = str(data.get("equipped_outfit", ""))
	if data.get("charms") is Array: charms = data.charms
	recipe_scrolls = maxi(0, int(data.get("recipe_scrolls", 0)))
	if data.get("menu_stars") is Dictionary: menu_stars = data.menu_stars
	if data.get("codex_visits") is Dictionary: codex_visits = data.codex_visits
	if data.get("codex_mementos") is Array: codex_mementos = data.codex_mementos
	store_stars = clampf(float(data.get("store_stars", 1.0)), 1.0, 5.0)
	deliveries_done = maxi(0, int(data.get("deliveries_done", 0)))
	fevers_triggered = maxi(0, int(data.get("fevers_triggered", 0)))
	coffees_2star_served = maxi(0, int(data.get("coffees_2star_served", 0)))
	mochi_pets = maxi(0, int(data.get("mochi_pets", 0)))
	promos_used = maxi(0, int(data.get("promos_used", 0)))
	if data.get("side_quests_claimed") is Array: side_quests_claimed = data.side_quests_claimed
	lighting_mode = clampi(int(data.get("lighting_mode", 0)), 0, 3)
	if data.get("monthly_tab_rewards") is Dictionary: monthly_tab_rewards = data.monthly_tab_rewards
	ics_include_details = bool(data.get("ics_include_details", false))
	sim_phase = fposmod(float(data.get("sim_phase", sim_phase)), 1.0)
	post_gold_count = maxi(0, int(data.get("post_gold_count", 0)))
	post_gold_progress = maxi(0, int(data.get("post_gold_progress", 0)))
	last_custom_bonus_date = str(data.get("last_custom_bonus_date", ""))
	sound_enabled = bool(data.get("sound_enabled", true))
	crates = maxi(0, int(data.get("crates", 3)))
	cafe_rating = clampi(int(data.get("cafe_rating", 0)), 0, 15)
	for key in ["decor", "staff", "stock", "board"]:
		var incoming: Variant = data.get(key)
		var current: Array = get(key)
		if incoming is Array:
			for i in mini(incoming.size(), current.size()):
				match key:
					"decor": current[i] = bool(incoming[i])
					"staff": current[i] = clampi(int(incoming[i]), 0, 3)
					"stock": current[i] = clampi(int(incoming[i]), 0, 12)
					"board": current[i] = str(incoming[i])
	if data.get("crate_ready") is Dictionary: crate_ready = data.crate_ready
	if data.get("bag") is Array: bag = data.bag
	if data.get("parts") is Dictionary: parts = data.parts
	if data.get("recipes") is Array: recipes = data.recipes
	tabs_ever_settled = 0
	var rows: Variant = data.get("expenses")
	if rows is Array:
		var loaded := []
		# Saved uids are kept. Tabs from older saves (or duplicates) are numbered in
		# file order, so the same save always migrates to the same uids.
		tab_seq = maxi(0, int(data.get("tab_seq", 0)))
		var taken := {}
		for row: Variant in rows:
			if row is Dictionary and str(row.get("uid", "")) != "": taken[str(row.uid)] = true
		for saved_uid: String in taken:
			tab_seq = maxi(tab_seq, uid_number(saved_uid) + 1)
		var kept := {}
		for row: Variant in rows:
			if row is Dictionary and row.has_all(["title", "amount", "day"]):
				var is_default := bool(row.get("authored", TABS.any(func(t: Array) -> bool: return t[0] == str(row.title))))
				var due_day := clampi(int(row.day), 1, 31)
				var uid := str(row.get("uid", ""))
				if uid == "" or kept.has(uid): uid = next_tab_uid(due_day, taken)
				kept[uid] = true
				taken[uid] = true
				var tab := make_tab(str(row.title), maxi(1, int(row.amount)), due_day, str(row.get("note", "")), is_default, uid)
				var was_settled := bool(row.get("settled", false))
				tabs_ever_settled += int(was_settled)
				tab.settled_month = str(row.get("settled_month", month_key() if was_settled else ""))
				tab.settled = tab.settled_month == month_key()
				tab.notice = clampi(int(row.get("notice", tab.day)), 1, tab.day)
				loaded.append(tab)
		expenses = loaded
	tabs_ever_settled = maxi(0, int(data.get("tabs_ever_settled", tabs_ever_settled)))

func save() -> void:
	last_played_unix = int(Time.get_unix_time_from_system())
	if not persist: return
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		push_warning("Store save is unavailable.")
		return
	file.store_string(JSON.stringify({
		"ftue_version": ftue_version, "ftue_step": ftue_step, "ftue_completed": ftue_completed,
		"ftue_skipped": ftue_skipped, "ftue_tip_pending": ftue_tip_pending,
		"ftue_features_seen": ftue_features_seen, "independent_sales": independent_sales,
		"low_stock_tipped": low_stock_tipped, "coins": coins, "customers_served": customers_served,
		"decor": decor, "staff": staff, "stock": stock, "sound_enabled": sound_enabled,
		"expenses": expenses, "board": board, "bag": bag, "parts": parts, "recipes": recipes,
		"crates": crates, "cafe_rating": cafe_rating, "crate_ready": crate_ready,
		"story_step": story_step, "story_xp": story_xp, "story_pending": story_pending,
		"mochi_petted": mochi_petted, "tabs_ever_settled": tabs_ever_settled,
		"last_played_unix": last_played_unix, "offline_coins": offline_coins, "offline_seconds": offline_seconds,
		"tickets": tickets, "daily_streak": daily_streak, "last_daily_date": last_daily_date,
		"gacha_pity": gacha_pity, "gacha_pulls": gacha_pulls, "mochi_outfits": mochi_outfits,
		"equipped_outfit": equipped_outfit, "charms": charms, "recipe_scrolls": recipe_scrolls,
		"menu_stars": menu_stars, "codex_visits": codex_visits, "codex_mementos": codex_mementos,
		"store_stars": store_stars, "deliveries_done": deliveries_done, "fevers_triggered": fevers_triggered,
		"coffees_2star_served": coffees_2star_served, "mochi_pets": mochi_pets, "promos_used": promos_used,
		"side_quests_claimed": side_quests_claimed, "lighting_mode": lighting_mode,
		"monthly_tab_rewards": monthly_tab_rewards, "tab_seq": tab_seq,
		"ics_include_details": ics_include_details, "sim_phase": sim_phase,
		"post_gold_count": post_gold_count, "post_gold_progress": post_gold_progress,
		"last_custom_bonus_date": last_custom_bonus_date}))
	file.flush()
	var err := file.get_error()
	file.close()
	if err != OK:
		push_warning("Store save could not be written.")
		return
	var dir := DirAccess.open("user://")
	var filename := path.get_file()
	if dir.file_exists(filename) and dir.rename(filename, filename + ".bak") != OK:
		push_warning("Could not rotate store save.")
		return
	if dir.rename(filename + ".tmp", filename) != OK:
		push_warning("Could not install store save.")
