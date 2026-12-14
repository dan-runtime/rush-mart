extends RefCounted
## Menu / Recipe Mastery Book (1★ -> 5★) for Rush Mart 24/7.

const ITEMS := [
	{"id": "hot_coffee", "name": "Midnight Brew Coffee", "icon": "icon_coffee", "station": 1, "base_price": 48, "base_cost": 90, "desc": "Rich roasted pour-over for late-night regulars."},
	{"id": "iced_drink", "name": "Citrus Fizz Soda", "icon": "icon_drink", "station": 2, "base_price": 52, "base_cost": 100, "desc": "Crisp chilled soda straight from the 3-door chiller."},
	{"id": "grill_hotdog", "name": "Sizzling Grill Dog", "icon": "icon_hotdog", "station": 3, "base_price": 58, "base_cost": 115, "desc": "Toasted bun and smoky snap from the hot food bar."},
	{"id": "cup_ramen", "name": "Classic Cup Ramen", "icon": "icon_ramen", "station": 0, "base_price": 55, "base_cost": 110, "desc": "Steaming broth ready in three minutes flat."},
	{"id": "slushie", "name": "Neon Berry Slush", "icon": "icon_slurpee", "station": 4, "base_price": 62, "base_cost": 130, "desc": "Brain-freeze sweet swirl poured from the slush machine."},
	{"id": "midnight_bento", "name": "Midnight Bento Box", "icon": "icon_hotdog", "station": 5, "base_price": 68, "base_cost": 150, "desc": "Warm comfort meal packed for the graveyard shift."},
	{"id": "matcha_latte", "name": "Velvet Matcha Latte", "icon": "icon_coffee", "station": 6, "base_price": 74, "base_cost": 175, "desc": "Creamy whisked green tea topped with micro-foam."},
	{"id": "tonkotsu_ramen", "name": "Golden Tonkotsu Bowl", "icon": "icon_ramen", "station": 7, "base_price": 86, "base_cost": 210, "desc": "Signature slow-simmered broth worthy of a 5-star critic."}
]
const MAX_STARS := 5
const STARTER_STATION := 0
const COUNTER_SERVICE := ["hot_coffee"]

var game: Node

func _init(host: Node) -> void:
	game = host

func stars(item_id: String) -> int:
	return clampi(int(game.data.menu_stars.get(item_id, 1)), 1, MAX_STARS)

func item_by_id(item_id: String) -> Dictionary:
	for item: Dictionary in ITEMS:
		if item.id == item_id: return item
	return ITEMS[0]

func item_for_station(station: int) -> Dictionary:
	for item: Dictionary in ITEMS:
		if item.station == station: return item
	return ITEMS[station % ITEMS.size()]

func upgrade_cost(item_id: String) -> int:
	var item := item_by_id(item_id)
	var current := stars(item_id)
	return roundi(float(item.base_cost) * pow(1.75, current - 1))

func recipe_bonus_multiplier(item_id: String) -> float:
	var recipes: Array = game.data.recipes
	if item_id in ["cup_ramen", "tonkotsu_ramen"] and "Spicy Ramen" in recipes: return 1.20
	if item_id == "slushie" and "Berry Slurpee" in recipes: return 1.20
	if item_id in ["hot_coffee", "matcha_latte"] and "Iced Latte" in recipes: return 1.20
	if item_id in ["grill_hotdog", "midnight_bento"] and "Cheese Siopao" in recipes: return 1.20
	return 1.0

func sale_price(item_id: String) -> int:
	return sale_price_at(item_id, stars(item_id))

## Price at any star level, including the R&D recipe bonus, so previews match checkout.
func sale_price_at(item_id: String, star_count: int) -> int:
	var item := item_by_id(item_id)
	var s := clampi(star_count, 1, MAX_STARS)
	return roundi(float(item.base_price) * (1.0 + 0.28 * float(s - 1)) * recipe_bonus_multiplier(item_id))

## Shelf a shopper takes this order from, or -1 if it cannot be served right now.
## Counter-service items are also poured at the starter counter (station 0), so
## they are orderable from Day 1 before their own shelf is installed.
func serving_station(item_id: String, in_stock: Array) -> int:
	var station: int = int(item_by_id(item_id).station)
	if station in in_stock: return station
	if item_id in COUNTER_SERVICE and STARTER_STATION in in_stock: return STARTER_STATION
	return -1

func available_items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item: Dictionary in ITEMS:
		var st: int = int(item.station)
		# The starter shelf and counter-service items (coffee) are sold from Day 1,
		# matching serving_station(); everything else unlocks with its decor shelf.
		var unlocked: bool = st == STARTER_STATION or str(item.id) in COUNTER_SERVICE or (game.rooms.size() > 1 and game.rooms[1].shelves.has(st))
		if unlocked:
			out.append(item)
	return out if not out.is_empty() else [ITEMS[0], ITEMS[3]]

func total_stars() -> int:
	var total := 0
	for item: Dictionary in ITEMS:
		total += stars(item.id)
	return total

func stars_text(count: int) -> String:
	var out := ""
	for i in MAX_STARS:
		out += "★" if i < count else "☆"
	return out

func can_upgrade(item_id: String) -> bool:
	var current := stars(item_id)
	if current >= MAX_STARS: return false
	return game.data.recipe_scrolls > 0 or game.data.coins >= upgrade_cost(item_id)

func upgrade(item_id: String, use_scroll := false) -> bool:
	var current := stars(item_id)
	if current >= MAX_STARS: return false
	var item := item_by_id(item_id)
	if use_scroll and game.data.recipe_scrolls > 0:
		game.data.recipe_scrolls -= 1
	else:
		var cost := upgrade_cost(item_id)
		if game.data.coins < cost: return false
		game.data.coins -= cost
	game.data.menu_stars[item_id] = current + 1
	game.commit("upgrade", true)
	game.hud.toast("%s  %s" % [item.name, stars_text(current + 1)], "Sale price is now %d C per order!" % sale_price(item_id))
	return true

func upgrade_random_with_scroll() -> Dictionary:
	var candidates: Array[Dictionary] = []
	for item: Dictionary in ITEMS:
		if stars(item.id) < MAX_STARS:
			candidates.append(item)
	if candidates.is_empty():
		game.data.coins += 95
		return {"upgraded": false, "name": "All Menu Maxed!", "detail": "+95 C Mastery Bonus"}
	var chosen: Dictionary = candidates.pick_random()
	var next_star := stars(chosen.id) + 1
	game.data.menu_stars[chosen.id] = next_star
	return {"upgraded": true, "name": chosen.name, "detail": "Upgraded to %s!" % stars_text(next_star)}
