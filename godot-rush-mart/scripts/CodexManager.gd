extends RefCounted
## Customer & Memento Codex (16 Neighborhood Regulars) — data-driven bonuses & favorite orders.

const REGULARS := [
	{"id": "med_student", "name": "Sleepy Med Student", "sprite": "customer_1", "tint": Color("#FFFFFF"),
		"fav": "hot_coffee", "bio": "Pulling an all-nighter with flashcards and triple espresso.",
		"hint": "Unlocked from Day 1", "req": {}, "memento": "Highlighter Set", "coin_pct": 2, "tip_pct": 0},
	{"id": "taxi_uncle", "name": "Midnight Taxi Uncle", "sprite": "customer_2", "tint": Color("#FFE8C8"),
		"fav": "cup_ramen", "bio": "Knows every shortcut in town and swears by hot broth at 2 AM.",
		"hint": "Unlocked from Day 1", "req": {}, "memento": "Lucky Air Freshener", "coin_pct": 2, "tip_pct": 0},
	{"id": "skateboard_kid", "name": "Skateboard Kid", "sprite": "customer_3", "tint": Color("#D8F5FF"),
		"fav": "iced_drink", "bio": "Does kickflips outside the automatic doors before grabbing a soda.",
		"hint": "Unlocked from Day 1", "req": {}, "memento": "Sticker Bomb Deck", "coin_pct": 0, "tip_pct": 2},
	{"id": "cat_whisperer", "name": "Stray Cat Whisperer", "sprite": "customer_1", "tint": Color("#FFE0EC"),
		"fav": "grill_hotdog", "bio": "Always carries extra treats in her tote bag for Mochi.",
		"hint": "Unlocked from Day 1", "req": {}, "memento": "Yarn Ball Keychain", "coin_pct": 0, "tip_pct": 2},
	{"id": "night_nurse", "name": "Night-Shift Nurse", "sprite": "customer_3", "tint": Color("#E3FFE8"),
		"fav": "hot_coffee", "bio": "Stops by after rounds for quiet lo-fi beats and a warm cup.",
		"hint": "Upgrade Coffee to 2★", "req": {"menu": ["hot_coffee", 2]}, "memento": "Pastel Stethoscope Pin", "coin_pct": 3, "tip_pct": 0},
	{"id": "vinyl_collector", "name": "Lo-Fi Vinyl Collector", "sprite": "customer_2", "tint": Color("#EDE0FF"),
		"fav": "iced_drink", "bio": "Hunts rare midnight jazz records and loves our chill playlist.",
		"hint": "Install 3-Door Chiller", "req": {"decor": 0}, "memento": "Mini Turntable Charm", "coin_pct": 3, "tip_pct": 0},
	{"id": "retired_baker", "name": "Retired Baker", "sprite": "customer_2", "tint": Color("#FFF1D0"),
		"fav": "grill_hotdog", "bio": "Inspects every steamed bun with a gentle, approving nod.",
		"hint": "Install Hot Food Bar", "req": {"decor": 4}, "memento": "Brass Whisk", "coin_pct": 3, "tip_pct": 0},
	{"id": "slush_gamer", "name": "Arcade Speedrunner", "sprite": "customer_3", "tint": Color("#D6ECFF"),
		"fav": "slushie", "bio": "Claims blue-berry slush improves reaction speed by 14%.",
		"hint": "Install Slush Machine", "req": {"decor": 5}, "memento": "8-Bit Token", "coin_pct": 0, "tip_pct": 3},
	{"id": "rainy_poet", "name": "Rainy-Day Poet", "sprite": "customer_1", "tint": Color("#E4E8FF"),
		"fav": "matcha_latte", "bio": "Writes haiku on receipts whenever drizzle hits the glass.",
		"hint": "Install Grocery Cabinet", "req": {"decor": 3}, "memento": "Fountain Pen", "coin_pct": 3, "tip_pct": 0},
	{"id": "ramen_otaku", "name": "Ramen Otaku", "sprite": "customer_vip", "tint": Color("#FFE5C2"),
		"fav": "cup_ramen", "bio": "Rates broth richness on a 100-point scale in a tiny notebook.",
		"hint": "Unlock Ramen Corner", "req": {"decor": 1}, "memento": "Gold Chopsticks", "coin_pct": 4, "tip_pct": 0},
	{"id": "gym_regular", "name": "5 AM Gym Regular", "sprite": "customer_2", "tint": Color("#DFFFE0"),
		"fav": "midnight_bento", "bio": "Always asks how many grams of protein are in the bento.",
		"hint": "Upgrade Cup Ramen to 2★", "req": {"menu": ["cup_ramen", 2]}, "memento": "Mini Kettlebell", "coin_pct": 3, "tip_pct": 0},
	{"id": "freelance_coder", "name": "Indie Game Dev", "sprite": "customer_3", "tint": Color("#F4E2FF"),
		"fav": "slushie", "bio": "Debugs shaders at 3 AM fueled entirely by neon slushies.",
		"hint": "Install Cup Noodles Aisle", "req": {"decor": 8}, "memento": "Mechanical Keycap", "coin_pct": 0, "tip_pct": 3},
	{"id": "flower_florist", "name": "Early-Bird Florist", "sprite": "customer_1", "tint": Color("#FFE6F0"),
		"fav": "matcha_latte", "bio": "Leaves a fresh daisy by the register before sunrise.",
		"hint": "Install Bench & Cat Spot", "req": {"decor": 7}, "memento": "Pressed Sakura", "coin_pct": 0, "tip_pct": 4},
	{"id": "delivery_ace", "name": "Scooter Delivery Ace", "sprite": "customer_2", "tint": Color("#FFF5C4"),
		"fav": "midnight_bento", "bio": "Fastest rider in the district—never spills a single drop of soup.",
		"hint": "Complete 1 Delivery Order", "req": {"deliveries": 1}, "memento": "Helmet Wing Badge", "coin_pct": 4, "tip_pct": 0},
	{"id": "street_musician", "name": "Acoustic Busker", "sprite": "customer_vip", "tint": Color("#E0F7FF"),
		"fav": "hot_coffee", "bio": "Hums warm chords on the corner bench after closing time.",
		"hint": "Reach 2.5★ Store Rating", "req": {"stars": 2.5}, "memento": "Guitar Pick", "coin_pct": 5, "tip_pct": 0},
	{"id": "food_critic", "name": "Pickiest Food Critic", "sprite": "customer_vip", "tint": Color("#FFF0B8"),
		"fav": "tonkotsu_ramen", "bio": "Feared by megamarts, secretly adores our cozy corner shop.",
		"hint": "Reach 3.0★ Store Rating", "req": {"stars": 3.0}, "memento": "Golden Tasting Spoon", "coin_pct": 6, "tip_pct": 0}
]
const MEMENTO_VISITS := 3
const NIGHT_OWL_BIAS := 0.30

var game: Node

func _init(host: Node) -> void:
	game = host

func by_id(regular_id: String) -> Dictionary:
	for reg: Dictionary in REGULARS:
		if reg.id == regular_id: return reg
	return REGULARS[0]

static func bonus_text(reg: Dictionary) -> String:
	var cp: int = int(reg.get("coin_pct", 0))
	var tp: int = int(reg.get("tip_pct", 0))
	if cp > 0 and tp > 0: return "+%d%% coins · +%d%% tips" % [cp, tp]
	if tp > 0: return "+%d%% tip chance" % tp
	return "+%d%% checkout coins" % cp

func is_unlocked(reg: Dictionary) -> bool:
	var req: Dictionary = reg.req
	if req.is_empty(): return true
	if req.has("decor"):
		var idx: int = int(req.decor)
		if idx < game.data.decor.size() and not game.data.decor[idx]: return false
	if req.has("menu"):
		var pair: Array = req.menu
		if game.menu.stars(str(pair[0])) < int(pair[1]): return false
	if req.has("deliveries") and game.data.deliveries_done < int(req.deliveries):
		return false
	if req.has("stars") and game.data.store_stars < float(req.stars):
		return false
	return true

func visits(regular_id: String) -> int:
	return int(game.data.codex_visits.get(regular_id, 0))

func is_discovered(regular_id: String) -> bool:
	return visits(regular_id) > 0

func has_memento(regular_id: String) -> bool:
	return regular_id in game.data.codex_mementos

func discovered_count() -> int:
	var count := 0
	for reg: Dictionary in REGULARS:
		if is_discovered(reg.id): count += 1
	return count

func memento_count() -> int:
	return game.data.codex_mementos.size()

func coin_multiplier() -> float:
	var pct := 0
	for reg_id: String in game.data.codex_mementos:
		pct += int(by_id(reg_id).get("coin_pct", 0))
	return 1.0 + float(pct) / 100.0

func tip_bonus_chance() -> float:
	var pct := 0
	for reg_id: String in game.data.codex_mementos:
		pct += int(by_id(reg_id).get("tip_pct", 0))
	return minf(0.35, float(pct) / 100.0)

func pick_visitor() -> Dictionary:
	var pool: Array[Dictionary] = []
	var undiscovered: Array[Dictionary] = []
	for reg: Dictionary in REGULARS:
		if is_unlocked(reg):
			pool.append(reg)
			if not is_discovered(reg.id):
				undiscovered.append(reg)
	if not undiscovered.is_empty() and randf() < 0.65:
		return undiscovered.pick_random()
	if pool.is_empty():
		return REGULARS[0]
	# Simulated midnight draws a few more Night Owls through the door.
	if game.is_sim_midnight() and randf() < NIGHT_OWL_BIAS:
		var owls: Array[Dictionary] = []
		for reg: Dictionary in pool:
			if str(reg.id) in game.NIGHT_OWLS: owls.append(reg)
		if not owls.is_empty(): return owls.pick_random()
	return pool.pick_random()

func record_visit(regular_id: String, fav_served := false) -> Dictionary:
	var reg := by_id(regular_id)
	var prev := visits(regular_id)
	var next := prev + 1
	game.data.codex_visits[regular_id] = next
	var new_discovery := prev == 0
	var new_memento := false
	if next >= MEMENTO_VISITS and not has_memento(regular_id):
		game.data.codex_mementos.append(regular_id)
		new_memento = true
	var result := {"new_discovery": new_discovery, "new_memento": new_memento, "regular": reg}
	if game.tutorial.is_active(): return result
	if new_discovery:
		var desc := "You remembered my 2★ coffee! I'll be back every shift." if regular_id == "night_nurse" else "%s · Loves %s" % [reg.bio, game.menu.item_by_id(reg.fav).name]
		game.hud.toast("NEW REGULAR: %s!" % reg.name, desc, true)
	elif new_memento:
		var gift_msg := "Nurse gifted her Pastel Stethoscope Pin (%s)!" % bonus_text(reg) if regular_id == "night_nurse" else "%s gifted %s (%s)" % [reg.name, reg.memento, bonus_text(reg)]
		game.hud.toast("MEMENTO UNLOCKED!", gift_msg, true)
	elif fav_served and regular_id == "night_nurse":
		game.hud.toast("Night-Shift Nurse", "Best 2★ Midnight Brew in town! (+20% Favorite Tip)")
	return result
