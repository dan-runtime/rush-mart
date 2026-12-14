extends RefCounted
## Regular Side-Quests: 6 core character requests with permanent, explicitly scoped perks,
## followed by renewable Neighborhood Requests once all six are claimed.
## Perk scopes: "all_checkout" (every sale), "midnight_checkout" (only while the
## simulated clock is at midnight), "floor_tip_chance" (chance of a floor tip).

const REQUESTS := [
	{"id": "nurse_brew", "regular": "Night-Shift Nurse", "sprite": "customer_3",
		"title": "Serve 3 Midnight Brew Coffees (2★+)", "goal": 3, "coins": 250, "tickets": 2,
		"perk": "+5% Midnight checkout bonus", "scope": "midnight_checkout", "pct": 5},
	{"id": "otaku_broth", "regular": "Ramen Otaku", "sprite": "customer_vip",
		"title": "Discover Spicy Ramen & reach 3★ Cup Ramen", "goal": 2, "coins": 350, "tickets": 2,
		"perk": "+5% all checkout coins", "scope": "all_checkout", "pct": 5},
	{"id": "cat_couture", "regular": "Stray Cat Whisperer", "sprite": "customer_1",
		"title": "Pet Mochi 3 times & equip a Cat Outfit", "goal": 4, "coins": 220, "tickets": 2,
		"perk": "+5% floor tip chance", "scope": "floor_tip_chance", "pct": 5},
	{"id": "scooter_streak", "regular": "Scooter Delivery Ace", "sprite": "customer_2",
		"title": "Complete 3 Scooter Delivery Orders", "goal": 3, "coins": 400, "tickets": 3,
		"perk": "+5% all checkout coins", "scope": "all_checkout", "pct": 5},
	{"id": "vinyl_groove", "regular": "Lo-Fi Vinyl Collector", "sprite": "customer_2",
		"title": "Use Street Promote 5 times & trigger 2 Rushes", "goal": 7, "coins": 300, "tickets": 2,
		"perk": "+4% all checkout coins", "scope": "all_checkout", "pct": 4},
	{"id": "critic_seal", "regular": "Pickiest Food Critic", "sprite": "customer_vip",
		"title": "Earn a 3.5★ Store Rating from the Critic", "goal": 35, "coins": 600, "tickets": 4,
		"perk": "Neighborhood Legend (+8% coins)", "scope": "all_checkout", "pct": 8}
]
## Renewable post-Gold orders. They rotate in this order forever; progress only
## counts the event named by "kind" while that order is the active one.
const NEIGHBORHOOD_ORDERS := [
	{"kind": "serve", "title": "Serve 10 shoppers", "goal": 10, "coins": 180, "tickets": 1},
	{"kind": "favorite", "title": "Serve 3 Favorite orders", "goal": 3, "coins": 220, "tickets": 1},
	{"kind": "delivery", "title": "Complete 2 Scooter Deliveries", "goal": 2, "coins": 260, "tickets": 1}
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
	return post_gold_ready()

func next_active() -> Dictionary:
	for req: Dictionary in REQUESTS:
		if is_ready(req): return req
	for req: Dictionary in REQUESTS:
		if not is_claimed(str(req.id)): return req
	return {}

func claimed_count() -> int:
	return game.data.side_quests_claimed.size()

func scope_pct(scope: String) -> int:
	var pct := 0
	for req: Dictionary in REQUESTS:
		if str(req.scope) == scope and is_claimed(str(req.id)):
			pct += int(req.pct)
	return pct

func all_checkout_multiplier() -> float:
	return 1.0 + float(scope_pct("all_checkout")) / 100.0

## Extra multiplier that exists only at simulated midnight. Callers must gate it
## on game.is_sim_midnight(); checkout_multiplier() does that for them.
func midnight_checkout_multiplier() -> float:
	return 1.0 + float(scope_pct("midnight_checkout")) / 100.0

func checkout_multiplier() -> float:
	var mult := all_checkout_multiplier()
	if game.is_sim_midnight(): mult *= midnight_checkout_multiplier()
	return mult

func tip_bonus_chance() -> float:
	return float(scope_pct("floor_tip_chance")) / 100.0

func summary_text() -> String:
	var day_pct := roundi((all_checkout_multiplier() - 1.0) * 100.0)
	var night_pct := roundi((all_checkout_multiplier() * midnight_checkout_multiplier() - 1.0) * 100.0)
	return "Day +%d%% · Midnight +%d%%" % [day_pct, night_pct]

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

# --- Renewable post-Gold Neighborhood Requests ---

func post_gold_unlocked() -> bool:
	for req: Dictionary in REQUESTS:
		if not is_claimed(str(req.id)): return false
	return true

func post_gold_order() -> Dictionary:
	if not post_gold_unlocked(): return {}
	var count: int = int(game.data.post_gold_count)
	var order: Dictionary = NEIGHBORHOOD_ORDERS[count % NEIGHBORHOOD_ORDERS.size()].duplicate()
	order["id"] = "post_gold"
	order["regular"] = "Neighborhood Request #%d" % (count + 1)
	order["sprite"] = "customer_1"
	return order

func post_gold_progress() -> int:
	var order := post_gold_order()
	if order.is_empty(): return 0
	return clampi(int(game.data.post_gold_progress), 0, int(order.goal))

func post_gold_ready() -> bool:
	var order := post_gold_order()
	return not order.is_empty() and post_gold_progress() >= int(order.goal)

## Called by the game for "serve", "favorite" and "delivery" events.
func note_event(kind: String) -> void:
	var order := post_gold_order()
	if order.is_empty() or str(order.kind) != kind: return
	if int(game.data.post_gold_progress) < int(order.goal):
		game.data.post_gold_progress = int(game.data.post_gold_progress) + 1

func claim_post_gold() -> bool:
	if not post_gold_ready(): return false
	var order := post_gold_order()
	game.data.post_gold_count = int(game.data.post_gold_count) + 1
	game.data.post_gold_progress = 0
	game.data.coins += int(order.coins)
	game.data.tickets += int(order.tickets)
	game.commit("fever", true)
	game.hud.toast("Neighborhood Request Done!", "+%d C · +%d Golden Ticket · Next: %s" % [int(order.coins), int(order.tickets), str(post_gold_order().title)], true)
	return true
