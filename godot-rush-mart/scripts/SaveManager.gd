extends RefCounted

const PATH := "user://rush_mart_save.json"
const CATALOG := [
	["Turbo Barcode Scanner", 180], ["Siopao & Hotdog Steamer", 280],
	["Slurpee Freeze Machine", 400], ["Part-Time Cashier Helper", 550],
	["Auto-Restock Cart", 700], ["Neon 24/7 Storefront", 900]
]
const TABS := [
	["Store Power & Coolers", 5000, 7, "Monthly power allocation."],
	["POS & Store Wi-Fi", 1699, 8, "Connectivity allocation."],
	["Supplier Tab #1 (Snacks)", 250, 18, "Small supplier installment."],
	["Express Restock A", 100, 23, "First of two entries today."],
	["Express Restock B", 40, 23, "Second of two entries today."],
	["Supplier Tab #3 (Drinks)", 140, 27, "Beverage supplier installment."],
	["Store Expansion Loan", 5000, 28, "Monthly expansion installment."],
	["Supplier Tab #4 (Coffee)", 70, 30, "Coffee supplier installment."],
	["Store Space Lease", 10000, 31, "Reserve space costs on Dec 26."]
]
var coins := 150
var level := 1
var xp := 0
var customers_served := 0
var upgrades := [0, 0, 0, 0, 0, 0]
var expenses: Array = []
var sound_enabled := true

func make_tab(title: String, amount: int, day: int, note: String) -> Dictionary:
	return {"title": title, "amount": amount, "day": day, "note": note, "settled": false, "notice": day}

func _init() -> void:
	for row in TABS:
		expenses.append(make_tab(row[0], row[1], row[2], row[3]))
	expenses.back()["notice"] = 26
	var data: Variant
	for candidate in [PATH, PATH + ".bak"]:
		if FileAccess.file_exists(candidate):
			data = JSON.parse_string(FileAccess.get_file_as_string(candidate))
			if data is Dictionary:
				break
	if not data is Dictionary:
		return
	coins = maxi(0, int(data.get("coins", coins)))
	level = maxi(1, int(data.get("level", level)))
	xp = maxi(0, int(data.get("xp", xp)))
	customers_served = maxi(0, int(data.get("customers_served", 0)))
	sound_enabled = bool(data.get("sound_enabled", true))
	var saved: Variant = data.get("upgrades", [])
	if saved is Array:
		for i in mini(saved.size(), upgrades.size()):
			upgrades[i] = clampi(int(saved[i]), 0, 20)
	var rows: Variant = data.get("expenses")
	if rows is Array:
		var loaded := []
		for row in rows:
			if row is Dictionary and row.has_all(["title", "amount", "day"]):
				var tab := make_tab(str(row.title), maxi(1, int(row.amount)), clampi(int(row.day), 1, 31), str(row.get("note", "")))
				tab.settled = bool(row.get("settled", false))
				tab.notice = clampi(int(row.get("notice", tab.day)), 1, tab.day)
				loaded.append(tab)
		if not loaded.is_empty():
			expenses = loaded

func save() -> void:
	var file := FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	if file == null:
		push_warning("Store save is unavailable.")
		return
	file.store_string(JSON.stringify({"coins": coins, "level": level, "xp": xp,
		"customers_served": customers_served, "upgrades": upgrades, "expenses": expenses,
		"sound_enabled": sound_enabled}))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		push_warning("Store save could not be written.")
		return
	var dir := DirAccess.open("user://")
	var filename := PATH.get_file()
	if dir.file_exists(filename) and dir.rename(filename, filename + ".bak") != OK:
		push_warning("Could not rotate store save.")
		return
	if dir.rename(filename + ".tmp", filename) != OK:
		push_warning("Could not install store save.")
