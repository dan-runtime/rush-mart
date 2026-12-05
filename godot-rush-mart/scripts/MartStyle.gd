extends RefCounted

const MINT := Color("#00E5A3")
const GOLD := Color("#FFB800")
const CORAL := Color("#FF4D6D")
const INK := Color("#171625")
const PAPER := Color("#fff2df")
const MUTED := Color("#bdb5ce")
const GLASS := Color("#282437f5")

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
