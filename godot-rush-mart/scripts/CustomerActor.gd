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
var vip := false
var station := 0
var at_register := false
var order: Texture2D
var key: String
var order_key: String

func setup(pack: Themes, sprite_key: String, food_key: String, premium: bool, flipped: bool) -> void:
	key = sprite_key
	order_key = food_key
	vip = premium
	add_child(avatar)
	avatar.centered = false
	avatar.flip_h = flipped
	bubble = Style.panel(self, Rect2(-50, -248, 100, 86), pack.color("surface"), 32)
	bubble.z_index = 2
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
		motion.tween_property(self, "position", target, maxf(0.025, origin.distance_to(target) / speed))
		origin = target
	motion.tween_callback(func():
		steps.kill()
		avatar.position = Vector2.ZERO
		if done.is_valid(): done.call()
	)
