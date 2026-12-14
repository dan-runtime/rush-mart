extends RefCounted
## Rush Mart design kit.
## Flat boxes for in-world tags, plus the sculpted materials the HUD is built from:
## oak frames, recessed troughs, glossy enamel cushions, outlined game type and
## small vector painters for hand-drawn charms.

const MINT := Color("#00E5A3")
const GOLD := Color("#FFB800")
const CORAL := Color("#FF4D6D")
const INK := Color("#171625")
const PAPER := Color("#fff2df")
const MUTED := Color("#bdb5ce")
const GLASS := Color("#282437f5")

static var fonts := {}

## Several StyleBoxes drawn as one, each with its own inset. This is what gives
## panels and buttons a rim, a lip and a gloss instead of one flat fill.
class Layered extends StyleBox:
	var layers: Array[StyleBox] = []
	var insets: Array[Rect2] = []
	var spans: Array[float] = []

	## Insets are left, top, right, bottom. A span above zero limits the layer to
	## that fraction of the full height, measured from the top (used for gloss).
	func add(layer: StyleBox, left := 0.0, top := 0.0, right := 0.0, bottom := 0.0, span := 0.0) -> Layered:
		layers.append(layer)
		insets.append(Rect2(left, top, right, bottom))
		spans.append(span)
		return self

	func pad(horizontal: float, vertical: float) -> Layered:
		content_margin_left = horizontal
		content_margin_right = horizontal
		content_margin_top = vertical
		content_margin_bottom = vertical
		return self

	func _draw(to_canvas_item: RID, rect: Rect2) -> void:
		for i in layers.size():
			var inset := insets[i]
			var area := Rect2(rect.position + inset.position, rect.size - inset.position - inset.size)
			if spans[i] > 0.0: area.size.y = minf(area.size.y, rect.size.y * spans[i])
			if area.size.x >= 2.0 and area.size.y >= 2.0: layers[i].draw(to_canvas_item, area)

static func box(fill: Color, radius := 24, border := Color("#494157")) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(radius)
	s.set_border_width_all(2)
	s.border_color = border
	s.content_margin_left = 15
	s.content_margin_right = 15
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s

static func place(parent: Node, c: Control, rect: Rect2) -> void:
	parent.add_child(c)
	c.position = rect.position
	c.size = rect.size

static func panel(parent: Node, rect: Rect2, fill := GLASS, radius := 24) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", box(fill, radius))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(parent, p, rect)
	return p

static func label(parent: Node, caption: String, rect: Rect2, font := 28, tint := PAPER) -> Label:
	var l := Label.new()
	l.text = caption
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", tint)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(parent, l, rect)
	return l

static func button(parent: Node, caption: String, rect: Rect2, fill: Color, action: Callable, font := 28) -> Button:
	var b := Button.new()
	b.text = caption
	b.add_theme_font_size_override("font_size", font)
	var fg := INK if fill.get_luminance() > 0.38 else PAPER
	for state in ["normal", "hover", "pressed", "disabled"]:
		var bg := fill
		if state == "hover": bg = fill.lightened(0.08)
		if state in ["pressed", "disabled"]: bg = fill.darkened(0.18)
		b.add_theme_stylebox_override(state, box(bg, 21, bg.lightened(0.12)))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, fg)
	b.add_theme_color_override("font_disabled_color", MUTED)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if action.is_valid(): b.pressed.connect(action)
	place(parent, b, rect)
	return b

static func icon(parent: Node, tex: Texture2D, rect: Rect2) -> TextureRect:
	var i := TextureRect.new()
	i.texture = tex
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(parent, i, rect)
	return i

# --- Type -------------------------------------------------------------------

## The engine's bundled font with synthetic weight. No system font is involved,
## so desktop, Android and iPhone Safari (WebGL) all draw the same glyph shapes.
static func font(weight := 0.6) -> FontVariation:
	var key := roundi(weight * 100.0)
	if not fonts.has(key):
		var face := FontVariation.new()
		face.base_font = ThemeDB.fallback_font
		face.variation_embolden = weight
		face.spacing_glyph = 1 if weight >= 0.5 else 0
		fonts[key] = face
	return fonts[key]

## Chunky outlined game lettering: bold face, thick outline and a soft drop shadow.
static func outlined(l: Label, size: int, fill: Color, outline: Color, thickness := 8, weight := 0.75, shadow := 0.34) -> LabelSettings:
	var type := LabelSettings.new()
	type.font = font(weight)
	type.font_size = size
	type.font_color = fill
	type.outline_size = thickness
	type.outline_color = outline
	if shadow > 0.0:
		type.shadow_color = Color(outline, shadow)
		type.shadow_size = thickness
		type.shadow_offset = Vector2(0, maxf(2.0, size * 0.09))
	l.label_settings = type
	return type

## Bold ink lettering for paper surfaces, where an outline would look muddy.
static func inked(l: Label, size: int, fill: Color, weight := 0.6) -> LabelSettings:
	var type := LabelSettings.new()
	type.font = font(weight)
	type.font_size = size
	type.font_color = fill
	l.label_settings = type
	return type

# --- Materials --------------------------------------------------------------

static func flat(fill: Color, radius: float, border := Color.TRANSPARENT, width := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(maxi(0, roundi(radius)))
	s.corner_detail = 10
	if width > 0:
		s.set_border_width_all(width)
		s.border_color = border
	return s

static func gloss_band(alpha: float, radius: float) -> StyleBoxFlat:
	var sheen := flat(Color(1, 1, 1, alpha), radius)
	var soft := maxi(2, roundi(radius * 0.45))
	sheen.corner_radius_bottom_left = soft
	sheen.corner_radius_bottom_right = soft
	return sheen

## Bevelled frame around a raised face: dark outline, rim with a highlight sliver
## on top and a darker lip below, a thin inner bevel line, then the face.
static func frame(face: Color, radius: float, rim: Color, outline: Color, rim_width := 9.0, lip := 7.0, shadow := 0.24) -> Layered:
	var out := Layered.new()
	var line := 3.0
	var base := flat(outline, radius)
	if shadow > 0.0:
		base.shadow_color = Color(outline, shadow)
		base.shadow_size = 12
		base.shadow_offset = Vector2(0, 7)
	out.add(base)
	out.add(flat(rim.darkened(0.26), radius - line), line, line, line, line)
	out.add(flat(rim.lightened(0.34), radius - line), line, line, line, line + lip)
	out.add(flat(rim, radius - line), line, line + 3.0, line, line + lip)
	var inset := line + rim_width
	out.add(flat(rim.darkened(0.30), radius - inset + 2.0), inset - 2.0, inset - 2.0, inset - 2.0, inset - 2.0 + lip)
	out.add(flat(face, radius - inset), inset, inset, inset, inset + lip)
	return out.pad(inset + 6.0, inset + 2.0)

## Same rim as frame(), but the face sits below it with a shadow under the top edge.
static func trough(face: Color, radius: float, rim: Color, outline: Color, rim_width := 6.0, lip := 5.0, shadow := 0.24) -> Layered:
	var out := Layered.new()
	var line := 3.0
	var base := flat(outline, radius)
	if shadow > 0.0:
		base.shadow_color = Color(outline, shadow)
		base.shadow_size = 10
		base.shadow_offset = Vector2(0, 6)
	out.add(base)
	out.add(flat(rim.darkened(0.26), radius - line), line, line, line, line)
	out.add(flat(rim.lightened(0.34), radius - line), line, line, line, line + lip)
	out.add(flat(rim, radius - line), line, line + 3.0, line, line + lip)
	var inset := line + rim_width
	out.add(flat(outline.darkened(0.25), radius - inset + 2.0), inset - 2.0, inset - 2.0, inset - 2.0, inset - 2.0 + lip)
	var well := flat(face, radius - inset)
	well.border_color = face.darkened(0.42)
	well.border_width_top = 9
	well.border_blend = true
	out.add(well, inset, inset, inset, inset + lip)
	# A faint light line along the bottom of the well sells the recess.
	var floor_light := flat(Color.TRANSPARENT, radius - inset)
	floor_light.border_color = Color(1, 1, 1, 0.13)
	floor_light.border_width_bottom = 3
	out.add(floor_light, inset, inset, inset, inset + lip)
	return out.pad(inset + 8.0, inset)

## Glossy enamel pillow: thin outline, darker lip below, gloss band on top.
## press moves the face down onto its lip, the way a real key travels.
static func cushion(fill: Color, radius: float, outline: Color, lip := 6.0, gloss := 0.40, press := 0.0, shadow := 0.20) -> Layered:
	var out := Layered.new()
	var line := 3.0
	var base := flat(outline, radius)
	if shadow > 0.0:
		base.shadow_color = Color(outline, shadow)
		base.shadow_size = 6
		base.shadow_offset = Vector2(0, 4.0 - press * 0.5)
	out.add(base, 0.0, press, 0.0, 0.0)
	out.add(flat(fill.darkened(0.20), radius - line), line, line + press, line, line)
	var rest := lip - press
	out.add(flat(fill, radius - line), line, line + press, line, line + rest)
	if gloss > 0.0:
		out.add(gloss_band(gloss, radius - line - 4.0), line + 5.0, line + 4.0 + press, line + 5.0, 0.0, 0.48)
	out.content_margin_left = 14
	out.content_margin_right = 14
	out.content_margin_top = 4 + press
	out.content_margin_bottom = 4 + rest
	return out

# --- Vector painters --------------------------------------------------------

static func disc(ci: CanvasItem, at: Vector2, radius: float, fill: Color) -> void:
	ci.draw_circle(at, radius, fill, true, -1.0, true)

static func ring(ci: CanvasItem, at: Vector2, radius: float, tint: Color, width: float, from := 0.0, to := TAU) -> void:
	ci.draw_arc(at, radius, from, to, maxi(12, roundi(absf(to - from) * radius * 0.45)), tint, width, true)

## Filled polygon with an anti-aliased outline that also hides the jagged fill edge.
static func shape(ci: CanvasItem, points: PackedVector2Array, fill: Color, outline := Color.TRANSPARENT, width := 3.0) -> void:
	if points.size() < 3: return
	ci.draw_colored_polygon(points, fill)
	# A translucent fill has no edge to tidy: a second pass would only double its alpha.
	if outline.a <= 0.0 and fill.a < 0.99: return
	var edge := outline if outline.a > 0.0 else fill
	var loop := points.duplicate()
	loop.append(points[0])
	loop.append(points[1])
	ci.draw_polyline(loop, edge, width if outline.a > 0.0 else 1.2, true)

static func star_points(at: Vector2, outer: float, inner_ratio := 0.48, tips := 5, turn := -PI * 0.5) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in tips * 2:
		var reach := outer if i % 2 == 0 else outer * inner_ratio
		var angle := turn + PI * float(i) / float(tips)
		pts.append(at + Vector2(cos(angle), sin(angle)) * reach)
	return pts

static func star(ci: CanvasItem, at: Vector2, outer: float, fill: Color, outline := Color.TRANSPARENT, width := 3.0) -> void:
	shape(ci, star_points(at, outer), fill, outline, width)

## Four-point twinkle.
static func sparkle(ci: CanvasItem, at: Vector2, reach: float, fill: Color, outline := Color.TRANSPARENT, width := 2.5) -> void:
	shape(ci, star_points(at, reach, 0.30, 4), fill, outline, width)

static func ellipse_points(at: Vector2, rx: float, ry: float, steps := 24) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in steps:
		var angle := TAU * float(i) / float(steps)
		pts.append(at + Vector2(cos(angle) * rx, sin(angle) * ry))
	return pts

## Curved white highlight across the top of a round shape.
static func crescent(ci: CanvasItem, at: Vector2, radius: float, alpha := 0.5, from := -PI * 0.92, to := -PI * 0.08) -> void:
	var pts := PackedVector2Array()
	var steps := 14
	for i in steps + 1:
		var angle := lerpf(from, to, float(i) / float(steps))
		pts.append(at + Vector2(cos(angle), sin(angle)) * radius)
	for i in steps + 1:
		var angle := lerpf(to, from, float(i) / float(steps))
		pts.append(at + Vector2(cos(angle) * radius, sin(angle) * radius * 0.52))
	shape(ci, pts, Color(1, 1, 1, alpha))

## Row of awning scallops hanging from y, alternating two colours.
static func scallops(ci: CanvasItem, from_x: float, to_x: float, y: float, radius: float, first: Color, second: Color, outline := Color.TRANSPARENT) -> void:
	var count := maxi(1, roundi((to_x - from_x) / (radius * 2.0)))
	var step := (to_x - from_x) / float(count)
	if outline.a > 0.0:
		for i in count:
			disc(ci, Vector2(from_x + step * (float(i) + 0.5), y), step * 0.5 + 2.5, outline)
	for i in count:
		disc(ci, Vector2(from_x + step * (float(i) + 0.5), y), step * 0.5, first if i % 2 == 0 else second)

## Thick rounded stroke through points, with round caps.
static func stroke(ci: CanvasItem, points: PackedVector2Array, tint: Color, width: float) -> void:
	ci.draw_polyline(points, tint, width, true)
	for p in points: disc(ci, p, width * 0.5, tint)
