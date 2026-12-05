extends Node2D

const Save := preload("res://scripts/SaveManager.gd")
const Synth := preload("res://scripts/SfxSynth.gd")
const Customer := preload("res://scripts/CustomerActor.gd")
const Stage := preload("res://scripts/RoomStage.gd")
const UI := preload("res://scripts/StoreUI.gd")
const Art := preload("res://scripts/MartArt.gd")
const Ground := preload("res://scripts/Neighborhood.gd")
const ROOM_NAMES := ["Street", "Main Mart", "Ramen", "Backroom"]
const V1 := "res://assets/"
const DECOR := [
	["Mart Fit-Out", 240, "Bright tile, warm pendants and a new checkout."],
	["Ramen & Coffee Corner", 550, "Open a cafe with seated guests and steady tips."],
	["Backroom & Delivery Dock", 650, "Open the dock for delivery coins and R&D crates."],
	["Drink Cooler", 190, "Stock cold drinks and take more orders."],
	["Hot Food Bar", 230, "Add hot snacks to the shelves and menu."],
	["Slurpee Machine", 260, "Pour frozen drinks with a checkout bonus."],
	["Vending Machine", 110, "Install it on the Street and tap to collect coins."],
	["Potted Plants", 95, "Bring two new plants to the Main Mart."]
]
const STAFF := [
	["Cashier Helper", 170, "Automatically scans the first shopper in line.", 1],
	["Barista", 230, "Serves more tips and raises the cafe's Product rating.", 2],
	["Restocker", 250, "Refills the lowest shelf and expands capacity.", 3],
	["Street Greeter", 115, "Brings more shoppers off the street and into the Mart.", 0]
]
const INGREDIENTS := ["noodles", "chili", "ice", "berry", "bean", "milk", "bun"]
const RECIPE_BOOK := [
	["Spicy Ramen", ["noodles", "chili"]],
	["Berry Slurpee", ["ice", "berry"]],
	["Iced Latte", ["bean", "milk"]],
	["Cheese Siopao", ["bun"]]
]
const ORDER_ART := ["icon_ramen", "icon_coffee", "icon_drink", "icon_hotdog", "icon_slurpee"]
const BROWSE := [Vector2(168, 245), Vector2(256, 189), Vector2(220, 155), Vector2(136, 342), Vector2(342, 108)]
const ENTRY := Vector2(153, 467)
const AISLE := Vector2(238, 414)
const HOME_VIEWS := [Vector2(498, 548), Vector2(576, 596), Vector2(537, 608), Vector2(543, 610)]

var data := Save.new()
var sfx := Synth.new()
var hud := UI.new()
var rooms: Array[Stage] = []
var current_room := 1
var camera_target := Vector2.ZERO
var saved_views := {}
var line: Array[Customer] = []
var shopper: Customer
var fever := 0.0
var spawn_wait := 0.35
var scan_wait := 0.0
var stock_wait := 0.0
var street_wait := 0.35
var tips_wait := 0.0
var cat_wait := 0.0
var vending_wait := 0.0
var delivery_wait := 0.0
var hud_wait := 0.0
var notice_stamp := ""
var pointer_down := false
var dragging := false
var pointer_origin := Vector2.ZERO
var pointer_last := Vector2.ZERO
var merge_selection := -1

@onready var ground = $Neighborhood
@onready var camera: Camera2D = $Camera2D

func _ready() -> void:
	add_child(sfx)
	sfx.volume_db = -7 if data.sound_enabled else -80
	for i in ROOM_NAMES.size():
		var stage := Stage.new()
		$Rooms.add_child(stage)
		stage.setup(i)
		stage.furnish(self)
		rooms.append(stage)
	$Interface.add_child(hud)
	hud.setup(self)
	get_viewport().size_changed.connect(update_camera)
	get_window().focus_exited.connect(cancel_gesture)
	visit(1)
	update_stock()
	if OS.get_cmdline_user_args().has("--portrait-preview") and DisplayServer.get_name() != "headless":
		get_window().mode = Window.MODE_WINDOWED
		get_window().size = Vector2i(450, 800)

func update_camera() -> void:
	var size := get_viewport_rect().size
	var fit := clampf(size.x / 1080.0, 1, 2.05)
	camera.zoom = Vector2.ONE * (2.04 + (fit - 1.0) * 1.38)
	camera_target = bounded(camera_target)
	camera.position = camera_target

func bounded(point: Vector2) -> Vector2:
	var half := get_viewport_rect().size / (camera.zoom * 2.0)
	var area := Rect2(-18, 48, 1120, 972)
	var minimum := area.position + half
	var maximum := area.end - half
	return Vector2(clampf(point.x, minf(minimum.x, area.get_center().x), maxf(maximum.x, area.get_center().x)),
		clampf(point.y, minf(minimum.y, area.get_center().y), maxf(maximum.y, area.get_center().y)))

func room_open(index: int) -> bool:
	return index < 2 or data.decor[index - 1]

func visit(index: int) -> bool:
	if not room_open(index):
		hud.open_page(0, "Unlock %s in Decor" % ROOM_NAMES[index])
		return false
	if camera_target != Vector2.ZERO: saved_views[current_room] = camera_target
	current_room = index
	for i in rooms.size(): rooms[i].visible = i == index
	ground.set_skin(rooms[index].skin)
	camera_target = saved_views.get(index, HOME_VIEWS[index])
	update_camera()
	hud.update_live()
	hud.show_room_tip(index)
	return true

func cancel_gesture() -> void:
	pointer_down = false
	dragging = false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11:
			toggle_fullscreen()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE:
			if not hud.dismiss() and get_window().mode == Window.MODE_FULLSCREEN: toggle_fullscreen()
			get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not hud.is_overlay_open():
		pointer_down = true
		dragging = false
		pointer_origin = event.position
		pointer_last = event.position
		get_viewport().set_input_as_handled()

# Touch uses Godot's mouse emulation, so a swipe and a mouse drag have the
# same threshold and a release still reaches us when it crosses a HUD pill.
func _input(event: InputEvent) -> void:
	if not pointer_down: return
	if event is InputEventMouseMotion:
		if event.position.distance_to(pointer_origin) > 15: dragging = true
		if dragging:
			camera_target = bounded(camera_target - (event.position - pointer_last) / camera.zoom)
		pointer_last = event.position
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		if not dragging and event.position.distance_to(pointer_origin) <= 15 and not hud.is_overlay_open():
			tap_world(get_viewport().get_canvas_transform().affine_inverse() * event.position)
		cancel_gesture()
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
	if current_room == 1 and not line.is_empty():
		var first := line[0]
		if first.at_register and (first.bubble.get_global_rect().grow(13).has_point(at) or first.avatar.get_rect().has_point(first.avatar.to_local(at)) and first.avatar.is_pixel_opaque(first.avatar.to_local(at))):
			scan()
			return
	rooms[current_room].hit(at)

func _process(delta: float) -> void:
	camera.position = camera.position.lerp(camera_target, 1.0 - exp(-19.0 * delta))
	fever = maxf(0, fever - delta)
	cat_wait = maxf(0, cat_wait - delta)
	vending_wait = maxf(0, vending_wait - delta)
	delivery_wait = maxf(0, delivery_wait - delta)
	spawn_wait -= delta
	if shopper == null and line.size() < 3 and spawn_wait <= 0: spawn_shopper()
	if data.staff[0] > 0:
		scan_wait += delta
		if scan_wait > 6.0 - data.staff[0] * 1.1: scan()
	if data.staff[2] > 0:
		stock_wait += delta
		if stock_wait > 9.0 - data.staff[2] * 1.4:
			stock_wait = 0
			var lowest := -1
			for index: int in rooms[1].shelves:
				if lowest < 0 or data.stock[index] < data.stock[lowest]: lowest = index
			if lowest >= 0 and data.stock[lowest] <= 2: restock(lowest, true)
	if current_room == 0:
		street_wait -= delta
		if street_wait <= 0: spawn_passerby()
	if room_open(2):
		tips_wait += delta
		if tips_wait >= 22.0 - 3.0 * data.staff[1]: cafe_tips()
	hud_wait += delta
	if hud_wait >= 0.22:
		hud_wait = 0
		hud.update_live()
		check_notice()

func tile(at: Vector2) -> Vector2:
	return Ground.tile(at.x, at.y)

func make_customer(parent: Node, food: int, premium := false, flip := false) -> Customer:
	var c := Customer.new()
	parent.add_child(c)
	var key := "customer_vip" if premium else "customer_%d" % randi_range(1, 3)
	c.setup(Art.texture(V1 + "characters/" + key + ".png"), Art.texture(V1 + "ui/" + ORDER_ART[food] + ".png"), premium, flip)
	return c

func spawn_shopper() -> void:
	var active: Array = rooms[1].shelves.keys()
	var in_stock := active.filter(func(i): return data.stock[i] > 0)
	if in_stock.is_empty():
		spawn_wait = 1.0
		return
	var index: int = in_stock.pick_random()
	var c := make_customer(rooms[1].actors, index, randf() < (0.62 if fever > 0 else 0.12))
	c.station = index
	c.speed = 176 if fever > 0 else 137
	c.position = tile(ENTRY)
	shopper = c
	var browse: Vector2 = BROWSE[index]
	if rooms[1].skin == 2 and index == 0: browse = Vector2(248, 339)
	var turn := Vector2(282, browse.y) if browse.y < 200 else Vector2(browse.x, 390)
	var corner := Vector2(turn.x, 390)
	c.walk([tile(AISLE), tile(corner), tile(turn), tile(browse)], func():
		c.bubble.show()
		await get_tree().create_timer(0.8).timeout
		if data.stock[index] > 0: data.stock[index] -= 1
		update_stock()
		c.bubble.hide()
		c.walk([tile(turn), tile(corner), tile(AISLE)], func():
			line.append(c)
			shopper = null
			align_line()
			spawn_wait = 0.45 if fever > 0 else 2.7 - 0.6 * data.staff[3]
		)
	)

func align_line() -> void:
	for i in line.size():
		var c := line[i]
		c.at_register = false
		c.bubble.hide()
		c.walk([tile(Vector2(383 - 53 * i, 275 + 57 * i))], func():
			c.at_register = line.find(c) == 0
			c.show_checkout(c.at_register)
		)

func scan() -> void:
	if line.is_empty() or not line[0].at_register: return
	var c: Customer = line.pop_front()
	var pay: int = (50 + c.station * 6 + data.staff[0] * 4) * (2 if c.vip else 1) * (2 if fever > 0 else 1)
	data.customers_served += 1
	scan_wait = 0
	c.bubble.hide()
	c.at_register = false
	rooms[1].popup(c.position + Vector2(0, -150), "+%d C" % pay)
	c.walk([tile(Vector2(467, 385)), tile(Vector2(335, 465)), tile(ENTRY)], c.queue_free)
	align_line()
	data.coins += pay
	commit("scan")

func update_stock() -> void:
	rooms[1].update_stock(data.stock, capacity())

func capacity() -> int:
	return 6 + 2 * int(data.staff[2])

func restock(index: int, automatic := false) -> void:
	if data.stock[index] >= capacity() or not rooms[1].shelves.has(index): return
	data.stock[index] = capacity()
	var sprite: Sprite2D = rooms[1].shelves[index].sprite
	rooms[1].bounce(sprite)
	rooms[1].popup(sprite.global_position + Vector2(0, -88), "RESTOCKED", Color("#c7ffdb"))
	update_stock()
	commit("" if automatic else "restock")

func spawn_passerby() -> void:
	street_wait = randf_range(2.8, 5.0) - 0.30 * data.staff[3]
	var flip := randf() < 0.5
	var c := make_customer(rooms[0].actors, 0, false, flip)
	var v := randf_range(433, 470)
	c.position = Ground.tile(540 if flip else -55, v)
	c.speed = randf_range(84, 120)
	c.walk([Ground.tile(-55 if flip else 540, v)], c.queue_free)

func cafe_tips() -> void:
	tips_wait = 0
	var pay := 23 + 12 * int(data.staff[1]) + 6 * data.recipes.size()
	data.coins += pay
	data.cafe_rating = mini(15, data.cafe_rating + (2 if data.staff[1] > 0 else 1))
	if current_room == 2 and not rooms[2].cafe_seats.is_empty():
		var guest: Sprite2D = rooms[2].cafe_seats.pick_random()
		rooms[2].popup(guest.global_position - Vector2(0, 154), "+%d C TIP" % pay)
	commit()

func pet_cat() -> void:
	if cat_wait > 0: return
	cat_wait = 10
	rooms[0].bounce(rooms[0].cat)
	rooms[0].popup(rooms[0].cat.global_position - Vector2(0, 66), "PURR  +25 C")
	data.coins += 25
	commit("scan")

func use_vending() -> void:
	if vending_wait > 0:
		rooms[0].popup(Ground.tile(441, 189) - Vector2(0, 130), "READY IN %ds" % ceili(vending_wait))
		return
	vending_wait = 24
	data.coins += 38
	rooms[0].popup(Ground.tile(441, 189) - Vector2(0, 128), "+38 C")
	commit("scan")

func claim_delivery() -> void:
	if delivery_wait > 0:
		rooms[3].popup(Ground.tile(152, 365) - Vector2(0, 65), "NEXT IN %ds" % ceili(delivery_wait))
		return
	delivery_wait = 55
	data.crates += 1
	data.coins += 60
	rooms[3].popup(Ground.tile(152, 365) - Vector2(0, 65), "+60 C  +1 CRATE")
	commit("upgrade")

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
	if index in [3, 4, 5] and not data.decor[0]: return "Needs Mart Fit-Out"
	return ""

func buy_decor(index: int) -> void:
	var cost: int = DECOR[index][1]
	if decor_block(index) != "" or data.coins < cost: return
	data.coins -= cost
	data.decor[index] = true
	for i in rooms.size(): rooms[i].furnish(self)
	ground.set_skin(rooms[current_room].skin)
	update_stock()
	commit("upgrade", true)
	hud.toast("Facility upgraded", DECOR[index][0])

func staff_cost(index: int) -> int:
	return roundi(STAFF[index][1] * pow(1.65, data.staff[index]))

func buy_staff(index: int) -> void:
	var cost := staff_cost(index)
	if not room_open(STAFF[index][3]) or data.staff[index] >= 3 or data.coins < cost: return
	data.coins -= cost
	data.staff[index] += 1
	var room: int = STAFF[index][3]
	rooms[room].furnish(self)
	update_stock()
	commit("upgrade", true)
	hud.toast("Welcome to the crew" if data.staff[index] == 1 else "Training complete", STAFF[index][0])

func toggle_sound() -> void:
	data.sound_enabled = not data.sound_enabled
	sfx.volume_db = -7 if data.sound_enabled else -80
	commit("restock")

func open_crate() -> void:
	var slot := data.board.find("")
	if slot < 0 or data.coins < 15 and data.crates == 0: return
	if data.crates > 0: data.crates -= 1
	else: data.coins -= 15
	if data.bag.is_empty():
		data.bag = INGREDIENTS.duplicate() + INGREDIENTS.duplicate()
		data.bag.shuffle()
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
	if tab.settled: return
	tab.settled = true
	data.coins += 500
	data.crates += 3
	fever = 15.0
	spawn_wait = 0
	commit("fever", true)
	hud.toast("RUSH HOUR FEVER  /  15s", "+500 C and 3 free crates. Checkout pays double!")

func upcoming() -> Dictionary:
	var now := Time.get_date_dict_from_system()
	var today := int(now.day) if now.month == 12 else 1
	var best := {}
	var nearest := 64
	for tab in data.expenses:
		if tab.settled: continue
		var day := int(tab.notice) if today <= int(tab.notice) else int(tab.day)
		var priority := day if day >= today else day + 31
		if priority < nearest:
			nearest = priority
			best = tab
	return best

func check_notice() -> void:
	var today := Time.get_date_dict_from_system()
	var stamp := "%d-%d-%d" % [today.year, today.month, today.day]
	if notice_stamp == stamp: return
	notice_stamp = stamp
	if today.month != 12: return
	for tab in data.expenses:
		if not tab.settled and (tab.notice == today.day or tab.day == today.day):
			hud.toast("Store reminder", "%s  /  Dec %d" % [tab.title, tab.day])
			return

func commit(cue := "", refresh_page := false) -> void:
	if cue != "" and data.sound_enabled: sfx.cue(cue)
	data.save()
	hud.update_live()
	if refresh_page: hud.refresh_page()
