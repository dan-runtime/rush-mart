extends Node2D
const Style := preload("res://scripts/MartStyle.gd")

var avatar := Sprite2D.new()
var bubble: Panel
var motion: Tween
var steps: Tween
var speed := 205.0
var vip := false
var item := 0
var at_register := false

func setup(texture: Texture2D, order: Texture2D, premium: bool) -> void:
	vip = premium
	add_child(avatar)
	avatar.texture = texture
	avatar.centered = false
	avatar.offset = -Vector2(194, 406)
	avatar.scale = Vector2.ONE * 0.44
	bubble = Style.panel(self, Rect2(4, -229, 78, 65), Color("#fff1da"), 20)
	var tail := Polygon2D.new()
	tail.polygon = PackedVector2Array([Vector2(18, 60), Vector2(38, 60), Vector2(23, 77)])
	tail.color = Color("#fff1da")
	bubble.add_child(tail)
	Style.icon(bubble, order, Rect2(12, 6, 54, 50))

func walk(points: Array, done: Callable) -> void:
	if motion: motion.kill()
	if steps: steps.kill()
	at_register = false
	steps = create_tween().set_loops()
	steps.tween_property(avatar, "position:y", -5.0, 0.13).set_trans(Tween.TRANS_SINE)
	steps.parallel().tween_property(avatar, "scale", Vector2(0.43, 0.45), 0.13)
	steps.tween_property(avatar, "position:y", 0.0, 0.13).set_trans(Tween.TRANS_SINE)
	steps.parallel().tween_property(avatar, "scale", Vector2.ONE * 0.44, 0.13)
	motion = create_tween()
	var origin := position
	for target: Vector2 in points:
		motion.tween_property(self, "position", target, maxf(0.01, origin.distance_to(target) / speed))
		origin = target
	motion.tween_callback(func():
		steps.kill()
		avatar.position = Vector2.ZERO
		avatar.scale = Vector2.ONE * 0.44
		if done.is_valid(): done.call()
	)
