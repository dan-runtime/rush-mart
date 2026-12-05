extends Node2D
## Sample the original door in its oblique wall plane as its leaves retract.
var shell: Texture2D
var opening := 0.0:
	set(value):
		opening = value
		queue_redraw()
var animation: Tween
const ORIGIN := Vector2(71, 609.5)

func pulse() -> void:
	if animation: animation.kill()
	animation = create_tween()
	animation.tween_property(self, "opening", 1.0, 0.22)
	animation.tween_interval(0.85)
	animation.tween_property(self, "opening", 0.0, 0.34)

func wall(x: float, y: float) -> Vector2:
	return ORIGIN + Vector2(x, x * 0.5 + y)

func leaf(left: float, right: float, shift: float) -> void:
	var poly := PackedVector2Array()
	var uv := PackedVector2Array()
	for p in [Vector2(left, 34), Vector2(right, 34), Vector2(right, 212), Vector2(left, 212)]:
		poly.append(wall(p.x, p.y) - position)
		uv.append(wall(p.x - shift, p.y) / shell.get_size())
	draw_polygon(poly, PackedColorArray([Color.WHITE]), uv, shell)

func _draw() -> void:
	if shell == null: return
	var slide := 86.0 * opening
	leaf(10, 112 - slide, -slide)
	leaf(112 + slide, 214, slide)
