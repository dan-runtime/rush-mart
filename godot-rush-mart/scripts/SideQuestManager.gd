extends RefCounted
## Post-Gold & Mid-Game Regular Side-Quests (6 Neighborhood Character Requests with Permanent Perks).

const REQUESTS := [
	{"id": "nurse_brew", "regular": "Night-Shift Nurse", "sprite": "customer_3",
		"title": "Serve 3 Midnight Brew Coffees (2★+)", "goal": 3, "coins": 250, "tickets": 2,
		"perk": "+5% Midnight checkout bonus", "coin_pct": 5, "tip_pct": 0},
	{"id": "otaku_broth", "regular": "Ramen Otaku", "sprite": "customer_vip",
		"title": "Discover Spicy Ramen & reach 3★ Cup Ramen", "goal": 2, "coins": 350, "tickets": 2,
		"perk": "+5% all checkout coins", "coin_pct": 5, "tip_pct": 0},
	{"id": "cat_couture", "regular": "Stray Cat Whisperer", "sprite": "customer_1",
		"title": "Pet Mochi 3 times & equip a Cat Outfit", "goal": 4, "coins": 220, "tickets": 2,
		"perk": "+5% floor tip chance", "coin_pct": 0, "tip_pct": 5},
	{"id": "scooter_streak", "regular": "Scooter Delivery Ace", "sprite": "customer_2",
		"title": "Complete 3 Scooter Delivery Orders", "goal": 3, "coins": 400, "tickets": 3,
		"perk": "+5% all checkout coins", "coin_pct": 5, "tip_pct": 0},
	{"id": "vinyl_groove", "regular": "Lo-Fi Vinyl Collector", "sprite": "customer_2",
		"title": "Use Street Promote 5 times & trigger 2 Rushes", "goal": 7, "coins": 300, "tickets": 2,
		"perk": "+4% all checkout coins", "coin_pct": 4, "tip_pct": 0},
	{"id": "critic_seal", "regular": "Pickiest Food Critic", "sprite": "customer_vip",
		"title": "Earn a 3.5★ Store Rating from the Critic", "goal": 35, "coins": 600, "tickets": 4,
		"perk": "Neighborhood Legend (+8% coins)", "coin_pct": 8, "tip_pct": 0}
]

var game: Node

func _init(host: Node) -> void:
	game = host

func is_claimed(req_id: String) -> bool:
	return req_id in game.data.side_quests_claimed

func progress(req: Dictionary) -> int:
	var d: Variant = game.data
	match str(req.id):
		"nurse_brew": return mini(3, int(d.coffees_2star_served))
		"otaku_broth":
			var p := 0
			if "Spicy Ramen" in d.recipes: p += 1
			if game.menu.stars("cup_ramen") >= 3: p += 1
			return p
		"cat_couture":
			return mini(3, int(d.mochi_pets)) + (1 if str(d.equipped_outfit) != "" else 0)
		"scooter_streak": return mini(3, int(d.deliveries_done))
		"vinyl_groove": return mini(5, int(d.promos_used)) + mini(2, int(d.fevers_triggered))
		"critic_seal": return mini(35, roundi(float(d.store_stars) * 10.0))
	return 0

func is_ready(req: Dictionary) -> bool:
	return not is_claimed(str(req.id)) and progress(req) >= int(req.goal)

func any_ready() -> bool:
	for req: Dictionary in REQUESTS:
		if is_ready(req): return true
	return false

func next_active() -> Dictionary:
	for req: Dictionary in REQUESTS:
		if is_ready(req): return req
	for req: Dictionary in REQUESTS:
		if not is_claimed(str(req.id)): return req
	return {}

func claimed_count() -> int:
	return game.data.side_quests_claimed.size()

func coin_multiplier() -> float:
	var pct := 0
	for req: Dictionary in REQUESTS:
		if is_claimed(str(req.id)):
			pct += int(req.coin_pct)
	return 1.0 + float(pct) / 100.0

func tip_bonus_chance() -> float:
	var pct := 0
	for req: Dictionary in REQUESTS:
		if is_claimed(str(req.id)):
			pct += int(req.tip_pct)
	return float(pct) / 100.0

func claim(req_id: String) -> bool:
	for req: Dictionary in REQUESTS:
		if str(req.id) != req_id: continue
		if not is_ready(req): return false
		game.data.side_quests_claimed.append(req_id)
		game.data.coins += int(req.coins)
		game.data.tickets += int(req.tickets)
		game.data.story_xp += 75
		game.commit("fever", true)
		game.hud.toast("%s Request Done!" % str(req.regular), "+%d C · +%d Tickets · %s" % [int(req.coins), int(req.tickets), str(req.perk)], true)
		return true
	return false
