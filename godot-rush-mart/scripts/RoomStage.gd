extends Node2D

const Style := preload("res://scripts/MartStyle.gd")
const Art := preload("res://scripts/MartArt.gd")
const Ground := preload("res://scripts/Neighborhood.gd")
const V1 := "res://assets/"
const V2 := "res://assets_v2/"
const SCENERY := [
	"zone1_street", "zone2_main_starter", "zone2_main_upgraded", "zone3_ramen_cafe", "zone4_backroom"
]
const PROPS := {
	"vending_machine": Vector2(176, 367.6), "stray_cat": Vector2(160, 202),
	"street_bench": Vector2(192, 232.8), "potted_plant": Vector2(144, 293.2),
	"starter_rack": Vector2(208, 324), "starter_register": Vector2(192, 264.8),
	"ramen_bar_table": Vector2(224, 280.4), "hot_water_station": Vector2(160, 339.6),
	"cafe_stool": Vector2(128, 229.2), "coffee_bar": Vector2(256, 328),
	"delivery_pallet": Vector2(256, 272.4), "stock_crates": Vector2(208, 291.6),
	"manager_desk": Vector2(224, 308.8)
}
const OLD_PROPS := {
	"drink_cooler": Vector2(238, 380), "snack_shelf": Vector2(228, 385),
	"hot_food_bar": Vector2(272, 346), "slurpee_machine": Vector2(199, 398),
	"checkout_counter": Vector2(233, 396)
}
var actors := Node2D.new()
var effects := Node2D.new()
var shell := Sprite2D.new()
var furniture: Node2D
var targets: Array[Dictionary] = []
var shelves := {}
var counter: Sprite2D
var cat: Sprite2D
var cafe_seats: Array[Sprite2D] = []
var number: int
var skin: int

func setup(index: int) -> void:
	number = index
	add_child(shell)
	shell.centered = false
	add_child(actors)
	actors.y_sort_enabled = true
	add_child(effects)
	effects.z_index = 3

func furnish(game: Node) -> void:
	skin = number + 1 if number >= 2 else number
	if number == 1 and game.data.decor[0]: skin = 2
	shell.texture = Art.texture(V2 + "zones/" + SCENERY[skin] + ".png")
	shell.position.y = 1000.0 - shell.texture.get_height()
	if is_instance_valid(furniture):
		actors.remove_child(furniture)
		furniture.queue_free()
	furniture = Node2D.new()
	furniture.y_sort_enabled = true
	actors.add_child(furniture)
	targets.clear()
	shelves.clear()
	cafe_seats.clear()
	match number:
		0:
			put("street_bench", 481, 312, 0.66)
			put("potted_plant", 90, 195, 0.73)
			cat = put("stray_cat", 101, 382, 0.69)
			target(cat, game.pet_cat)
			if game.data.decor[6]:
				target(put("vending_machine", 441, 189, 0.74), game.use_vending)
			if game.data.staff[3] > 0: put("staff_greeter", 276, 243, 0.53)
		1:
			if skin == 2:
				if game.data.decor[3]: station(game, "drink_cooler", 112, 35, 0.76, 2)
				if game.data.decor[4]: station(game, "hot_food_bar", 77, 249, 0.70, 3)
				if game.data.decor[5]: station(game, "slurpee_machine", 310, 43, 0.69, 4)
				station(game, "snack_shelf", 209, 249, 0.73, 0)
				station(game, "snack_shelf", 179, 100, 0.66, 1)
			else:
				station(game, "starter_rack", 47, 183, 0.89, 0)
				station(game, "starter_rack", 211, 98, 0.85, 1)
			put("manager", 383, 116, 0.46)
			counter = put("checkout_counter" if skin == 2 else "starter_register", 389, 164, 0.68 if skin == 2 else 0.91)
			target(counter, game.scan)
			put("potted_plant", 59, 350, 0.65)
			if game.data.decor[7]:
				put("potted_plant", 463, 322, 0.73)
				put("potted_plant", 33, 138, 0.58)
			if game.data.staff[0] > 0: put("cashier_helper", 455, 104, 0.44)
		2:
			put("potted_plant", 52, 128, 0.74)
			put("hot_water_station", 141, 70, 0.86)
			put("coffee_bar", 365, 81, 0.91)
			put("potted_plant", 445, 207, 0.69)
			if game.data.staff[1] > 0: put("staff_barista", 270, 136, 0.53)
			put("cafe_stool", 143, 343, 0.88)
			cafe_seats.append(put("customer_seated_1", 143, 343, 0.59, false, 488))
			put("ramen_bar_table", 162, 279, 0.91)
			put("cafe_stool", 412, 290, 0.89)
			cafe_seats.append(put("customer_seated_2", 412, 290, 0.59, true, 704))
			put("ramen_bar_table", 343, 325, 0.89)
		3:
			put("manager_desk", 91, 148, 0.95)
			put("stock_crates", 392, 176, 0.94)
			put("delivery_pallet", 296, 100, 0.89)
			target(put("delivery_pallet", 152, 365, 0.93), game.claim_delivery)
			target(put("stock_crates", 334, 371, 0.91), game.claim_delivery)
			if game.data.staff[2] > 0: put("staff_restocker", 225, 249, 0.55)

func put(key: String, u: float, v: float, scale_factor: float, flipped := false, depth := -1.0) -> Sprite2D:
	var anchor: Vector2
	var path: String
	if PROPS.has(key):
		anchor = PROPS[key]
		path = V2 + "props/"
	elif OLD_PROPS.has(key):
		anchor = OLD_PROPS[key]
		path = V1 + "props/"
	elif key in ["manager", "cashier_helper"]:
		anchor = Vector2(194, 406)
		path = V1 + "characters/"
	else:
		anchor = Vector2(194, 400)
		path = V2 + "characters/"
	var origin := Node2D.new()
	origin.position = Ground.tile(u, v)
	if depth >= 0: origin.position.y = 452 + depth * 0.5
	furniture.add_child(origin)
	var sprite := Sprite2D.new()
	sprite.texture = Art.texture(path + key + ".png")
	sprite.centered = false
	sprite.offset = -anchor
	sprite.scale = Vector2(-1 if flipped else 1, 1) * scale_factor
	sprite.position = Ground.tile(u, v) - origin.position
	origin.add_child(sprite)
	return sprite

func target(sprite: Sprite2D, action: Callable) -> void:
	targets.append({"sprite": sprite, "control": null, "action": action, "depth": sprite.get_parent().position.y})

func station(game: Node, key: String, u: float, v: float, factor: float, index: int) -> void:
	var sprite := put(key, u, v, factor)
	target(sprite, game.restock.bind(index))
	var root: Node2D = sprite.get_parent()
	var badge := Style.panel(root, Rect2(-52, 5, 104, 31), Color("#432c39ed"), 12)
	var label := Style.label(badge, "", Rect2(0, 0, 104, 31), 15, Style.PAPER)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shelves[index] = {"sprite": sprite, "badge": badge, "label": label}
	targets.back().control = badge

func update_stock(stock: Array, capacity: int) -> void:
	for index: int in shelves:
		var row: Dictionary = shelves[index]
		var count: int = stock[index]
		row.badge.visible = count <= 2
		row.label.text = "REFILL  %d/%d" % [count, capacity]
		row.label.modulate = Color("#ffc5a1") if count == 0 else Color.WHITE

func hit(world_point: Vector2) -> bool:
	var sorted := targets.duplicate()
	sorted.sort_custom(func(a, b): return a.depth > b.depth)
	for item in sorted:
		var sprite: Sprite2D = item.sprite
		var control: Control = item.control
		var point := sprite.to_local(world_point)
		if (control != null and control.visible and control.get_global_rect().has_point(world_point)) or (sprite.get_rect().has_point(point) and sprite.is_pixel_opaque(point)):
			item.action.call()
			return true
	return false

func popup(at: Vector2, caption: String, color := Color("#ffe4a9")) -> void:
	var l := Style.label(effects, caption, Rect2(at.x - 120, at.y, 240, 34), 21, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("outline_size", 7)
	l.add_theme_color_override("font_outline_color", Color("#4d2b38"))
	var t := l.create_tween().set_parallel(true)
	t.tween_property(l, "position:y", l.position.y - 49, 1.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "modulate:a", 0.0, 0.48).set_delay(0.77)
	t.chain().tween_callback(l.queue_free)

func bounce(sprite: Sprite2D) -> void:
	var old := sprite.position.y
	var tween := sprite.create_tween()
	tween.tween_property(sprite, "position:y", old - 18.0, 0.13).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(sprite, "position:y", old, 0.34).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
