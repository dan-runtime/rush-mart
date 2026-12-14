extends RefCounted

const STEPS := [
	"prologue", "watch_arrival", "scan_first", "collect_tip", "scan_second", "scan_third",
	"claim_first", "open_decor", "buy_chiller", "watch_install", "claim_chiller",
	"visit_street", "pet_mochi", "claim_mochi", "chapter_two", "return_mart", "serve_drink", "free_play"
]
const HINTS := {
	"watch_arrival": "Our first customer! Watch them pick a snack.",
	"scan_first": "Tap the coin to ring them up!",
	"collect_tip": "A tip! Tap the shiny coin to keep it.",
	"scan_second": "Two more customers and we'll earn a reward!",
	"scan_third": "One more! You've got this.",
	"claim_first": "Tap Claim to collect our first reward!",
	"open_decor": "Let's use our earnings to sell cold drinks!",
	"buy_chiller": "Buy the Chiller and we'll have our first drinks aisle!",
	"watch_install": "Look at that! Our little store is growing.",
	"claim_chiller": "Our drinks aisle is ready! Claim the reward.",
	"visit_street": "Someone's waiting for us outside. Tap Street!",
	"pet_mochi": "There's Mochi! Give that little fluffball a pat.",
	"claim_mochi": "Mochi likes you already! Let's claim our reward.",
	"return_mart": "Let's head back to the mart.",
	"serve_drink": "Look! Our first cold drink customer!"
}
const INTRO := {
	"promo": "Tap Promo to invite a shopper into the mart.",
	"staff": "Hire a Cashier Helper in Staff to scan for you.",
	"idle": "Your mart now earns coins while you're away!",
	"book": "Meet your regulars and improve dishes in Book.",
	"research": "Open two crates in R&D and match the buns!",
	"rush": "Eight sales! Tap Rush for double checkout coins.",
	"gacha": "Spend a golden ticket at the Gacha machine.",
	"daily": "Tap the gift for today's check-in reward.",
	"ramen": "Open the Ramen & Coffee Corner in Decor.",
	"delivery": "Tap the scooter and pack three items in 30 seconds.",
	"critic": "Watch for the critic to find out your star rating.",
	"fever": "When Mochi glows, a pat starts Lucky Fever!",
	"backroom": "Open the Backroom in Decor for free crates.",
	"tabs": "Use Tabs to keep track of store expenses."
}
const ROOMS := ["street", "mart", "ramen", "backroom"]
const TIP := Vector2(590, 1370)
var game: Node
var step: String:
	get: return game.data.ftue_step
var age := 0.0
var ready_time := 0.0
var introducing := ""
var message := ""
var remaining := 0.0
var cooldown := 0.0
var guide_target: CanvasItem
var refill_pending := false
var requested := ""

func _init(host: Node) -> void:
	game = host

func unrestricted() -> bool:
	return game.tutorial_mode == game.TutorialMode.BYPASS or game.data.ftue_skipped or "all" in game.data.ftue_features_seen

func is_active() -> bool:
	return not unrestricted() and not game.data.ftue_completed

func start_or_resume() -> void:
	if is_active():
		# The three scripted checkouts form one uninterrupted combo across reloads.
		var served := mini(3, game.data.customers_served)
		game.combo = served
		game.manual_streak = served
		game.rush_charge = served
		if served > 0: game.combo_wait = 28.0
		reconcile_progress()
	game.story.resume()

# Derive the first unfinished action from durable results, never replay a payment.
func reconcile_progress() -> void:
	if not is_active(): return
	var d: Variant = game.data
	if d.story_step >= 2 and not d.decor[0]:
		# A claimed Chiller quest is durable evidence of the purchase.
		d.decor[0] = true
		game.rooms[1].furnish()
		game.update_stock()
	if d.story_step > 0 or d.customers_served > 0 or step != "prologue":
		if d.story_pending == 0: d.story_pending = -1
	if d.story_step > 0 or d.customers_served >= 2: d.ftue_tip_pending = false
	if d.story_step > 3 or step == "free_play":
		advance_to("free_play")
	elif d.story_step == 3:
		advance_to("chapter_two" if d.story_pending == 1 else "return_mart")
	elif d.story_step == 2:
		if d.mochi_petted: advance_to("claim_mochi")
		elif step == "pet_mochi": advance_to("pet_mochi")
		else: advance_to("visit_street")
	elif d.story_step == 1:
		if d.decor[0]: advance_to("claim_chiller")
		elif d.coins >= game.DECOR[0][1]: advance_to("open_decor")
		else:
			# Recover an underfunded checkpoint through real sales.
			advance_to("scan_third")
	elif d.customers_served >= 3: advance_to("claim_first")
	elif d.customers_served == 2: advance_to("scan_third")
	elif d.ftue_tip_pending: advance_to("collect_tip")
	elif d.customers_served == 1: advance_to("scan_second")
	elif d.story_pending == 0: advance_to("prologue")
	else: advance_to("watch_arrival")

func advance_to(next_step: String) -> void:
	assert(next_step in STEPS)
	var d: Variant = game.data
	d.ftue_step = next_step
	age = 0
	ready_time = 0
	game.cancel_gesture()
	match step:
		"watch_arrival", "scan_second", "scan_third", "serve_drink":
			if game.browsing.is_empty() and game.line.is_empty():
				var station := 2 if step == "serve_drink" else 0
				if d.stock[station] <= 0:
					d.stock[station] = game.capacity()
					game.update_stock()
				game.spawn_shopper(false, station)
		"collect_tip":
			d.ftue_tip_pending = true
			if game.tip_coins.is_empty(): game.drop_tip(TIP, true)
		"pet_mochi", "claim_mochi": game.visit(0)
		"return_mart": game.visit(1)
		"free_play":
			d.ftue_completed = true
			d.ftue_tip_pending = false
			cooldown = 2.0
	for room in game.rooms: room.update_doors()
	game.hud.update_live()
	if step != "prologue": d.save()

func skip_tutorial() -> void:
	if not is_active(): return
	if game.data.ftue_tip_pending:
		for coin in game.tip_coins: coin.queue_free()
		game.tip_coins.clear()
	game.data.ftue_skipped = true
	game.data.ftue_features_seen = ["all"]
	game.data.story_pending = -1
	game.hud.close_page()
	game.hud.finish_dialogue()
	advance_to("free_play")

func on_game_event(event_id: String, payload := {}) -> void:
	if not is_active():
		if event_id == "sale" and not unrestricted():
			if payload.get("manual", false): game.data.independent_sales += 1
			if payload.get("regular", false) and "met_regular" not in game.data.ftue_features_seen:
				game.data.ftue_features_seen.append("met_regular")
		return
	match event_id:
		"dialogue", "claim": reconcile_progress()
		"ready":
			if step == "watch_arrival": advance_to("scan_first")
		"sale":
			match step:
				"scan_first": advance_to("collect_tip")
				"scan_second": advance_to("scan_third")
				"scan_third": reconcile_progress()
				"serve_drink": advance_to("free_play")
		"tip":
			game.data.ftue_tip_pending = false
			advance_to("scan_second")
		"decor": advance_to("buy_chiller")
		"bought": advance_to("watch_install")
		"street": advance_to("pet_mochi")
		"pet": advance_to("claim_mochi")

func allows_action(action_id: String, payload := {}) -> bool:
	if action_id in ["settings", "skip"]: return true
	if not is_active(): return true
	match action_id:
		"scan": return step in ["scan_first", "scan_second", "scan_third", "serve_drink"]
		"claim": return step.begins_with("claim_")
		"tip": return step == "collect_tip"
		"decor": return step == "open_decor"
		"buy": return step == "buy_chiller" and payload.get("index") == 0
		"street": return step == "visit_street"
		"pet": return step == "pet_mochi" and age >= 0.35
	return false

func feature_visible(feature_id: String) -> bool:
	if unrestricted(): return true
	match feature_id:
		"wallet", "settings": return true
		"quest": return game.data.customers_served > 0 or game.data.story_step > 0
		"decor": return game.data.story_step >= 1
		"street": return game.data.story_step >= 2
		"mart", "room_sign": return step in ["return_mart", "serve_drink", "free_play"]
		"story": return not is_active()
	return feature_id in game.data.ftue_features_seen

func allows_normal_spawns() -> bool:
	return not is_active() and not is_instance_valid(game.hud.dialogue_shade)

func allows_live_events() -> bool:
	return allows_normal_spawns()

func ready() -> bool:
	return not game.line.is_empty() and game.line[0].at_register

func current_target() -> Dictionary:
	var hud: Control = game.hud
	var node: CanvasItem
	var world := true
	var observe := false
	if not is_active():
		if is_instance_valid(guide_target): node = guide_target
		return {"node": node, "world": true, "observe": true, "text": message}
	match step:
		"watch_arrival", "scan_first", "scan_second", "scan_third", "serve_drink":
			if step == "serve_drink" and game.current_room != 1:
				return {"node": hud.room_sign, "world": false, "observe": true, "text": "Use the arrows to return to Main Mart."}
			observe = not ready() or step == "serve_drink"
			if ready(): node = game.line[0].bubble
			elif not game.line.is_empty(): node = game.line[0].avatar
			elif not game.browsing.is_empty(): node = game.browsing[0].avatar
		"collect_tip":
			if not game.tip_coins.is_empty(): node = game.tip_coins[0]
		"claim_first", "claim_chiller", "claim_mochi":
			node = hud.quest
			world = false
		"open_decor":
			node = hud.dock_buttons[0]
			world = false
		"buy_chiller":
			node = hud.chiller_buy
			world = false
		"watch_install":
			node = game.rooms[1].props.chiller
			observe = true
		"visit_street":
			for door in game.rooms[1].doors:
				if door.to == 0: node = door.tag
		"pet_mochi":
			node = game.rooms[0].props.sleeping_tabby
			observe = age < 0.35
		_: observe = true
	var caption: String = HINTS.get(step, message)
	if step == "scan_third" and game.data.story_step == 1: caption = "Let's serve another shopper to afford the Chiller."
	return {"node": node, "world": world, "observe": observe, "text": caption}

func tick(delta: float) -> void:
	if game.hud.is_overlay_open():
		if introducing == "delivery" and game.hud.delivery_modal_open:
			introducing = ""
			remaining = 0
			message = ""
		return
	age += delta
	if is_active():
		if ready(): ready_time += delta
		if step == "watch_install" and age >= 2.1: advance_to("claim_chiller")
		if step == "return_mart" and age >= 0.45: advance_to("serve_drink")
		return
	if remaining > 0:
		remaining -= delta
		if remaining <= 0:
			message = ""
			introducing = ""
			guide_target = null
		return
	if refill_pending:
		refill_pending = false
		game.data.low_stock_tipped = true
		message = "Running low! Tap the shelf to fill it back up."
		remaining = 4.0
		cooldown = 1.5
		game.data.save()
		return
	cooldown -= delta
	if cooldown > 0 or unrestricted(): return
	var d: Variant = game.data
	var seen: Array = d.ftue_features_seen
	var eligible := {
		"promo": true, "staff": true, "idle": d.staff[0] > 0, "book": "met_regular" in seen,
		"research": d.story_step >= 4, "rush": game.rush_charge >= game.RUSH_GOAL,
		"gacha": "staff" in seen and not ready(), "daily": true, "ramen": d.story_step >= 6,
		"delivery": d.independent_sales >= 10, "critic": d.decor.has(true) or not d.menu_stars.is_empty(),
		"fever": true, "backroom": d.story_step >= 8, "tabs": d.story_step >= 8
	}
	if eligible.get(requested, false) and requested not in seen:
		introduce(requested)
		requested = ""
		return
	for key: String in eligible:
		if eligible[key] and key not in seen:
			introduce(key)
			return
	cooldown = 0.5

func request_intro(key: String) -> void:
	if is_active() or key not in INTRO: return
	requested = key
	cooldown = 0

func introduce(key: String) -> void:
	introducing = key
	game.data.ftue_features_seen.append(key)
	message = INTRO[key]
	remaining = 4.0
	cooldown = 2.5
	if key == "delivery": game.events.spawn_delivery()
	for room in game.rooms: room.update_doors()
	game.commit()

func guide_current_step() -> void:
	if is_active():
		game.hud.tutorial_overlay.pulse()
		return
	game.visit(1)
	guide_target = null
	message = "Watch for a customer at the register."
	if ready():
		guide_target = game.line[0].bubble
		message = HINTS.scan_first
	elif not game.tip_coins.is_empty():
		guide_target = game.tip_coins[0]
		message = HINTS.collect_tip
	else:
		for index: int in game.rooms[1].shelves:
			if game.data.stock[index] <= 2:
				guide_target = game.rooms[1].shelves[index].sprite
				message = "Tap this shelf to refill it."
				break
	remaining = 3.0
