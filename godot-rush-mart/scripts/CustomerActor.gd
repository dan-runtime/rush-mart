extends Node2D

const Style := preload("res://scripts/MartStyle.gd")
const Themes := preload("res://scripts/ThemeManager.gd")

var theme_pack: Themes
var avatar := Sprite2D.new()
var bubble: Panel
var picture: TextureRect
var tail := Polygon2D.new()
var motion: Tween
var steps: Tween
var speed := 335.0
var patience := 0.0
var leaving := false
var queued := false
var vip := false
var station := 0
var at_register := false
var order: Texture2D
var key: String
var order_key: String
var regular_id := ""
var regular_name := ""
var menu_item_id := ""
var is_fav_order := false
var accent_tint := Color.WHITE

func say(stock_key: String) -> void:
	var lines := ["Way cozier than HyperMart!", "Midnight fuel!", "Mochi is so cute!"]
	if regular_name != "": lines.append(regular_name + " approves!")
	if stock_key == "hot_food": lines.append("Warm siopao!")
	if stock_key in ["chiller", "slush"]: lines.append("Cold drinks are life!")
	var line: String = lines.pick_random()
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 41
	var left := clampf(global_position.x - width / 2.0, 12.0, theme_pack.canvas.x - width - 12.0)
	var card := Style.panel(self, Rect2(left - global_position.x, bubble.position.y - 64.0, width, 56),
		theme_pack.color("surface"), 20)
	card.add_theme_stylebox_override("panel", Style.box(theme_pack.color("surface"), 20, theme_pack.color("border")))
	card.z_index = 3
	var text := Style.label(card, line, Rect2(0, 0, width, 54), 24, theme_pack.color("ink"))
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tail_tip := Polygon2D.new()
	var tip_x := clampf(global_position.x - left + 37, 16, width - 16)
	tail_tip.polygon = PackedVector2Array([Vector2(tip_x - 10, 53), Vector2(tip_x + 10, 53), Vector2(tip_x, 64)])
	tail_tip.color = theme_pack.color("surface")
	card.add_child(tail_tip)
	var fade := card.create_tween()
	fade.tween_interval(1.05)
	fade.tween_property(card, "modulate:a", 0, 0.24)
	fade.tween_callback(card.queue_free)

func setup(pack: Themes, sprite_key: String, food_key: String, premium: bool, flipped: bool, reg := {}) -> void:
	key = sprite_key
	order_key = food_key
	vip = premium
	if not reg.is_empty():
		regular_id = str(reg.get("id", ""))
		regular_name = str(reg.get("name", ""))
		accent_tint = reg.get("tint", Color.WHITE)
	add_child(avatar)
	avatar.centered = false
	avatar.flip_h = flipped
	avatar.self_modulate = accent_tint
	bubble = Style.panel(self, Rect2(-50, -248, 100, 86), pack.color("surface"), 32)
	bubble.z_index = 2
	bubble.pivot_offset = bubble.size / 2
	bubble.draw.connect(func():
		if not at_register: return
		var at := Vector2(94, 7)
		bubble.draw_circle(at, 22, Color("#673822"))
		bubble.draw_circle(at, 19, Color("#27bc81"))
		bubble.draw_polyline(PackedVector2Array([at + Vector2(-10, 0), at + Vector2(-3, 7), at + Vector2(10, -8)]), Color.WHITE, 5, true)
	)
	tail.polygon = PackedVector2Array([Vector2(38, 82), Vector2(62, 82), Vector2(50, 100)])
	bubble.add_child(tail)
	picture = Style.icon(bubble, null, Rect2(16, 10, 68, 66))
	apply_theme(pack)
	bubble.hide()

func apply_theme(pack: Themes) -> void:
	theme_pack = pack
	avatar.texture = pack.texture("characters/" + key + ".png")
	var dimensions := avatar.texture.get_size()
	var height := (131.0 if vip else 130.0) * float(pack.manifest.get("slot_tuning", {}).get("character_height_multiplier", 1.0))
	avatar.offset = -Vector2(dimensions.x * 0.5, dimensions.y)
	avatar.scale = Vector2.ONE * height / dimensions.y
	bubble.position.y = -height - 108
	var fill := pack.color("surface")
	bubble.add_theme_stylebox_override("panel", Style.box(fill, 32, pack.color("border")))
	tail.color = fill
	order = pack.texture("ui/" + order_key + ".png")
	picture.texture = pack.texture("ui/coin_icon.png") if at_register else order

func show_checkout(first: bool) -> void:
	queued = not first
	bubble.queue_redraw()
	queue_redraw()
	picture.texture = theme_pack.texture("ui/coin_icon.png") if first else order
	bubble.modulate = Color.WHITE if first else Color(1, 1, 1, 0.72)
	bubble.show()

func walk(points: Array, done: Callable) -> void:
	if motion: motion.kill()
	if steps: steps.kill()
	steps = create_tween().set_loops()
	steps.tween_property(avatar, "position:y", -5.0, 0.16).set_trans(Tween.TRANS_SINE)
	steps.tween_property(avatar, "position:y", 0.0, 0.16).set_trans(Tween.TRANS_SINE)
	motion = create_tween()
	var origin := position
	for target: Vector2 in points:
		var dx := target.x - origin.x
		if absf(dx) > 4.0:
			var face_left := dx < 0.0
			motion.tween_callback(func(): avatar.flip_h = face_left)
		motion.tween_property(self, "position", target, maxf(0.025, origin.distance_to(target) / speed))
		origin = target
	motion.tween_callback(func():
		steps.kill()
		avatar.position = Vector2.ZERO
		if done.is_valid(): done.call()
	)


func wait_patiently(delta: float) -> void:
	var before := patience
	patience += delta
	if before < 8 and patience >= 8 or before < 18 and patience >= 18: queue_redraw()

func leave_happy() -> void:
	leaving = true
	queued = false
	queue_redraw()

func _draw() -> void:
	if theme_pack == null: return
	var ink := Color("#673822")
	var paper := Color("#fff7df")
	if queued or leaving:
		var bag := Vector2(62, -56)
		draw_arc(bag, 14, PI, TAU, 16, ink, 5, true)
		draw_style_box(Style.flat(Color("#f6c162"), 7, ink, 4), Rect2(bag - Vector2(25, 0), Vector2(50, 39 if leaving else 29)))
		if queued:
			for x in [-12, 0, 12]: draw_line(bag + Vector2(x, 8), bag + Vector2(x, 21), ink, 3)
	if leaving or queued or at_register:
		var face := Vector2(-66, -152)
		draw_circle(face, 26, ink)
		draw_circle(face, 23, Color("#ffda74") if leaving or patience < 8 else paper)
		for x in [-8, 8]: draw_circle(face + Vector2(x, -5), 3, ink)
		if leaving or patience < 18:
			draw_arc(face, 13 if leaving or patience < 8 else 9, 0.2, PI - 0.2, 16, ink, 4, true)
		else:
			for x in [-8, 0, 8]: draw_circle(face + Vector2(x, 8), 2, ink)
