extends Node2D
## The ground shares the kit's projection and origin. In front, the cutaway
## sits in a larger continuous floor. Behind it, softer tiles suggest the block.
const PALETTES := [
	["#8f8089", "#a49698", "#796c7a", "#b5a096", "#63576b"],
	["#ba8b72", "#cc9b7e", "#a97b69", "#d4aa88", "#9d7065"],
	["#e9af90", "#f4d2ae", "#d99d82", "#ffe3bf", "#c38a79"],
	["#bc845f", "#d19b73", "#aa7459", "#d7a47b", "#966652"],
	["#9b9198", "#b1a4a6", "#8a828e", "#bfb0ab", "#817583"]
]
var skin := 1

static func tile(u: float, v: float) -> Vector2:
	return Vector2(540 + u - v, 452 + (u + v) * 0.5)

func set_skin(index: int) -> void:
	skin = index
	queue_redraw()

func _draw() -> void:
	var palette: Array = PALETTES[skin]
	draw_rect(Rect2(-5000, -5000, 10000, 10000), Color(palette[2]))
	var wood := skin in [1, 3]
	var du := 120 if wood else 48
	var dv := 30 if wood else 48
	var rng := RandomNumberGenerator.new()
	rng.seed = 247
	for j in range(floori(-830.0 / dv), ceili(1160.0 / dv)):
		var v := j * dv
		var start := 0 if not wood or j % 2 == 0 else 60
		for i in range(floori(-830.0 / du), ceili(1160.0 / du)):
			var u := i * du + start
			if u >= 0 and u + du <= 480 and v >= 0 and v + dv <= 480:
				continue
			var points := PackedVector2Array([tile(u, v), tile(u + du, v), tile(u + du, v + dv), tile(u, v + dv)])
			var tone := Color(palette[1 if (i + j) % 2 == 0 else 0])
			if skin == 0 and v >= 451 and v < 700:
				tone = Color("#675e73").lightened(rng.randf_range(0, 0.075))
			else:
				tone = tone.lerp(Color(palette[rng.randi_range(1, 3)]), rng.randf_range(0.08, 0.42))
			draw_colored_polygon(points, tone)
			draw_polyline(PackedVector2Array([points[1], points[0], points[3]]), Color(palette[4]), 1.1, true)
			var x := u + rng.randf_range(6, du - 14)
			var y := v + rng.randf_range(5, dv - 6)
			draw_line(tile(x, y), tile(x + (16 if wood else 6), y), tone.darkened(0.13), 1, true)
			if skin == 0 and j == 11 and i % 2 == 0:
				draw_line(tile(u + 5, v + 12), tile(u + 29, v + 12), Color("#bca089"), 2, true)
	# Warm light pools, drawn behind the transparent room shell and its edges.
	for light in [tile(75, 460), tile(435, 300), tile(220, 60), tile(-95, 165), tile(435, 565)]:
		for ring in range(22, 0, -1):
			var radius := ring * 9.0
			draw_set_transform(light, 0.0, Vector2(1, 0.52))
			draw_circle(Vector2.ZERO, radius, Color(1.0, 0.71, 0.44, 0.013 if skin != 0 else 0.019))
	draw_set_transform(Vector2.ZERO)
