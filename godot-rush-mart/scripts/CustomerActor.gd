extends Node2D

const Style := preload("res://scripts/MartStyle.gd")
const Art := preload("res://scripts/MartArt.gd")
var avatar := Sprite2D.new()
var bubble: Panel
var picture: TextureRect
var motion: Tween
var steps: Tween
var speed := 108.0
var vip := false
var station := 0
var at_register := false
var order: Texture2D

func setup(texture: Texture2D, food: Texture2D, premium := false, flipped := false) -> void:
	vip = premium
	order = food
	add_child(avatar)
	avatar.texture = texture
	avatar.centered = false
	avatar.offset = -Vector2(194, 406)
	avatar.scale = Vector2(-0.44 if flipped else 0.44, 0.44)
	bubble = Style.panel(self, Rect2(-25, -200, 50, 42), Color("#fff2da"), 14)
	bubble.z_index = 1
	var tail := Polygon2D.new()
	tail.polygon = PackedVector2Array([Vector2(17, 38), Vector2(32, 38), Vector2(23, 49)])
	tail.color = Color("#fff2da")
	bubble.add_child(tail)
	picture = Style.icon(bubble, order, Rect2(7, 2, 36, 36))
	bubble.hide()

func show_checkout(first: bool) -> void:
	picture.texture = Art.texture("res://assets/ui/coin_icon.png") if first else order
	bubble.modulate = Color.WHITE if first else Color("#e5dad4")
	bubble.show()

func walk(points: Array, done: Callable) -> void:
	if motion: motion.kill()
	if steps: steps.kill()
	steps = create_tween().set_loops()
	steps.tween_property(avatar, "position:y", -4.0, 0.15).set_trans(Tween.TRANS_SINE)
	steps.tween_property(avatar, "position:y", 0.0, 0.15).set_trans(Tween.TRANS_SINE)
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
