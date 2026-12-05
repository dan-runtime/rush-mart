extends Node2D

const Save := preload("res://scripts/SaveManager.gd")
const Synth := preload("res://scripts/SfxSynth.gd")
const Customer := preload("res://scripts/CustomerActor.gd")
const Door := preload("res://scripts/SlidingDoor.gd")
const UI := preload("res://scripts/StoreUI.gd")
const Style := preload("res://scripts/MartStyle.gd")
const COIN := preload("res://assets/ui/coin_icon.png")
const PEOPLE := [
	preload("res://assets/characters/customer_1.png"), preload("res://assets/characters/customer_2.png"),
	preload("res://assets/characters/customer_3.png"), preload("res://assets/characters/customer_vip.png")]
const ORDERS := [
	preload("res://assets/ui/icon_drink.png"), preload("res://assets/ui/icon_ramen.png"),
	preload("res://assets/ui/icon_coffee.png"), preload("res://assets/ui/icon_hotdog.png"),
	preload("res://assets/ui/icon_slurpee.png")]
const STATION := [0, 1, 2, 2, 0]
const BROWSE := [Vector2(2, 2.7), Vector2(2.4, 6), Vector2(7.3, 2.7),
	Vector2(7.3, 2.7), Vector2(7.25, 4.7)]
const ENTRY := Vector2(2.85, 9.94)
const CROSS := Vector2(4.55, 6.95)
const STATION_NAMES := ["COOLER", "SNACKS", "HOT BAR"]
var data := Save.new()
var sfx := Synth.new()
var hud := UI.new()
var door := Door.new()
var line: Array[Customer] = []
var shopper: Customer
var stock := [5, 5, 5]
var stations: Array[Node2D] = []
var badges: Array[Button] = []
var sign_light := Line2D.new()
var register: Node2D
var helper: Node2D
var slurpee: Node2D
var fever := 0.0
var combo := 0
var combo_time := 0.0
var spawn_time := 0.45
var scan_clock := 0.0
var cart_clock := 0.0
var ui_clock := 0.0
var browsing := false
var exiting := 0
var last_notice := ""
@onready var world: Node2D = $Diorama
@onready var actors: Node2D = $Diorama/ActorsAndProps

static func tile(p: Vector2) -> Vector2:
	return Vector2(540, 577) + p.x * Vector2(48, 24) + p.y * Vector2(-48, 24)

func _ready() -> void:
	get_viewport().size_changed.connect(center_store)
	center_store()
	add_child(sfx)
	stations.append(prop(preload("res://assets/props/drink_cooler.png"), Vector2(2, 1), Vector2(238, 380)))
	stations.append(prop(preload("res://assets/props/snack_shelf.png"), Vector2(2, 4.5), Vector2(228, 385)))
	stations.append(prop(preload("res://assets/props/hot_food_bar.png"), Vector2(7.35, 1), Vector2(272, 346)))
	slurpee = prop(preload("res://assets/props/slurpee_machine.png"), Vector2(8.6, 3.7), Vector2(199, 398))
	register = prop(preload("res://assets/props/checkout_counter.png"), Vector2(8, 7.8), Vector2(233, 396))
	prop(preload("res://assets/characters/manager.png"), Vector2(8.2, 6.6), Vector2(194, 406), 0.44)
	helper = prop(preload("res://assets/characters/cashier_helper.png"), Vector2(9.45, 6.8), Vector2(194, 406), 0.44)
	for i in stations.size():
		var b := Style.button(stations[i], "", Rect2(-83, 5, 166, 46), Style.INK, restock.bind(i), 19)
		badges.append(b)
	install_door()
	install_sign_light()
	$Interface.add_child(hud)
	hud.setup(self)
	apply_upgrades()
	refresh()
	check_notice()

func center_store() -> void:
	position = ((get_viewport_rect().size - Vector2(1080, 1920)) * 0.5).floor()

func prop(tex: Texture2D, at: Vector2, anchor: Vector2, factor := 0.625) -> Node2D:
	var root := Node2D.new()
	actors.add_child(root)
	root.position = tile(at)
	var sprite := Sprite2D.new()
	root.add_child(sprite)
	sprite.texture = tex
	sprite.centered = false
	sprite.offset = -anchor
	sprite.scale = Vector2.ONE * factor
	return root

func install_door() -> void:
	var shade := Polygon2D.new()
	shade.color = Color("#33455b")
	shade.polygon = PackedVector2Array([door.wall(10, 34), door.wall(214, 34), door.wall(214, 212), door.wall(10, 212)])
	$Diorama/StoreShell.add_child(shade)
	door.shell = $Diorama/StoreShell.texture
	actors.add_child(door)
	door.position = tile(ENTRY) + Vector2(0, 14)

func install_sign_light() -> void:
	# The awning face starts at art coordinates (15, 497, 278).
	var corner := Vector2(58, 555)
	sign_light.points = PackedVector2Array([corner + Vector2(12, 50),
		corner + Vector2(215, 151.5)])
	sign_light.width = 4
	sign_light.default_color = Style.MINT
	sign_light.antialiased = true
	$Diorama/StoreShell.add_child(sign_light)

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed): return
	var targets := stations.duplicate()
	targets.append(register)
	targets.sort_custom(func(a, b): return a.position.y > b.position.y)
	for root: Node2D in targets:
		var sprite: Sprite2D = root.get_child(0)
		var point := sprite.get_local_mouse_position()
		if sprite.get_rect().has_point(point) and sprite.is_pixel_opaque(point):
			if root == register: scan()
			else: restock(stations.find(root))
			get_viewport().set_input_as_handled()
			return

func _process(delta: float) -> void:
	fever = maxf(0.0, fever - delta)
	combo_time = maxf(0.0, combo_time - delta)
	if combo_time <= 0: combo = 0
	spawn_time -= delta
	if not shopper and line.size() < 3 and exiting == 0 and spawn_time <= 0:
		spawn()
	if browsing and shopper and stock[STATION[shopper.item]] > 0:
		join_line()
	scan_clock += delta
	cart_clock += delta
	if data.upgrades[3] > 0 and scan_clock >= 4.8 / (1 + 0.25 * int(data.upgrades[3])):
		scan()
	if data.upgrades[4] > 0 and cart_clock >= 7.0 / (1 + 0.2 * int(data.upgrades[4])):
		cart_clock = 0.0
		if stock.min() < capacity(): restock(stock.find(stock.min()))
	ui_clock += delta
	if ui_clock >= 0.2:
		ui_clock = 0
		hud.update_live()
		check_notice()
		var warm := 0.10 + 0.05 * sin(fever * 3) if fever > 0 else 0.0
		world.modulate = Color.WHITE.lerp(Color("#ffd05c"), warm * 3)

func spawn() -> void:
	var c := Customer.new()
	var premium := randf() < (0.72 if fever > 0 else 0.12)
	c.item = randi_range(0, 4 if slurpee.visible else 3)
	actors.add_child(c)
	c.setup(PEOPLE[3 if premium else randi_range(0, 2)], ORDERS[c.item], premium)
	c.speed = 290 if fever > 0 else 225
	c.position = tile(ENTRY)
	shopper = c
	door.pulse()
	var spot: Vector2 = BROWSE[c.item]
	c.walk([tile(Vector2(1.55, 9.0)), tile(Vector2(1.55, 6.95)), tile(CROSS), tile(Vector2(CROSS.x, spot.y)), tile(spot)], func():
		await get_tree().create_timer(0.65).timeout
		browsing = true
	)

func join_line() -> void:
	browsing = false
	var c := shopper
	stock[STATION[c.item]] -= 1
	var spot: Vector2 = BROWSE[c.item]
	c.walk([tile(Vector2(CROSS.x, spot.y)), tile(CROSS), tile(Vector2(slot(line.size()).x, CROSS.y))], func():
		line.append(c)
		shopper = null
		spawn_time = (0.35 if fever > 0 else 1.7) / (1.0 + 0.15 * int(data.upgrades[5]))
		align_customer(c)
	)
	update_stock()

func slot(index: int) -> Vector2:
	return Vector2(5.95 - index * 1.48, 8.55)

func align_customer(c: Customer) -> void:
	c.walk([tile(slot(line.find(c)))], func():
		c.at_register = true
		hud.update_live()
	)

func base_pay() -> int:
	return 45 + 12 * int(data.upgrades[0]) + 6 * int(data.upgrades[5])

func scan() -> void:
	if line.is_empty() or not line[0].at_register: return
	var c: Customer = line.pop_front()
	scan_clock = 0
	combo = mini(combo + 1, 5)
	combo_time = 18.0
	var pay := base_pay()
	if c.item in [2, 3]: pay += 20 * int(data.upgrades[1])
	if c.item == 4: pay += 28 * int(data.upgrades[2])
	if c.vip: pay *= 2
	if combo == 5: pay += 50
	if fever > 0: pay *= 2
	data.coins += pay
	data.customers_served += 1
	data.xp += 12
	while data.xp >= 60 * data.level:
		data.xp -= 60 * data.level
		data.level += 1
	c.bubble.hide()
	sound("scan")
	popup(register.position - Vector2(65, 120), "+%d C" % pay, Style.GOLD)
	if combo == 5: popup(register.position - Vector2(68, 176), "RUSH x5!", Style.CORAL)
	coins_burst()
	exiting += 1
	c.walk([tile(Vector2(5.95, 9.75)), tile(Vector2(3.5, 9.75))], func():
		door.pulse()
		c.walk([tile(ENTRY)], func():
			c.queue_free()
			exiting -= 1
		)
	)
	for waiting in line: align_customer(waiting)
	data.save()
	refresh()

func capacity() -> int:
	return 5 + int(data.upgrades[4])

func restock(index := -1) -> void:
	var all := index < 0
	for i in stock.size():
		if not all and i != index: continue
		stock[i] = capacity()
		var sprite: Sprite2D = stations[i].get_child(0)
		var bounce := create_tween()
		sprite.position.y = -10
		bounce.tween_property(sprite, "position:y", 0.0, 0.24).set_trans(Tween.TRANS_BOUNCE)
		popup(stations[i].position - Vector2(70, 125), "+STOCK!", Style.MINT)
	sound("restock")
	update_stock()

func cost(i: int) -> int:
	return roundi(float(Save.CATALOG[i][1]) * pow(1.55, int(data.upgrades[i])))

func purchase(i: int) -> void:
	if data.upgrades[i] >= 20 or data.coins < cost(i): return
	data.coins -= cost(i)
	data.upgrades[i] += 1
	apply_upgrades()
	sound("upgrade")
	data.save()
	refresh()
	hud.toast("Upgrade installed", Save.CATALOG[i][0])

func apply_upgrades() -> void:
	slurpee.visible = data.upgrades[2] > 0
	helper.visible = data.upgrades[3] > 0
	sign_light.visible = data.upgrades[5] > 0
	sign_light.width = 4.0 + minf(5.0, float(data.upgrades[5]))
	$Diorama/StoreShell.self_modulate = Color.WHITE.lerp(Color("#ffc9e9"), minf(0.65, 0.13 * int(data.upgrades[5])))

func settle(tab: Dictionary) -> void:
	if tab.settled: return
	tab.settled = true
	data.coins += 500
	fever = 15
	spawn_time = 0
	sound("fever")
	data.save()
	refresh()
	hud.toast("Rush Hour Fever   •   +500 C", "%s settled" % tab.title)

func alert_day(tab: Dictionary) -> int:
	var now := Time.get_date_dict_from_system()
	var today := int(now.day) if now.month == 12 else 1
	return int(tab.notice) if today <= int(tab.notice) else int(tab.day)

func upcoming() -> Dictionary:
	var now := Time.get_date_dict_from_system()
	var today := int(now.day) if now.month == 12 else 1
	var best := {}
	var earliest := 100
	for tab in data.expenses:
		if tab.settled: continue
		var day := alert_day(tab)
		var priority := day if day >= today else day + 31
		if priority < earliest:
			best = tab
			earliest = priority
	return best

func check_notice() -> void:
	var today := Time.get_date_dict_from_system()
	var key := "%d-%d-%d" % [today.year, today.month, today.day]
	if last_notice == key: return
	last_notice = key
	if today.month == 12:
		var due := []
		for tab in data.expenses:
			if not tab.settled and (tab.day == today.day or tab.notice == today.day):
				due.append(tab)
		if due.size() == 1:
			hud.preview(due[0])
		elif due.size() > 1:
			hud.toast("Rush Mart 24/7   •   Store reminder", "%d store tabs today   ·   Check your clipboard" % due.size())

func update_stock() -> void:
	for i in badges.size():
		badges[i].text = "%s   %d/%d" % [STATION_NAMES[i], stock[i], capacity()]
		badges[i].modulate = Color.WHITE if stock[i] > 0 else Style.CORAL

func refresh() -> void:
	update_stock()
	hud.update_live()
	hud.refresh_page()

func sound(kind: String) -> void:
	if data.sound_enabled: sfx.cue(kind)

func popup(at: Vector2, caption: String, tint: Color) -> void:
	var l := Style.label(world, caption, Rect2(at, Vector2(280, 68)), 40, tint)
	l.add_theme_constant_override("outline_size", 9)
	l.add_theme_color_override("font_outline_color", Style.INK)
	var t := create_tween().set_parallel(true)
	t.tween_property(l, "position:y", at.y - 72, 0.88).set_trans(Tween.TRANS_QUAD)
	t.tween_property(l, "modulate:a", 0.0, 0.38).set_delay(0.50)
	t.chain().tween_callback(l.queue_free)

func coins_burst() -> void:
	for i in 7:
		var p := Sprite2D.new()
		p.texture = COIN
		world.add_child(p)
		p.position = register.position - Vector2(0, 106)
		p.scale = Vector2.ONE * (29.0 / COIN.get_width())
		var t := create_tween().set_parallel(true)
		t.tween_property(p, "position", p.position + Vector2(randf_range(-100, 100), randf_range(-150, -64)), 0.52).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(p, "modulate:a", 0.0, 0.25).set_delay(0.27)
		t.chain().tween_callback(p.queue_free)
