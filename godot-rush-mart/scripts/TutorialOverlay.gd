extends Control

const S := preload("res://scripts/MartStyle.gd")
const CREAM := Color("#fff7df")
const HONEY := Color("#ffbe42")
const COCOA := Color("#593420")
var game: Node
var hud: Control
var skip: Button
var pill: Panel
var speech: Label
var hole := Rect2()
var aim := Vector2.ZERO
var gentle := false
var hand := false
var flash := 0.0
var clock := 0.0
var origin := Vector2.INF
var pointer := -2

func setup(host: Node) -> void:
	game = host
	hud = game.hud
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	z_index = 80
	pill = S.panel(self, Rect2(0, 0, 960, 118))
	pill.add_theme_stylebox_override("panel", S.frame(CREAM, 52, HONEY, COCOA, 6, 6))
	S.icon(pill, game.theme_pack.texture("characters/manager.png"), Rect2(12, -14, 119, 128))
	speech = S.label(pill, "", Rect2(136, 0, 792, 110), 30, COCOA)
	S.inked(speech, 30, COCOA)
	skip = hud.button(self, "Skip Tutorial", Rect2(0, 0, 244, 76), hud.tile, func(): game.tutorial.skip_tutorial(), 26)
	reset()

func reset() -> void:
	pointer = -2
	flash = 0
	hide()

func pulse() -> void:
	flash = 0.42
	game.sfx.cue("hint")

# Pass HUD targets through to Godot's GUI. Own a single world pointer until
# release so a drag, second finger or emulated mouse cannot confirm a step.
func filter_input(event: InputEvent) -> bool:
	if hud.page == 4 or is_instance_valid(hud.sub) or is_instance_valid(hud.dialogue_shade): return false
	if event is InputEventMagnifyGesture or event is InputEventScreenDrag: return true
	if not (event is InputEventMouseButton or event is InputEventScreenTouch): return false
	if event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT: return true
	var pos: Vector2 = event.position
	var id: int = event.index if event is InputEventScreenTouch else -1
	if pointer != -2:
		if pointer == id and not event.pressed:
			pointer = -2
			if not event.canceled and pos.distance_to(origin) <= 16:
				if hud.page == 0: pulse()
				else: game.tap_world(get_viewport().get_canvas_transform().affine_inverse() * pos)
		return true
	if game.data.ftue_step == "serve_drink" and hud.room_sign.get_global_rect().has_point(pos): return false
	if skip.is_visible_in_tree() and skip.get_global_rect().has_point(pos): return false
	if hud.mute.get_global_rect().has_point(pos):
		if hud.page != 0: return false
		if event.pressed: hud.open_page(4)
		return true
	var target: Dictionary = game.tutorial.current_target()
	if not target.world and is_instance_valid(target.node) and target.node.get_global_rect().has_point(pos): return false
	if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION: return true
	if event.pressed:
		pointer = id
		origin = pos
	return true

func bounds(node: CanvasItem, world: bool) -> Rect2:
	if not world: return node.get_global_rect()
	var local: Rect2 = node.get_rect() if node is Sprite2D else Rect2(Vector2.ZERO, node.size)
	return node.get_global_transform_with_canvas() * local

func _process(delta: float) -> void:
	var t: RefCounted = game.tutorial
	var active: bool = t.is_active()
	visible = (active or t.message != "") and (not hud.is_overlay_open() or hud.page == 0 and active)
	if not visible:
		pointer = -2
		return
	if get_index() != hud.get_child_count() - 1: hud.move_child(self, -1)
	clock += delta
	flash = maxf(0, flash - delta)
	var target: Dictionary = t.current_target()
	skip.visible = active
	var wallet: Rect2 = hud.wallet_panel.get_global_rect()
	var gear: Rect2 = hud.mute.get_global_rect()
	skip.position = Vector2((wallet.end.x + gear.position.x - skip.size.x) * 0.5,
		wallet.get_center().y - skip.size.y * 0.5)
	hole = Rect2()
	gentle = target.observe or t.step == "scan_second"
	hand = active and not target.observe and (t.step != "scan_third" or t.ready_time >= 4)
	if is_instance_valid(target.node) and target.node.is_visible_in_tree():
		hole = bounds(target.node, target.world)
		aim = hole.get_center()
		if t.step.begins_with("scan") and t.ready():
			hole = hole.merge(bounds(game.rooms[1].props.checkout, true)).merge(bounds(game.line[0].avatar, true))
		if t.step.begins_with("claim"): aim = hud.quest_badge.get_global_rect().get_center()
		hole = hole.grow(21 + sin(flash * PI / 0.42) * 14).intersection(Rect2(Vector2.ZERO, size).grow(-6))
	pill.visible = target.text != ""
	speech.text = target.text
	var font: Font = speech.label_settings.font
	var width := font.get_string_size(speech.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 31).x
	speech.label_settings.font_size = mini(31, floori(31 * 782 / maxf(1, width)))
	pill.position = Vector2((size.x - pill.size.x) / 2, 310 if hole.get_center().y > size.y * 0.48 else size.y - 553)
	if not active and not hole.has_area(): pill.position.y = 478
	if t.step == "serve_drink": pill.position.y = 295
	var header_bottom: float = hud.mute.get_global_rect().end.y
	if hud.room_sign.visible: header_bottom = hud.room_sign.get_global_rect().end.y
	var dock_top: float = hud.tip.get_parent().get_global_rect().position.y
	pill.position.y = clampf(pill.position.y, header_bottom + 40.0, dock_top - pill.size.y - 24.0)
	queue_redraw()

func _draw() -> void:
	if not hole.has_area() or game.tutorial.step == "serve_drink": return
	if game.tutorial.is_active() and game.tutorial.step != "serve_drink":
		var dim := Color(0.19, 0.09, 0.045, 0.31 if gentle else 0.62)
		draw_rect(Rect2(0, 0, size.x, hole.position.y), dim)
		draw_rect(Rect2(0, hole.end.y, size.x, size.y - hole.end.y), dim)
		draw_rect(Rect2(0, hole.position.y, hole.position.x, hole.size.y), dim)
		draw_rect(Rect2(hole.end.x, hole.position.y, size.x - hole.end.x, hole.size.y), dim)
		for dir in [Vector2.ONE, Vector2(-1, 1), -Vector2.ONE, Vector2(1, -1)]:
			var corner: Vector2 = hole.get_center() + dir * hole.size * 0.5
			var points := PackedVector2Array([corner])
			for i in 13:
				points.append(corner + dir * (Vector2.from_angle(i * PI / 24) - Vector2.ONE) * 34)
			draw_colored_polygon(points, dim)
	draw_style_box(S.flat(Color.TRANSPARENT, 36, HONEY, 10), hole.grow(5))
	draw_style_box(S.flat(Color.TRANSPARENT, 32, CREAM, 5), hole)
	if not hand: return
	# Rounded pointing glove, placed above low targets and below high ones.
	if game.tutorial.step == "open_decor":
		draw_set_transform(Vector2(hole.end.x + 18 + sin(clock * TAU / 0.7) * 12, aim.y), -PI / 2)
		draw_hand()
		return
	var above := aim.y > size.y * 0.53
	var y := hole.position.y - 6 if above else hole.end.y + 6
	draw_set_transform(Vector2(clampf(aim.x, 60, size.x - 60), y + sin(clock * TAU / 0.7) * 12), 0, Vector2(1, -1 if above else 1))
	draw_hand()

func draw_hand() -> void:
	for color in [COCOA, CREAM]:
		var pad := 6 if color == COCOA else 0
		for finger in [Rect2(-10, 0, 20, 69), Rect2(8, 31, 20, 42), Rect2(26, 39, 18, 39), Rect2(-30, 43, 20, 35), Rect2(-18, 53, 62, 43)]:
			draw_style_box(S.flat(color, 11 + pad), finger.grow(pad))
	draw_style_box(S.flat(HONEY, 7, COCOA, 4), Rect2(-18, 87, 62, 21))
