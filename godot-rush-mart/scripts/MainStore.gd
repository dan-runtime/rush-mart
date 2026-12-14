extends Node2D

const Tutorial := preload("res://scripts/TutorialManager.gd")
enum TutorialMode { NORMAL, BYPASS, TEST_GUIDED }
var tutorial_mode := TutorialMode.NORMAL
var tutorial := Tutorial.new(self)
var pending_orders: Array[int] = []
var manual_streak := 0

const Story := preload("res://scripts/StoryManager.gd")
const Save := preload("res://scripts/SaveManager.gd")
const Synth := preload("res://scripts/SfxSynth.gd")
const Customer := preload("res://scripts/CustomerActor.gd")
const Stage := preload("res://scripts/RoomStage.gd")
const UI := preload("res://scripts/StoreUI.gd")
const Themes := preload("res://scripts/ThemeManager.gd")
const Menu := preload("res://scripts/MenuManager.gd")
const Codex := preload("res://scripts/CodexManager.gd")
const Gacha := preload("res://scripts/GachaManager.gd")
const Events := preload("res://scripts/EventsManager.gd")
const SideQuests := preload("res://scripts/SideQuestManager.gd")
const Calendar := preload("res://scripts/CalendarExporter.gd")
const LIGHTING_MODES := ["Live 24/7", "Daylight", "Sunset", "Midnight"]
const QUEUE_SLOTS := ["being_served", "queue_one", "queue_two"]
const SUNSET_WASH := Color("#FFA04D")
const MIDNIGHT_WASH := Color("#242B61")
const MIDNIGHT_LEVEL := 0.35
const PHASE_SECONDS := 180.0
const NIGHT_OWLS := ["taxi_uncle", "night_nurse", "med_student", "freelance_coder", "food_critic"]
const ROOM_NAMES := ["Street", "Main Mart", "Ramen", "Backroom"]
const DECOR := [
	["3-Door Chiller", 145, "Chilled drinks and another stop on the shopping route.", 1],
	["Ramen & Coffee Corner", 550, "Open the cafe with its first table and steady tips.", 2],
	["Backroom & Delivery Dock", 535, "Open the staff door and collect golden R&D crates.", 3],
	["Grocery Cabinet", 165, "Shelves full of staples, treats and baked goods.", 1],
	["Hot Food Bar", 230, "Serve steamed buns and warm snacks.", 1],
	["Slush Machine", 260, "Pour colorful frozen drinks at the wall counter.", 1],
	["Vending Machines", 110, "Place two machines on the Street for bonus coins.", 0],
	["Bench & Sleeping Cat", 95, "Give the resident tabby a spot for a nap.", 0],
	["Cup Noodles Aisle", 195, "Display cups and packets in the center aisle.", 1],
	["Ice Cream Freezer", 210, "Make room for frosty treats.", 1],
	["Candy Rack", 225, "Fill the front aisle with wrapped sweets.", 1],
	["Ramen Tables", 280, "Set out three more tables in the cafe.", 2],
	["Backroom Pallets", 240, "Fit the dock with two stacks and reserve shelving.", 3]
]
const STAFF := [
	["Cashier Helper", 170, "Automatically scans the first shopper in line.", 1],
	["Barista Leo", 230, "Brings more tips and raises the cafe's Product rating.", 2],
	["Restocker", 250, "Refills the lowest shelf and increases capacity.", 3],
	["Street Greeter", 115, "Brings more shoppers into the Mart.", 0]
]
const INGREDIENTS := ["noodles", "chili", "ice", "berry", "bean", "milk", "bun"]
const RECIPE_BOOK := [
	["Spicy Ramen", ["noodles", "chili"]],
	["Berry Slurpee", ["ice", "berry"]],
	["Iced Latte", ["bean", "milk"]],
	["Cheese Siopao", ["bun"]]
]
const ORDER_ART := ["icon_ramen", "icon_coffee", "icon_drink", "icon_hotdog", "icon_slurpee", "icon_ramen", "icon_slurpee", "icon_drink"]
const STOCK_KEYS := ["snack_aisle", "grocery", "chiller", "hot_food", "slush", "noodle_aisle", "freezer_aisle", "candy_aisle"]
const ROOM_UNLOCK := {2: 1, 3: 2}
const DECOR_SLOTS := {
	"chiller": 0, "grocery": 3, "hot_food": 4, "slush": 5, "vending_left": 6, "vending_right": 6,
	"street_bench": 7, "sleeping_tabby": 7, "noodle_aisle": 8, "freezer_aisle": 9, "candy_aisle": 10,
	"ramen_table_2": 11, "ramen_table_3": 11, "ramen_table_4": 11, "seated_customer_2": 11,
	"seated_customer_3": 11, "seated_customer_4": 11, "reserve_stock_1": 12, "reserve_stock_2": 12,
	"delivery_stack_front": 12, "delivery_stack_back": 12
}
const STAFF_SLOTS := {"helper": 0, "barista": 1, "restocker": 2, "greeter": 3}
const LIVE_ROLES := ["browsing_snacks", "browsing_noodles", "browsing_freezer", "being_served", "queue_one", "queue_two"]
const MIN_ZOOM := 1.0
const MAX_ZOOM := 1.45

var theme_pack := Themes.new()
var data := Save.new()
var story := Story.new(self)
var menu := Menu.new(self)
var codex := Codex.new(self)
var gacha := Gacha.new(self)
var events := Events.new(self)
var side_quests := SideQuests.new(self)
## 0.0..1.0 store clock. It always advances and is saved as data.sim_phase; every
## gameplay rule reads it through is_sim_midnight(). data.lighting_mode only
## chooses what visual_atmosphere() paints.
var simulation_phase := 0.12
var lit_sunset := 0.0
var lit_night := 0.0
## Bumped by reset_save(). Delayed callbacks compare against the value they
## captured, so nothing scheduled before a reset can touch the fresh game.
var session_generation := 0
var promo_wait := 0.0
var tip_coins: Array[Sprite2D] = []
var heartbeat := 0.0
var last_active_unix := 0
var suspended := false
var web_document: JavaScriptObject
var web_visibility: JavaScriptObject
var sfx := Synth.new()
var hud := UI.new()
var rooms: Array[Stage] = []
var current_room := -1
var camera_target := Vector2.ZERO
var zoom_target := 1.0
var zoom_now := 1.0
var saved_views := {}
var line: Array[Customer] = []
var browsing: Array[Customer] = []
var shopper: Customer
var reserved_stock := [0, 0, 0, 0, 0, 0, 0, 0]
var fever := 0.0
var rush_charge := 0
const RUSH_GOAL := 8
var combo := 0
var combo_wait := 0.0
var spawn_wait := 0.35
var scan_wait := 0.0
var stock_wait := 0.0
var tips_wait := 0.0
var cat_wait := 0.0
var vending_wait := 0.0
var hud_wait := 0.0
var elapsed := 0.0
var notice_stamp := ""
var pointer_down := false
var dragging := false
var pointer_origin := Vector2.ZERO
var pointer_last := Vector2.ZERO
var fingers := {}
var pinching := false
var touch_origin := Vector2.ZERO
var touch_dragging := false
var merge_selection := -1

@onready var camera: Camera2D = $Camera2D

func _ready() -> void:
	var preferred := theme_pack.load_pref()
	if not (preferred != "" and theme_pack.available(preferred) and theme_pack.activate(preferred)) and not theme_pack.activate(Themes.DEFAULT):
		push_error("The default theme is unavailable.")
		set_process(false)
		return
	simulation_phase = data.sim_phase
	snap_lighting()
	sfx.set_enabled(data.sound_enabled)
	add_child(sfx)
	for id: String in Themes.IDS:
		var stage := Stage.new()
		$Rooms.add_child(stage)
		stage.setup(self, id)
		rooms.append(stage)
	$Interface.add_child(hud)
	hud.setup(self)
	for stage in rooms: stage.update_doors()
	theme_pack.changed.connect(apply_theme)
	get_viewport().size_changed.connect(update_camera)
	get_window().focus_exited.connect(cancel_gesture)
	visit(1)
	update_stock()
	accrue_offline(data.last_played_unix)
	tutorial.start_or_resume()
	if OS.has_feature("web"):
		web_document = JavaScriptBridge.get_interface("document")
		if web_document != null:
			web_visibility = JavaScriptBridge.create_callback(on_web_visibility)
			web_document.addEventListener("visibilitychange", web_visibility)
			on_web_visibility([])

func _exit_tree() -> void:
	if web_document != null and web_visibility != null:
		web_document.removeEventListener("visibilitychange", web_visibility)

func on_web_visibility(_args: Array) -> void:
	if web_document.hidden: suspend_session()
	else: resume_session()

func suspend_session() -> void:
	if suspended: return
	cancel_gesture()
	suspended = true
	data.save()
	sfx.stream_suspended(true)

func resume_session() -> void:
	if not suspended: return
	suspended = false
	accrue_offline(last_active_unix)
	sfx.stream_suspended(false)
	offer_offline()

func base_idle_rate_per_min() -> float:
	var ratings := pillars()
	return float(ratings.x + ratings.y) / 5.0

func accrue_offline(since: int, now := int(Time.get_unix_time_from_system())) -> void:
	last_active_unix = now
	var seconds := clampi(now - since, 0, 28800)
	if (tutorial.feature_visible("idle") or not tutorial.is_active() and data.staff[0] > 0) and since > 0 and seconds >= 60:
		var earnings := floori(float(seconds) / 60.0 * base_idle_rate_per_min())
		data.coins += earnings
		data.offline_coins += earnings
		data.offline_seconds = mini(28800, data.offline_seconds + seconds)
	commit()

func offer_offline() -> void:
	if not tutorial.is_active() and data.offline_coins > 0 and not hud.is_overlay_open(): hud.welcome_back()

func acknowledge_offline() -> void:
	data.offline_coins = 0
	data.offline_seconds = 0
	commit()

func reset_save() -> bool:
	if data.erase() != OK: return false
	var fresh := Save.new(false, data.path)
	fresh.persist = data.persist
	data = fresh
	session_generation += 1
	tutorial = Tutorial.new(self)
	pending_orders.clear()
	manual_streak = 0
	if is_instance_valid(hud.dialogue_shade):
		hud.dialogue_done = func(): pass
		hud.finish_dialogue()
	hud.tutorial_overlay.reset()

	hud.close_page()
	hud.clear_toast()
	cancel_gesture()
	for coin in tip_coins:
		coin.get_parent().remove_child(coin)
		coin.queue_free()
	tip_coins.clear()
	line.clear()
	browsing.clear()
	shopper = null
	reserved_stock = [0, 0, 0, 0, 0, 0, 0, 0]
	# Clear live events first: apply_theme() rebuilds Mochi's FEVER READY! tag from them.
	events.reset()
	for stage in rooms:
		stage.clear(stage.actors)
		stage.apply_theme()

	current_room = -1
	saved_views.clear()
	merge_selection = -1
	fever = 0.0
	rush_charge = 0
	combo = 0
	combo_wait = 0.0
	spawn_wait = 0.35
	scan_wait = 0.0
	stock_wait = 0.0
	tips_wait = 0.0
	cat_wait = 0.0
	vending_wait = 0.0
	promo_wait = 0.0
	simulation_phase = data.sim_phase
	snap_lighting()
	hud_wait = 0.0
	elapsed = 0.0
	heartbeat = 0.0
	last_active_unix = int(Time.get_unix_time_from_system())
	notice_stamp = ""
	sfx.set_enabled(data.sound_enabled)
	sfx.set_fever_tempo(false)
	visit(1)
	update_stock()
	tutorial.start_or_resume()
	return true

func _notification(what: int) -> void:
	if current_room < 0: return
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			if web_document == null: suspend_session()
		NOTIFICATION_APPLICATION_RESUMED:
			if web_document == null: resume_session()
		NOTIFICATION_WM_CLOSE_REQUEST:
			data.save()

func apply_theme() -> void:
	for stage in rooms:
		stage.apply_theme()
		for actor: Customer in stage.actors.get_children(): actor.apply_theme(theme_pack)
	update_stock()
	for coin in tip_coins: paint_tip(coin)
	hud.apply_theme()
	update_camera()

func update_camera() -> void:
	camera_target = bounded(camera_target, zoom_target)
	camera.position = bounded(camera.position, zoom_now)
	if current_room >= 0: camera.force_update_scroll()

func bounded(point: Vector2, factor: float) -> Vector2:
	var half := get_viewport_rect().size / (2.0 * factor)
	var center := theme_pack.canvas / 2.0
	var margin := (center - half).max(Vector2.ZERO)
	return point.clamp(center - margin, center + margin)

func room_open(index: int) -> bool:
	return index >= 0 and index < rooms.size() and (not ROOM_UNLOCK.has(index) or data.decor[ROOM_UNLOCK[index]])

func slot_visible(room_id: String, key: String) -> bool:
	if room_id == Themes.IDS[1] and key in LIVE_ROLES: return false
	if key == "sleeping_tabby": return true
	if DECOR_SLOTS.has(key): return data.decor[DECOR_SLOTS[key]]
	if STAFF_SLOTS.has(key): return data.staff[STAFF_SLOTS[key]] > 0
	return true

func visit(index: int) -> bool:
	if index < 0 or index >= rooms.size(): return false
	if current_room >= 0 and index != current_room:
		if not tutorial.feature_visible(Tutorial.ROOMS[index]): return false
		if tutorial.is_active() and data.ftue_step != "serve_drink" and not (index == 0 and data.ftue_step in ["visit_street", "pet_mochi", "claim_mochi"] or index == 1 and data.ftue_step == "return_mart"): return false
	if not room_open(index):
		hud.open_page(0, "Unlock %s in Decor" % ROOM_NAMES[index])
		return false
	if index == current_room: return true
	cancel_gesture()
	if current_room >= 0: saved_views[current_room] = [camera_target, zoom_target]
	current_room = index
	for i in rooms.size(): rooms[i].visible = i == index
	var view: Array = saved_views.get(index, [theme_pack.canvas / 2.0, 1.0])
	camera_target = bounded(view[0], view[1])
	zoom_target = view[1]
	zoom_now = zoom_target
	camera.zoom = Vector2.ONE * zoom_now
	camera.position = camera_target
	camera.force_update_scroll()
	hud.update_live()
	if index == 0 and tutorial.is_active() and data.ftue_step == "visit_street": tutorial.on_game_event("street")
	if not tutorial.is_active(): hud.show_room_tip(index)
	return true

func cancel_gesture() -> void:
	pointer_down = false
	dragging = false
	fingers.clear()
	pinching = false

func zoom_at(at: Vector2, next: float, from := Vector2.INF) -> void:
	if tutorial.is_active(): return
	var bounded_zoom := clampf(next, MIN_ZOOM, MAX_ZOOM)
	var center := get_viewport_rect().size / 2.0
	if from == Vector2.INF: from = at
	camera_target = bounded(camera_target + (from - center) / zoom_target - (at - center) / bounded_zoom, bounded_zoom)
	zoom_target = bounded_zoom

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11:
			toggle_fullscreen()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE:
			if not hud.dismiss() and get_window().mode == Window.MODE_FULLSCREEN: toggle_fullscreen()
			get_viewport().set_input_as_handled()
	if tutorial.is_active() or hud.is_overlay_open() or pinching: return
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION: return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var step := 1.12 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.12
			zoom_at(event.position, zoom_target * pow(step, maxf(1.0, event.factor)))
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			pointer_down = true
			dragging = false
			pointer_origin = event.position
			pointer_last = event.position
			get_viewport().set_input_as_handled()
	elif event is InputEventMagnifyGesture:
		zoom_at(event.position, zoom_target * event.factor)
		get_viewport().set_input_as_handled()

func _input(event: InputEvent) -> void:
	if sfx.awaiting_gesture:
		# Godot resumes WebAudio in the native input callback. Start the stream
		# on touch release (Safari's activation event), before HUD input handling.
		if (event is InputEventScreenTouch and not event.pressed and not event.canceled
			or event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION
			or event is InputEventKey and event.pressed and not event.echo and event.keycode != KEY_ESCAPE):
			sfx.wake_on_gesture()
	if tutorial.is_active() and hud.tutorial_overlay.filter_input(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		if event.pressed and not hud.blocks_world(event.position):
			if fingers.is_empty():
				touch_origin = event.position
				touch_dragging = false
			fingers[event.index] = event.position
			if fingers.size() >= 2:
				pinching = true
				pointer_down = false
			get_viewport().set_input_as_handled()
		elif not event.pressed and fingers.has(event.index):
			fingers.erase(event.index)
			var tap: bool = not event.canceled and not pinching and not touch_dragging and event.position.distance_to(touch_origin) <= 15.0
			if fingers.is_empty(): pinching = false
			if tap and not hud.blocks_world(event.position):
				tap_world(get_viewport().get_canvas_transform().affine_inverse() * event.position)
			get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenDrag and fingers.has(event.index):
		var ids := fingers.keys()
		var prev: Vector2 = fingers[event.index]
		fingers[event.index] = event.position
		if pinching:
			if fingers.size() >= 2 and event.index in [ids[0], ids[1]]:
				var other: Vector2 = fingers[ids[1] if event.index == ids[0] else ids[0]]
				var old_distance := maxf(12.0, prev.distance_to(other))
				var distance := maxf(12.0, event.position.distance_to(other))
				zoom_at((event.position + other) / 2.0, zoom_target * distance / old_distance, (prev + other) / 2.0)
		else:
			if event.position.distance_to(touch_origin) > 15.0: touch_dragging = true
			if touch_dragging:
				camera_target = bounded(camera_target - (event.position - prev) / zoom_target, zoom_target)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		# Engine-generated mouse input remains available to HUD controls.
		return

	if not pointer_down: return
	if event is InputEventMouseMotion:
		if event.position.distance_to(pointer_origin) > 15: dragging = true
		if dragging:
			camera_target = bounded(camera_target - (event.position - pointer_last) / zoom_target, zoom_target)
		pointer_last = event.position
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		var is_tap: bool = not dragging and event.position.distance_to(pointer_origin) <= 15.0 and not hud.blocks_world(event.position)
		pointer_down = false
		dragging = false
		if is_tap: tap_world(get_viewport().get_canvas_transform().affine_inverse() * event.position)
		get_viewport().set_input_as_handled()

func toggle_fullscreen() -> void:
	var window := get_window()
	if window.mode == Window.MODE_FULLSCREEN or window.mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
		window.mode = Window.MODE_WINDOWED
		window.size = Vector2i(450, 800)
		var screen := DisplayServer.screen_get_usable_rect(window.current_screen)
		window.position = screen.position + (screen.size - window.size) / 2
	else:
		window.mode = Window.MODE_FULLSCREEN

func tap_world(at: Vector2) -> void:
	if hud.is_overlay_open(): return
	if current_room == 1:
		for coin in tip_coins:
			if tutorial.allows_action("tip") and coin.position.distance_to(at) <= 53.0:
				tip_coins.erase(coin)
				coin.hide()
				coin.queue_free()
				var tip_val := 25 if data.ftue_tip_pending else roundi(25.0 * gacha.tip_multiplier())
				data.coins += tip_val
				rooms[1].popup(at - Vector2(0, 80), "+%d C" % tip_val)
				hud.fly_coin(coin.get_global_transform_with_canvas().origin)
				if data.ftue_tip_pending:
					rooms[1].spawn_hearts(rooms[1].anchor("manager") - Vector2(0, 175), 1)
					tutorial.on_game_event("tip")
				commit("tip")
				return
	if current_room == 1 and not line.is_empty():
		var first: Customer = line[0]
		if tutorial.allows_action("scan") and first.at_register and (
			rooms[1].opaque(rooms[1].props.checkout, at)
			or first.bubble.get_global_rect().grow(22).has_point(at)
			or rooms[1].opaque(first.avatar, at)
		):
			scan()
			return
	if not rooms[current_room].hit(at) and tutorial.is_active(): hud.tutorial_overlay.pulse()

func drop_tip(at: Vector2, persistent := false) -> void:
	if tip_coins.size() >= 3: return
	var coin := Sprite2D.new()
	coin.position = at
	rooms[1].add_child(coin)
	coin.z_index = 3
	paint_tip(coin)
	tip_coins.append(coin)
	var glow := coin.create_tween().set_loops()
	glow.tween_property(coin, "self_modulate", Color(1.25, 1.16, 0.85), 0.58)
	glow.tween_property(coin, "self_modulate", Color.WHITE, 0.58)
	if persistent: return
	var gen := session_generation
	await get_tree().create_timer(28.0).timeout
	if gen != session_generation: return
	if is_instance_valid(coin):
		tip_coins.erase(coin)
		coin.queue_free()

func paint_tip(coin: Sprite2D) -> void:
	coin.texture = theme_pack.texture("ui/coin_icon.png")
	coin.scale = Vector2.ONE * (62.0 / maxf(coin.texture.get_width(), coin.texture.get_height()))

func _process(delta: float) -> void:
	if current_room < 0 or suspended: return
	var now := int(Time.get_unix_time_from_system())
	if now - last_active_unix >= 60:
		accrue_offline(last_active_unix, now)
		offer_offline()
	last_active_unix = now
	heartbeat += delta
	if heartbeat >= 20.0:
		heartbeat = 0
		data.save()
	elapsed += delta
	var blend := 1.0 - exp(-18.0 * delta)
	zoom_now = lerpf(zoom_now, zoom_target, blend)
	camera.zoom = Vector2.ONE * zoom_now
	camera.position = bounded(camera.position.lerp(camera_target, blend), zoom_now)
	var pointer := get_viewport().get_mouse_position()
	rooms[current_room].hover(get_global_mouse_position(), elapsed, not dragging and fingers.is_empty() and not hud.blocks_world(pointer))
	var lit := phase_levels(visual_phase())
	var ease_light := 1.0 - exp(-2.2 * delta)
	lit_sunset = lerpf(lit_sunset, float(lit.sunset), ease_light)
	lit_night = lerpf(lit_night, float(lit.night), ease_light)
	tutorial.tick(delta)
	hud_wait += delta
	if hud_wait >= 0.22:
		hud_wait = 0
		hud.update_live()
		if tutorial.allows_live_events():
			if tutorial.feature_visible("tabs"): check_notice()
			offer_offline()
	if not tutorial.allows_normal_spawns(): return
	if not hud.is_overlay_open():
		for guest in line: guest.wait_patiently(delta)
	fever = maxf(0, fever - delta)
	sfx.set_fever_tempo(fever > 0.0)
	events.tick(delta)
	combo_wait = maxf(0, combo_wait - delta)
	if combo_wait == 0:
		combo = 0
		manual_streak = 0
	cat_wait = maxf(0, cat_wait - delta)
	vending_wait = maxf(0, vending_wait - delta)
	promo_wait = maxf(0, promo_wait - delta)
	simulation_phase = fposmod(simulation_phase + delta / PHASE_SECONDS, 1.0)
	data.sim_phase = simulation_phase
	if has_queue_room() and not pending_orders.is_empty():
		if spawn_shopper(false, pending_orders[0]) != null: pending_orders.pop_front()
	spawn_wait -= delta
	var max_browsers := 2 if data.decor.count(true) >= 3 else 1
	if browsing.size() < max_browsers and has_queue_room() and spawn_wait <= 0:
		spawn_shopper()
	if data.staff[0] > 0 and not hud.resume_modal and not line.is_empty() and line[0].at_register:
		scan_wait += delta
		if scan_wait > 4.8 - data.staff[0] * 0.9: scan(true)
	if data.staff[2] > 0:
		stock_wait += delta
		if stock_wait > 9.0 - data.staff[2] * 1.4:
			stock_wait = 0
			var lowest := -1
			for index: int in rooms[1].shelves:
				if lowest < 0 or data.stock[index] < data.stock[lowest]: lowest = index
			if lowest >= 0 and data.stock[lowest] <= 2: restock(lowest, true)
	if room_open(2) and not hud.is_overlay_open():
		tips_wait += delta
		var cafe_interval := maxf(6.5, (22.0 - 3.0 * float(data.staff[1])) / (1.55 if data.decor[11] else 1.0))
		if tips_wait >= cafe_interval: cafe_tips()

func entrance() -> Vector2:
	var door := rooms[1].doorway("automatic_entrance")
	return Vector2(door.get_center().x, door.end.y - 24)

func has_queue_room() -> bool:
	return line.size() + browsing.size() < QUEUE_SLOTS.size()

func unreserved_stations() -> Array[int]:
	var open_stations: Array[int] = []
	for station: int in rooms[1].shelves:
		if int(data.stock[station]) - int(reserved_stock[station]) > 0: open_stations.append(station)
	return open_stations

## Returns the new shopper, or null when the queue is full or every stocked item
## is already reserved. VIP status is decided here and never changed afterwards.
func spawn_shopper(force_vip := false, forced_station := -1) -> Customer:
	if forced_station < 0 and not tutorial.allows_normal_spawns(): return null
	if not has_queue_room(): return null
	var stage := rooms[1]
	var in_stock := unreserved_stations()
	if in_stock.is_empty():
		spawn_wait = 1.0
		return null
	var guided := tutorial.is_active()
	var reg: Dictionary = Codex.REGULARS[mini(data.customers_served, 3)] if guided else codex.pick_visitor()
	var fav_id := str(reg.fav)
	var index: int = menu.serving_station(fav_id, in_stock)
	var menu_item: Dictionary
	if forced_station >= 0:
		if forced_station not in in_stock: return null
		index = forced_station
		menu_item = menu.item_for_station(index)
	elif index >= 0:
		menu_item = menu.item_by_id(fav_id)
	else:
		index = in_stock.pick_random()
		menu_item = menu.item_for_station(index)
	var c := Customer.new()
	stage.actors.add_child(c)
	c.station = index
	c.menu_item_id = menu_item.id
	c.is_fav_order = (menu_item.id == fav_id)
	var premium: bool = force_vip or randf() < (0.62 if fever > 0 else 0.12) or str(reg.sprite) == "customer_vip"
	if guided: premium = false
	sfx.cue("door")
	var key := "customer_vip" if premium and str(reg.sprite) == "customer_vip" else str(reg.sprite)
	c.setup(theme_pack, key, menu_item.icon, premium, not guided and randf() < 0.4, reg)
	c.speed = (405.0 if fever > 0 else 335.0) * gacha.speed_multiplier()
	c.position = entrance()
	browsing.append(c)
	shopper = c
	reserved_stock[index] += 1
	spawn_wait = (0.35 if fever > 0 else maxf(0.45, 1.8 - 0.50 * data.staff[3])) * gacha.spawn_multiplier()
	var shelf := stage.anchor(STOCK_KEYS[index])
	var browse := shelf + Vector2(0, 48)
	match index:
		0: browse = stage.anchor("browsing_snacks", browse)
		5: browse = stage.anchor("browsing_noodles", browse)
		6: browse = stage.anchor("browsing_freezer", browse)
	var lane := Vector2(stage.anchor("snack_aisle").x + 222, c.position.y)
	var turn := Vector2(lane.x, browse.y)
	var gen := session_generation
	c.walk([lane, turn, browse], func():
		if gen != session_generation: return
		c.bubble.show()
		if not guided and randf() < 0.38: c.say(STOCK_KEYS[index])
		await get_tree().create_timer(0.8).timeout
		if gen != session_generation: return
		while suspended and is_instance_valid(c) and c.is_inside_tree():
			await get_tree().process_frame
			if gen != session_generation: return
		if not is_instance_valid(c) or not c.is_inside_tree():
			reserved_stock[index] = maxi(0, reserved_stock[index] - 1)
			browsing.erase(c)
			if shopper == c: shopper = browsing.back() if not browsing.is_empty() else null
			return
		update_stock()
		c.bubble.hide()
		c.walk([turn, lane], func():
			if gen != session_generation: return
			browsing.erase(c)
			if shopper == c: shopper = browsing.back() if not browsing.is_empty() else null
			line.append(c)
			align_line()
			spawn_wait = (0.15 if fever > 0 else maxf(0.25, 1.8 - 0.50 * data.staff[3])) * gacha.spawn_multiplier()
		)
	)
	return c

func align_line() -> void:
	# Only QUEUE_SLOTS positions exist, so never index past them.
	for i in mini(line.size(), QUEUE_SLOTS.size()):
		var c := line[i]
		c.at_register = false
		c.bubble.hide()
		var target := rooms[1].anchor(QUEUE_SLOTS[i])
		var route: Array = [target]
		if c.position.x < target.x - 160.0:
			route.push_front(Vector2(target.x - 84.0, c.position.y))
		var generation := session_generation
		c.walk(route, func():
			if generation != session_generation: return
			c.at_register = line.find(c) == 0
			c.show_checkout(c.at_register)
			if c.at_register:
				if tutorial.is_active(): c.bubble.scale = Vector2.ONE * 1.18
				tutorial.on_game_event("ready")
		)

func night_owl_bonus(regular_id: String) -> bool:
	return is_sim_midnight() and regular_id in NIGHT_OWLS

## Coins one checkout pays right now. Midnight rules read the simulated clock only.
func checkout_pay(c: Customer) -> int:
	var base_price: int = menu.sale_price(c.menu_item_id) if c.menu_item_id != "" else (50 + c.station * 6)
	var raw_pay: float = float((base_price + data.staff[0] * 4) * (2 if c.vip else 1) * (2 if fever > 0 else 1) + (maxi(1, combo) - 1) * 5)
	if c.is_fav_order:
		raw_pay *= 1.20
	var pay: int = roundi(raw_pay * codex.coin_multiplier() * gacha.coin_bonus_multiplier() * side_quests.checkout_multiplier())
	if night_owl_bonus(c.regular_id):
		pay = roundi(float(pay) * 1.15)
	return pay

func scan(automatic := false) -> void:
	if not tutorial.allows_action("scan"): return
	if line.is_empty() or not line[0].at_register: return
	var c: Customer = line.pop_front()
	var station := c.station
	scan_wait = 0
	c.bubble.hide()
	c.at_register = false
	var exit := entrance()
	var way_out: Array = [Vector2(c.position.x, exit.y + 105.0), Vector2(exit.x, exit.y + 105.0), exit]
	# Stock leaves the shelf at checkout, and only if it is really there:
	# 0 <= reserved_stock[i] <= stock[i] <= capacity() holds after every scan.
	var has_item: bool = int(data.stock[station]) > 0
	if has_item: data.stock[station] -= 1
	reserved_stock[station] = clampi(int(reserved_stock[station]) - 1, 0, int(data.stock[station]))
	update_stock()
	if not has_item:
		rooms[1].popup(c.position - Vector2(0, 230), "Sold out!  Restock shelves")
		c.walk(way_out, c.queue_free)
		align_line()
		commit()
		return
	combo = mini(9, combo + 1)
	combo_wait = 28.0
	manual_streak = 0 if automatic else manual_streak + 1
	var first_sale := tutorial.is_active() and data.ftue_step == "scan_first"
	var pay := menu.sale_price(c.menu_item_id) if first_sale else checkout_pay(c)
	var night_bonus := night_owl_bonus(c.regular_id)
	data.customers_served += 1
	side_quests.note_event("serve")
	if c.is_fav_order: side_quests.note_event("favorite")
	if c.menu_item_id == "hot_coffee" and menu.stars("hot_coffee") >= 2:
		data.coffees_2star_served += 1
	if fever <= 0.0:
		rush_charge = mini(RUSH_GOAL, rush_charge + 1)
	if c.regular_id != "":
		codex.record_visit(c.regular_id, c.is_fav_order)
	if not tutorial.is_active() and randf() < (0.25 + codex.tip_bonus_chance() + side_quests.tip_bonus_chance()):
		# Drop tips in open floor area beside/above the register, well clear of bottom Quest Strip!
		var landing := Vector2(randf_range(530.0, 650.0), randf_range(1335.0, 1410.0))
		drop_tip(landing)
	rooms[1].celebrate_checkout(c.position, c.is_fav_order, c.order)
	c.leave_happy()
	if current_room == 1: hud.fly_coin(c.get_global_transform_with_canvas() * Vector2(0, -133))
	var suffix := ""
	if c.is_fav_order: suffix += " ♥"
	if night_bonus and not first_sale: suffix += " ☽"
	rooms[1].popup(c.position - Vector2(0, 230), "+%d C%s" % [pay, " " + suffix if suffix != "" else ""])
	var praise := ""
	match manual_streak:
		2: praise = "Nice!"
		3: praise = "Great service!"
		8: praise = "Rush Ready!"
		_:
			if manual_streak >= 5: praise = "Smooth shift!"
	if praise != "" and not first_sale: rooms[1].popup(c.position - Vector2(0, 299), praise)
	c.walk(way_out, c.queue_free)
	align_line()
	data.coins += pay
	tutorial.on_game_event("sale", {"manual": not automatic, "regular": c.regular_id != ""})
	commit("scan")

func update_stock() -> void:
	rooms[1].update_stock(data.stock, capacity())
	if not tutorial.is_active() and not data.low_stock_tipped:
		for index: int in rooms[1].shelves:
			if data.stock[index] <= 2:
				tutorial.refill_pending = true
				break

func capacity() -> int:
	return 6 + 2 * int(data.staff[2])

func restock(index: int, automatic := false) -> void:
	if data.stock[index] > 2 or not rooms[1].shelves.has(index): return
	data.stock[index] = capacity()
	var sprite: Sprite2D = rooms[1].shelves[index].sprite
	rooms[1].bounce(sprite)
	rooms[1].popup(sprite.global_position - Vector2(0, 85), "Restocked")
	update_stock()
	commit("" if automatic else "restock")

func cafe_tips() -> void:
	tips_wait = 0
	var table_mult := 1.65 if data.decor[11] else 1.0
	var pay := roundi(float(23 + 12 * int(data.staff[1]) + 6 * data.recipes.size()) * table_mult * gacha.tip_multiplier())
	data.coins += pay
	data.cafe_rating = mini(15, data.cafe_rating + (2 if data.staff[1] > 0 else 1))
	if current_room == 2 and not rooms[2].cafe_seats.is_empty():
		var guest: Sprite2D = rooms[2].cafe_seats.pick_random()
		rooms[2].spawn_hearts(guest.global_position - Vector2(0, 110), 2)
		rooms[2].popup(guest.global_position - Vector2(0, 154), "+%d C tip" % pay)
	commit()

func pet_cat() -> void:
	if not rooms[0].props.has("sleeping_tabby"): return
	if not tutorial.allows_action("pet"): return
	if tutorial.allows_live_events() and events.mochi_fever_ready:
		data.mochi_petted = true
		data.mochi_pets += 1
		data.coins += 25
		var cat_f: Sprite2D = rooms[0].props.sleeping_tabby
		rooms[0].bounce(cat_f)
		rooms[0].spawn_hearts(cat_f.global_position - Vector2(0, 70), 4)
		rooms[0].popup(cat_f.global_position - Vector2(45, 70), "LUCKY FEVER!  +25 C")
		events.trigger_mochi_fever()
		return
	if cat_wait > 0: return
	cat_wait = 10
	data.mochi_petted = true
	data.mochi_pets += 1
	var cat: Sprite2D = rooms[0].props.sleeping_tabby
	rooms[0].bounce(cat)
	rooms[0].spawn_hearts(cat.global_position - Vector2(0, 70), 3)
	rooms[0].popup(cat.global_position - Vector2(45, 70), "Purr…  +25 C")
	data.coins += 25
	tutorial.on_game_event("pet")
	commit("purr")

func use_vending(key: String) -> void:
	var at := rooms[0].anchor(key) + Vector2(95, -238)
	if vending_wait > 0:
		rooms[0].popup(at, "Ready in %ds" % ceili(vending_wait))
		return
	vending_wait = 24
	data.coins += 38
	rooms[0].popup(at, "+38 C")
	commit("scan")

func claim_delivery(key: String) -> void:
	if not room_open(3) or not rooms[3].props.has(key): return
	var at := rooms[3].anchor(key) - Vector2(0, 111)
	var now := Time.get_unix_time_from_system()
	var seconds := float(data.crate_ready.get(key, 0)) - now
	if seconds > 0:
		rooms[3].popup(at, "Ready in %ds" % ceili(seconds))
		return
	data.crate_ready[key] = now + 55
	data.crates += 1
	rooms[3].bounce(rooms[3].props[key])
	rooms[3].popup(at, "+1 free R&D crate")
	commit("upgrade")

func idle_rate_per_min() -> int:
	return maxi(1, roundi(base_idle_rate_per_min()))

func trigger_rush_boost() -> bool:
	if not tutorial.feature_visible("rush"): return false
	if rush_charge < RUSH_GOAL or fever > 0.0: return false
	rush_charge = 0
	fever = 20.0
	data.fevers_triggered += 1
	spawn_wait = 0.0
	commit("fever")
	hud.toast("COZY RUSH 2×!", "20s of double checkout coins & super-fast shoppers!", true)
	return true

## Cooldown, promo count and the every-5th VIP wave are spent only when the
## promo does something: a shopper walks in, or a full queue pays a promo tip.
func street_promote() -> bool:
	if not tutorial.feature_visible("promo"): return false
	if promo_wait > 0.0: return false
	var vip_wave: bool = (data.promos_used + 1) % 5 == 0
	var ripple_at := entrance() if current_room == 1 else Vector2(540, 1180)
	var stage: Stage = rooms[current_room] if current_room >= 0 and current_room < rooms.size() else null
	var caption := ""
	if has_queue_room():
		if spawn_shopper(vip_wave) == null:
			if stage != null: stage.popup(ripple_at - Vector2(0, 90), "Restock shelves first!")
			return false
		caption = "VIP Wave Invited!" if vip_wave else "Come on in!"
	else:
		data.coins += 20
		caption = "+20 C Promo Tip!"
	promo_wait = 6.0
	data.promos_used += 1
	if stage != null:
		stage.promo_ripple(ripple_at)
		stage.popup(ripple_at - Vector2(0, 90), caption)
	commit("upgrade")
	return true

func cycle_lighting_mode() -> void:
	data.lighting_mode = (data.lighting_mode + 1) % LIGHTING_MODES.size()
	commit("restock", true)

func select_theme(id: String) -> bool:
	if not theme_pack.activate(id): return false
	theme_pack.save_pref()
	return true

## Sunset and night strength (0..1) for a clock phase:
## 0.0..0.36 Day -> Sunset -> 0.58..0.96 Midnight -> Dawn.
static func phase_levels(p: float) -> Dictionary:
	var sunset := 0.0
	var night := 0.0
	if p >= 0.36 and p < 0.66:
		sunset = sin(clampf((p - 0.36) / 0.30, 0.0, 1.0) * PI)
	if p >= 0.58 and p < 0.96:
		night = sin(clampf((p - 0.58) / 0.38, 0.0, 1.0) * PI)
	return {"sunset": sunset, "night": night}

## Gameplay midnight. Depends on simulation_phase alone, never on lighting_mode.
func is_sim_midnight() -> bool:
	return float(phase_levels(simulation_phase).night) > MIDNIGHT_LEVEL

## The phase the screen shows: the live clock, or a fixed look chosen in Settings.
func visual_phase() -> float:
	match int(data.lighting_mode):
		1: return 0.15 # Daylight
		2: return 0.52 # Golden Sunset
		3: return 0.82 # Cozy Midnight
	return simulation_phase

func snap_lighting() -> void:
	var lit := phase_levels(visual_phase())
	lit_sunset = float(lit.sunset)
	lit_night = float(lit.night)

## Presentation only. The label names the selected look; the wash follows eased
## levels, so changing mode cross-fades and Sunset blends into Midnight.
func visual_atmosphere() -> Dictionary:
	var target := phase_levels(visual_phase())
	var label := "Day"
	if float(target.night) > MIDNIGHT_LEVEL: label = "Night"
	elif float(target.sunset) > 0.0: label = "Sunset"
	var sunset_alpha := lit_sunset * 0.18
	var night_alpha := lit_night * 0.30
	var wash := Color(0, 0, 0, 0)
	var total := sunset_alpha + night_alpha
	if total > 0.004:
		wash = SUNSET_WASH.lerp(MIDNIGHT_WASH, night_alpha / total)
		wash.a = sunset_alpha + night_alpha - sunset_alpha * night_alpha
	return {"label": label, "wash": theme_pack.capped_wash(wash), "sunset": lit_sunset, "night": lit_night}

func export_calendar(tabs := []) -> Dictionary:
	var target: Array = tabs if not tabs.is_empty() else data.expenses
	var res: Dictionary = Calendar.export_tabs(target, data.ics_include_details)
	hud.toast("Stealth iPhone Alerts" if res.ok else "Export skipped", str(res.message), res.ok)
	return res

func pillars() -> Vector3i:
	return Vector3i(5 + data.decor.count(true) * 9, 5 + (data.staff[0] + data.staff[1] + data.staff[2] + data.staff[3]) * 6, 5 + 18 * data.recipes.size() + data.cafe_rating)

func rank_name() -> String:
	var p := pillars()
	var total := p.x + p.y + p.z
	if total >= 151: return "GOLD"
	if total >= 65: return "SILVER"
	if total >= 38: return "BRONZE II"
	return "BRONZE I"

func decor_block(index: int) -> String:
	if data.decor[index]: return "Installed"
	if DECOR[index][3] >= 2 and not tutorial.feature_visible(Tutorial.ROOMS[DECOR[index][3]]): return "Keep serving to unlock"
	if index == 11 and not room_open(2): return "Unlock Ramen first"
	if index == 12 and not room_open(3): return "Unlock Backroom first"
	return ""

func buy_decor(index: int) -> void:
	if not tutorial.allows_action("buy", {"index": index}): return
	var cost: int = DECOR[index][1]
	if decor_block(index) != "" or data.coins < cost: return
	data.coins -= cost
	data.decor[index] = true
	var target: int = DECOR[index][3]
	if hud.page == 0:
		hud.close_page()
		visit(target)
	rooms[target].furnish(index != 0)
	if index == 0: rooms[1].install_chiller()
	if tutorial.is_active(): tutorial.on_game_event("bought")
	elif index in [0, 4]:
		var station := 2 if index == 0 else 3
		if spawn_shopper(false, station) == null: pending_orders.append(station)
	elif index in [1, 11]:
		for seat in rooms[2].cafe_seats: rooms[2].spawn_hearts(seat.global_position - Vector2(0, 96), 2)
	for stage in rooms: stage.update_doors()
	update_stock()
	commit("upgrade", true)
	if index != 0: hud.toast("New fixture installed", DECOR[index][0])

func staff_cost(index: int) -> int:
	return roundi(STAFF[index][1] * pow(1.65, data.staff[index]))

func buy_staff(index: int) -> void:
	if not tutorial.feature_visible("staff"): return
	var cost := staff_cost(index)
	if not room_open(STAFF[index][3]) or data.staff[index] >= 3 or data.coins < cost: return
	data.coins -= cost
	data.staff[index] += 1
	var stage: Stage = rooms[STAFF[index][3]]
	stage.furnish(true)
	if data.staff[index] == 1 and index in [0, 2]:
		if hud.page == 1:
			hud.close_page()
			visit(STAFF[index][3])
		if index == 0:
			scan_wait = 3.3
			if line.is_empty() and browsing.is_empty(): spawn_shopper()
		else:
			stage.spawn_sparkles(stage.anchor("restocker") - Vector2(0, 80))
			stock_wait = 7.0
	update_stock()
	commit("upgrade", true)
	hud.toast("Welcome to the crew" if data.staff[index] == 1 else "Training complete", STAFF[index][0])

func toggle_sound() -> void:
	data.sound_enabled = not data.sound_enabled
	sfx.set_enabled(data.sound_enabled)
	commit("restock")

func open_crate() -> void:
	var slot := data.board.find("")
	if slot < 0 or data.coins < 15 and data.crates == 0: return
	if data.crates > 0: data.crates -= 1
	else: data.coins -= 15
	if data.bag.is_empty():
		data.bag = INGREDIENTS.duplicate() + INGREDIENTS.duplicate()
		data.bag.shuffle()
		if data.recipes.is_empty() and data.board.count("") == data.board.size() and data.parts.is_empty():
			for i in 2: data.bag.erase("bun")
			data.bag.append_array(["bun", "bun"])
	data.board[slot] = data.bag.pop_back()
	commit("restock", true)

func pick_ingredient(index: int) -> void:
	var key: String = data.board[index]
	if key.is_empty(): return
	if index == merge_selection:
		merge_selection = -1
	elif merge_selection >= 0 and data.board[merge_selection] == key:
		data.board[merge_selection] = ""
		data.board[index] = ""
		merge_selection = -1
		data.parts[key] = int(data.parts.get(key, 0)) + 1
		data.coins += 9
		var discovered := false
		for recipe in RECIPE_BOOK:
			if recipe[0] in data.recipes: continue
			var ready := true
			for part in recipe[1]:
				if int(data.parts.get(part, 0)) == 0: ready = false
			if ready:
				data.recipes.append(recipe[0])
				data.coins += 140
				discovered = true
				hud.toast("Recipe discovered  +140 C", recipe[0] + "  /  +18 Product")
		if not discovered: hud.toast("Ingredient merged  +9 C", key.capitalize() + " is ready for recipe testing.")
		commit("upgrade", true)
		return
	else:
		merge_selection = index
	hud.refresh_page()

func settle(tab: Dictionary) -> void:
	var month := Save.month_key()
	if not data.expenses.any(func(entry): return is_same(entry, tab)) or tab.settled_month == month: return
	tab.settled = true
	tab.settled_month = month
	data.tabs_ever_settled += 1
	var is_authored: bool = bool(tab.get("authored", false))
	var claimed_this_month: int = int(data.monthly_tab_rewards.get(month, 0))
	if is_authored and claimed_this_month < 4:
		data.monthly_tab_rewards[month] = claimed_this_month + 1
		data.coins += 200
		data.crates += 2
		data.tickets += 1
		# Never shorten a longer Cozy Rush that is already running.
		fever = maxf(fever, 15.0)
		spawn_wait = 0
		commit("fever", true)
	else:
		# Custom or extra tabs still settle and cheer; the +25 C tidy-up bonus is
		# paid at most once per local calendar day.
		var today := Events.today_key()
		if data.last_custom_bonus_date != today:
			data.last_custom_bonus_date = today
			data.coins += 25
		commit("upgrade", true)
	story.cheer()

static func days_in_month(year: int, month: int) -> int:
	if month == 2: return 29 if year % 4 == 0 and (year % 100 != 0 or year % 400 == 0) else 28
	return 30 if month in [4, 6, 9, 11] else 31

func upcoming() -> Dictionary:
	var now := Time.get_date_dict_from_system()
	var best := {}
	var nearest := 64
	for tab in data.expenses:
		if tab.settled: continue
		var last_day := days_in_month(now.year, now.month)
		var reminder := mini(tab.notice, last_day)
		var due := mini(tab.day, last_day)
		var priority := reminder if reminder >= now.day else (due if due >= now.day else reminder + last_day)
		if priority < nearest:
			nearest = priority
			best = tab
	return best

func check_notice() -> void:
	var today := Time.get_date_dict_from_system()
	var stamp := "%d-%d-%d" % [today.year, today.month, today.day]
	if notice_stamp == stamp: return
	notice_stamp = stamp
	var month := Save.month_key()
	var last_day := days_in_month(today.year, today.month)
	var changed := false
	for tab in data.expenses:
		var settled: bool = tab.settled_month == month
		if tab.settled != settled:
			tab.settled = settled
			changed = true
	if changed: hud.refresh_page()
	for tab in data.expenses:
		if not tab.settled and (mini(tab.notice, last_day) == today.day or mini(tab.day, last_day) == today.day):
			hud.toast("Store reminder", "%s  /  Due day %d" % [tab.title, mini(tab.day, last_day)])
			return

func commit(cue := "", refresh_page := false) -> void:
	if cue != "" and data.sound_enabled: sfx.cue(cue)
	data.save()
	hud.update_live()
	# Requests cards show live progress, so keep that tab current while it is open.
	if refresh_page or (hud.page == 5 and hud.book_tab == 2): hud.refresh_page()
