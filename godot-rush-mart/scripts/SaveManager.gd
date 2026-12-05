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
var persist := true
var path := PATH

func make_tab(title: String, amount: int, day: int, note: String) -> Dictionary:
	return {"title": title, "amount": amount, "day": day, "note": note, "settled": false, "notice": day}

func _init(load_disk := true, save_path := PATH) -> void:
	persist = load_disk
	path = save_path
	for row in TABS:
		expenses.append(make_tab(row[0], row[1], row[2], row[3]))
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

func restore(data: Dictionary) -> void:
	coins = maxi(0, int(data.get("coins", coins)))
	customers_served = maxi(0, int(data.get("customers_served", 0)))
	sound_enabled = bool(data.get("sound_enabled", true))
	crates = maxi(0, int(data.get("crates", 3)))
	cafe_rating = clampi(int(data.get("cafe_rating", 0)), 0, 15)
	for key in ["decor", "staff", "stock", "board"]:
		var incoming: Variant = data.get(key)
		var current: Array = get(key)
		if incoming is Array and incoming.size() == current.size():
			for i in current.size():
				match key:
					"decor": current[i] = bool(incoming[i])
					"staff": current[i] = clampi(int(incoming[i]), 0, 3)
					"stock": current[i] = clampi(int(incoming[i]), 0, 12)
					"board": current[i] = str(incoming[i])
	if data.get("crate_ready") is Dictionary: crate_ready = data.crate_ready
	if data.get("bag") is Array: bag = data.bag
	if data.get("parts") is Dictionary: parts = data.parts
	if data.get("recipes") is Array: recipes = data.recipes
	var rows: Variant = data.get("expenses")
	if rows is Array:
		var loaded := []
		for row in rows:
			if row is Dictionary and row.has_all(["title", "amount", "day"]):
				var tab := make_tab(str(row.title), maxi(1, int(row.amount)), clampi(int(row.day), 1, 31), str(row.get("note", "")))
				tab.settled = bool(row.get("settled", false))
				tab.notice = clampi(int(row.get("notice", tab.day)), 1, tab.day)
				loaded.append(tab)
		if loaded.size() >= TABS.size():
			expenses = loaded

func save() -> void:
	if not persist: return
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		push_warning("Store save is unavailable.")
		return
	file.store_string(JSON.stringify({"coins": coins, "customers_served": customers_served,
		"decor": decor, "staff": staff, "stock": stock, "sound_enabled": sound_enabled,
		"expenses": expenses, "board": board, "bag": bag, "parts": parts, "recipes": recipes,
		"crates": crates, "cafe_rating": cafe_rating, "crate_ready": crate_ready}))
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
