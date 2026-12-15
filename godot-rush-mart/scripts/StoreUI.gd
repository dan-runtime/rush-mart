extends Control

const S := preload("res://scripts/MartStyle.gd")
const Art := preload("res://scripts/MartArt.gd")
const V2 := "res://assets_v2/"
const HEADERS := ["Decor & facilities", "The shift crew", "Product R&D", "Manager’s Clipboard", "Settings & Themes", "Store Collection Book", "In-Store Gachapon"]
const KICKERS := ["01   /   MAKE ROOM TO GROW", "02   /   THE PEOPLE ON SHIFT", "03   /   TEST KITCHEN", "04   /   PRIVATE STORE TABS", "PREFERENCES   /   LOOK & SOUND", "05   /   CODEX · MENU · CHARMS", "06   /   ZERO-AD CAPSULE MACHINE"]
## Frame timber per theme. Every other HUD material is derived from the theme palette.
const TIMBER := {"cozy_mart_topdown": "#C98E5E", "sunset_neighborhood": "#D4794B", "cyberpunk_night_shift": "#6F60CC"}
const CHARM_SIZE := Vector2(116, 122)
# Includes the 8px badge overhang and up to 10px of opposing bob motion.
const CHARM_STEP := 168.0
const HUD_WIDTH := 1040.0
const TAB_WIDTH := 180.0
const TAB_GAP := 16.0
const TAB_LIFT := 9.0
const TAB_SCALE := 1.08
const TAB_STEP := TAB_WIDTH + TAB_GAP
const TRAY_PADDING := 26.0

var game: Node
const Overlay := preload("res://scripts/TutorialOverlay.gd")
const DOCK_FEATURES := ["decor", "staff", "book", "research", "tabs"]
const PAGE_FEATURES := ["decor", "staff", "research", "tabs", "settings", "book", "gacha"]
var tutorial_overlay: Overlay
var dock_buttons: Array[Button] = []
var room_sign: Control
var right_rail: Control
var tray: Panel
var chiller_buy: Button
var top: Control
var dock: Control
var rail: Control
var left_rail: Control
var room_buttons: Array[Button] = []
var lock_icons: Array[Control] = []
var room_pill_label: Label
var sign_crest: Control
var sign_time := "Day"
var income_rate_label: Label
var rate_tag: Control
var rate_night := false
var star_ribbon_label: Label
var portrait_ring: Control
var rank: Label
var story_button: Button
var wallet_panel: Panel
var coin_icon: TextureRect
var coin_burst: Control
var coin_fx: Tween
var burst := 1.0
var display_coins := -1.0
var ticket_panel: Button
var rush_rail_btn: Button
var rush_rail_ring: Control
var rush_rail_lbl: Label
var rush_rail_dot: Panel
var promo_rest_y := CHARM_STEP
var promo_rail_btn: Button
var promo_rail_lbl: Label
var quest_check_badge: Control
var quest_skin: Control
var quest_stamp: Control
var stamp_pulse: Tween
var gacha_rail_btn: Button
var gacha_rail_dot: Panel
var gacha_rail_dot_lbl: Label
var daily_rail_btn: Button
var event_rail_btn: Button
var event_rail_lbl: Label
var event_rail_skin: Control
var dock_dots: Array[Panel] = []
var last_coins := -1
var last_tickets := -1
var bob_time := 0.0
var quest: Button
var quest_meta: Label
var quest_text: Label
var quest_badge: Label
var quest_ready := false
var dialogue_shade: ColorRect
var dialogue_card: Panel
var dialogue_index := 0
var dialogue_lines: Array = []
var dialogue_done: Callable
var dialogue_speaker: Label
var dialogue_body: Label
var dialogue_portrait: TextureRect
var dialogue_next: Button
var resume_modal := false
var reset_confirm_cancel := Callable()
var editing_tab := false
var keyboard_height := 0
var surface: Color
var ink: Color
var edge: Color
var mint: Color
var gold: Color
var coral: Color
var tile: Color
var deep: Color
var muted: Color
# Sculpted HUD materials.
var wood: Color
var wood_hi: Color
var wood_lo: Color
var bark: Color
var cocoa: Color
var cream: Color
var brass: Color
var coin_ink: Color
var a_mint: Color
var a_gold: Color
var a_coral: Color
var page_tints: Array[Color] = []
var interactions: Array[Button] = []
## HUD surfaces that are not buttons but still sit between a finger and the store.
var shields: Array[Control] = []
var money: Label
var ticket_label: Label
var event_pill: Button
var mute: Button
var fever: Label
var book_tab := 0
var delivery_modal_open := false
var delivery_timer_label: Label
var toast_priority_active := false
var last_gacha_results: Array[Dictionary] = []
var tip: Label
var tip_tween: Tween
var curtain: ColorRect
var pane: Panel
var sub: ColorRect
var sub_card: Panel
var list: VBoxContainer
var scroll: ScrollContainer
var toast_card: Panel
var toast_anim: Tween
var toast_header: Label
var toast_body: Label
var page := -1
var refresh_pending := false
var checks: Array[Dictionary] = []

func box(fill: Color, radius := 24, border := Color.TRANSPARENT) -> StyleBoxFlat:
	return S.box(fill, radius, edge if border.a == 0 else border)

## Inner card: soft timber edge with a small lip so it sits on the parchment.
func panel(parent: Node, rect: Rect2, fill: Color, radius := 24) -> Panel:
	var card := S.panel(parent, rect, fill, radius)
	var tall := rect.size.y >= 64.0
	var style := S.flat(fill, radius, fill.lerp(wood_lo, 0.42), 3 if tall else 2)
	if tall:
		style.border_width_bottom = 6
		style.shadow_color = Color(bark, 0.13)
		style.shadow_size = 6
		style.shadow_offset = Vector2(0, 4)
	card.add_theme_stylebox_override("panel", style)
	return card

## Enamel cushion button: gloss on top, a lip below, and it travels down when pressed.
func button(parent: Node, text: String, rect: Rect2, fill: Color, action: Callable, font := 28) -> Button:
	var result := S.button(parent, text, rect, fill, action, font)
	var radius := minf(26.0, rect.size.y * 0.42)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var shade := fill
		var press := 0.0
		var gloss := 0.36
		var shadow := 0.16
		if state == "hover": shade = fill.lightened(0.10)
		if state == "pressed":
			shade = fill.darkened(0.06)
			press = 4.0
		if state == "disabled":
			shade = surface.lerp(edge, 0.30)
			gloss = 0.0
			shadow = 0.0
		result.add_theme_stylebox_override(state, S.cushion(shade, radius, shade.lerp(bark, 0.55), 6.0, gloss, press, shadow))
	result.add_theme_font_override("font", S.font(0.6))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		result.add_theme_color_override(state, ink)
	result.add_theme_color_override("font_disabled_color", muted)
	result.add_theme_stylebox_override("focus", S.flat(Color.TRANSPARENT, radius, ink, 4))
	return result

func setup(host: Node) -> void:
	game = host
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_viewport().size_changed.connect(layout)
	apply_theme()

# --- Materials bound to the active theme -----------------------------------

func oak_frame(face: Color, radius: float, rim_width := 9.0, lip := 7.0) -> StyleBox:
	return S.frame(face, radius, wood, bark, rim_width, lip)

func cocoa_trough(radius: float, tone := 0.0) -> StyleBox:
	return S.trough(cocoa.lightened(tone) if tone > 0.0 else cocoa.darkened(-tone), radius, wood, bark)

func pillow(fill: Color, radius: float, press := 0.0, lip := 6.0) -> StyleBox:
	return S.cushion(fill, radius, fill.lerp(bark, 0.62), lip, 0.40, press)

## Oak double-bevel card shared by every popup.
func frame_card(parent: Node, rect: Rect2, radius := 42) -> Panel:
	var card := S.panel(parent, rect, surface, radius)
	card.add_theme_stylebox_override("panel", oak_frame(surface, radius, 10.0, 8.0))
	return card

## Tinted title header with a scalloped awning hem. It is a plain Control on
## purpose: popups are inspected by their Panel and Button children.
func header_band(card: Control, height: float, tint: Color, radius := 29.0, scallop := 13.0) -> Control:
	var band := Control.new()
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(card, band, Rect2(13, 13, card.size.x - 26, height))
	band.draw.connect(func() -> void:
		var width := band.size.x
		S.scallops(band, 0.0, width, height - 2.0, scallop, tint.darkened(0.08), tint.lightened(0.16))
		var cap := S.flat(tint, radius)
		cap.corner_radius_bottom_left = 0
		cap.corner_radius_bottom_right = 0
		band.draw_style_box(cap, Rect2(0, 0, width, height))
		band.draw_style_box(S.gloss_band(0.30, radius - 5.0), Rect2(9, 7, width - 18, height * 0.40))
		band.draw_line(Vector2(0, height - 1.5), Vector2(width, height - 1.5), tint.darkened(0.20), 3.0)
	)
	return band

## Recessed light well, used behind portraits.
func well(parent: Node, rect: Rect2, radius := 28) -> Panel:
	var hollow := S.panel(parent, rect, tile, radius)
	hollow.add_theme_stylebox_override("panel", S.trough(surface.lerp(edge, 0.55), radius, wood, bark, 5.0, 4.0, 0.14))
	return hollow

## Click-through canvas the size of its host, painted before the host's later children.
func skin_of(host: Control, painter: Callable) -> Control:
	var canvas := Control.new()
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(host, canvas, Rect2(Vector2.ZERO, host.size))
	canvas.draw.connect(painter.bind(canvas))
	return canvas

## Invisible hit area. Its look comes from a skin child, so the whole charm
## squashes as one piece when pressed.
func bare_button(parent: Node, rect: Rect2, action: Callable, hint := "") -> Button:
	var b := Button.new()
	for state in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.add_theme_stylebox_override("focus", S.flat(Color.TRANSPARENT, 34.0, ink, 4))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = hint
	if action.is_valid(): b.pressed.connect(action)
	S.place(parent, b, rect)
	attach_squash(b)
	return b

func attach_squash(btn: Button) -> void:
	btn.pivot_offset = btn.size * 0.5
	btn.button_down.connect(func():
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween()
		tw.tween_property(btn, "scale", Vector2(0.93, 0.93), 0.06)
	)
	var release := func():
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	btn.button_up.connect(release)
	btn.mouse_exited.connect(release)

## Dock sprites hop above the tray rim while their tab is held.
func attach_lift(btn: Button, sprite: Control) -> void:
	var rest := sprite.position.y
	sprite.pivot_offset = Vector2(sprite.size.x * 0.5, sprite.size.y)
	btn.button_down.connect(func():
		var tw := sprite.create_tween().set_parallel(true)
		tw.tween_property(sprite, "position:y", rest - TAB_LIFT, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(sprite, "scale", Vector2.ONE * TAB_SCALE, 0.10)
	)
	var settle := func():
		var tw := sprite.create_tween().set_parallel(true)
		tw.tween_property(sprite, "position:y", rest, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(sprite, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	btn.button_up.connect(settle)
	btn.mouse_exited.connect(settle)

## Glossy notification pip with a white rim.
func make_dot(parent: Node, pos: Vector2, text := "", fill := Color.TRANSPARENT) -> Panel:
	var tone := a_coral if fill.a == 0.0 else fill
	var dot := Panel.new()
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.position = pos
	var w := 44.0 if text != "" else 32.0
	dot.size = Vector2(w, w)
	var rim := S.flat(Color.WHITE, w)
	rim.shadow_color = Color(bark, 0.30)
	rim.shadow_size = 4
	rim.shadow_offset = Vector2(0, 3)
	var look := S.Layered.new()
	look.add(rim).add(S.flat(tone, w), 3.5, 3.5, 3.5, 3.5).add(S.gloss_band(0.40, w), 8.0, 6.0, 8.0, 0.0, 0.5)
	dot.add_theme_stylebox_override("panel", look)
	parent.add_child(dot)
	if text != "":
		var l := S.label(dot, text, Rect2(0, -1, w, w), 23, Color.WHITE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		S.outlined(l, 23, Color.WHITE, tone.darkened(0.42), 4, 0.7, 0.0)
	return dot

func apply_theme() -> void:
	var was_theme_picker := page == 4
	close_page()
	for layer in [top, rail, left_rail, dock, toast_card]:
		if is_instance_valid(layer):
			remove_child(layer)
			layer.queue_free()
	toast_card = null
	room_buttons.clear()
	lock_icons.clear()
	dock_dots.clear()
	dock_buttons.clear()
	if is_instance_valid(tutorial_overlay):
		remove_child(tutorial_overlay)
		tutorial_overlay.queue_free()
	interactions.clear()
	shields.clear()
	if stamp_pulse: stamp_pulse.kill()
	if coin_fx: coin_fx.kill()
	last_coins = -1
	last_tickets = -1
	display_coins = -1.0
	surface = game.theme_pack.color("surface")
	ink = game.theme_pack.color("ink")
	edge = game.theme_pack.color("border")
	a_mint = game.theme_pack.color("accent_mint")
	a_gold = game.theme_pack.color("accent_gold")
	a_coral = game.theme_pack.color("accent_coral")
	mint = surface.lerp(a_mint, 0.30)
	gold = surface.lerp(a_gold, 0.42)
	coral = surface.lerp(a_coral, 0.30)
	tile = surface.lerp(edge, 0.25)
	deep = surface.lerp(edge, 0.44)
	muted = ink.lerp(edge, 0.23)
	var timber: String = TIMBER.get(game.theme_pack.active_id, "")
	wood = Color(timber) if timber != "" else ink.lerp(a_gold, 0.42)
	wood_hi = wood.lightened(0.34)
	wood_lo = wood.darkened(0.26)
	bark = ink
	cocoa = ink.darkened(0.22)
	cream = surface.lerp(Color.WHITE, 0.55)
	brass = a_gold.lerp(surface, 0.22)
	coin_ink = a_gold.lerp(Color("#FFF6CC"), 0.72)
	page_tints = [
		a_coral.lerp(a_gold, 0.60).lerp(surface, 0.36),
		a_mint.lerp(Color("#A9C79B"), 0.45).lerp(surface, 0.36),
		Color("#6FBDF0").lerp(surface, 0.36),
		wood.lerp(surface, 0.42),
		Color("#A996F0").lerp(surface, 0.42),
		a_gold.lerp(surface, 0.30),
		a_coral.lerp(surface, 0.40)
	]
	var skin := Theme.new()
	skin.default_font = S.font(0.35)
	skin.set_color("font_color", "LineEdit", ink)
	skin.set_color("font_placeholder_color", "LineEdit", muted)
	skin.set_color("caret_color", "LineEdit", ink)
	theme = skin

	build_header()
	build_left_rail()
	build_right_rail()
	build_dock()
	tutorial_overlay = Overlay.new()
	add_child(tutorial_overlay)
	tutorial_overlay.setup(game)
	layout()
	update_live()
	if was_theme_picker: open_page(4)

# --- Top perimeter: sculpted storefront header, no wall bar -----------------

func build_header() -> void:
	top = Control.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)

	# 1. Mina portrait medallion -> Story Journal & Rank.
	story_button = bare_button(top, Rect2(0, -4, 156, 164), story_journal, "Story Journal & Store Rank")
	portrait_ring = skin_of(story_button, paint_portrait)
	star_ribbon_label = S.label(story_button, "1.0", Rect2(62, 117, 72, 40), 27, cream)
	S.outlined(star_ribbon_label, 27, cream, bark, 7)
	rank = star_ribbon_label

	# 2. Coins: brass rate tag hanging under a recessed cocoa trough.
	rate_tag = Control.new()
	rate_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(top, rate_tag, Rect2(288, 78, 216, 50))
	rate_tag.draw.connect(paint_rate_tag)
	income_rate_label = S.label(rate_tag, "+2 C/min", Rect2(22, 9, 172, 36), 24, bark)
	income_rate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rate_night = false
	style_rate_tag()

	wallet_panel = Panel.new()
	wallet_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wallet_panel.add_theme_stylebox_override("panel", cocoa_trough(41.0))
	S.place(top, wallet_panel, Rect2(246, 8, 300, 82))
	skin_of(wallet_panel, func(c: Control) -> void:
		S.disc(c, Vector2(22, 48), 50.0, Color(bark, 0.28))
	)
	coin_icon = S.icon(wallet_panel, game.theme_pack.texture("ui/coin_icon.png"), Rect2(-36, -16, 114, 114))
	coin_icon.pivot_offset = coin_icon.size * 0.5
	money = S.label(wallet_panel, "", Rect2(78, 2, 200, 74), 44, coin_ink)
	money.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	S.outlined(money, 44, coin_ink, cocoa.darkened(0.45), 8, 0.8)
	coin_burst = Control.new()
	coin_burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(wallet_panel, coin_burst, Rect2(-58, -38, 158, 158))
	coin_burst.draw.connect(paint_coin_burst)
	burst = 1.0

	# 3. Golden Tickets: trough, ticket stub medallion and an emerald + jewel.
	ticket_panel = bare_button(top, Rect2(638, 8, 246, 82), open_page.bind(6), "Golden Tickets — Open Gachapon")
	ticket_panel.add_theme_stylebox_override("normal", cocoa_trough(41.0))
	ticket_panel.add_theme_stylebox_override("hover", cocoa_trough(41.0, 0.07))
	ticket_panel.add_theme_stylebox_override("pressed", cocoa_trough(41.0, -0.12))
	var stub := Control.new()
	stub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(ticket_panel, stub, Rect2(-38, -14, 116, 110))
	stub.draw.connect(paint_ticket.bind(stub))
	ticket_label = S.label(ticket_panel, "", Rect2(76, 2, 100, 74), 42, cream)
	ticket_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	S.outlined(ticket_label, 42, cream, cocoa.darkened(0.45), 8, 0.8)
	var jewel := Control.new()
	jewel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(ticket_panel, jewel, Rect2(176, 9, 60, 62))
	jewel.draw.connect(paint_jewel.bind(jewel))

	# 4. Brass and enamel gear charm (Sound + Themes + Reset).
	var gear_btn := bare_button(top, Rect2(924, -4, 116, 124), open_page.bind(4), "Settings, Sound & Themes")
	skin_of(gear_btn, paint_gear)
	mute = gear_btn
	interactions.append(story_button)
	interactions.append(gear_btn) # interactions[1] opens page 4 (Settings & Themes)!
	interactions.append(ticket_panel)

	# 5. Hanging wooden shop sign with a striped awning: the room switcher.
	var shop_sign := Control.new()
	room_sign = shop_sign
	shop_sign.mouse_filter = Control.MOUSE_FILTER_STOP
	S.place(top, shop_sign, Rect2(326, 176, 388, 100))
	shop_sign.draw.connect(paint_sign.bind(shop_sign))
	shields.append(shop_sign)
	var prev_btn := bare_button(shop_sign, Rect2(2, 22, 86, 78), func(): cycle_room(-1), "Previous room")
	skin_of(prev_btn, paint_knob.bind(-1.0))
	var next_btn := bare_button(shop_sign, Rect2(300, 22, 86, 78), func(): cycle_room(1), "Next room")
	skin_of(next_btn, paint_knob.bind(1.0))
	interactions.append(prev_btn)
	interactions.append(next_btn)
	room_pill_label = S.label(shop_sign, "Main Mart", Rect2(80, 38, 228, 50), 32, cream)
	room_pill_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	S.outlined(room_pill_label, 32, cream, bark, 8)
	room_buttons = [prev_btn, next_btn]
	sign_crest = Control.new()
	sign_crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(shop_sign, sign_crest, Rect2(170, -16, 48, 50))
	sign_crest.draw.connect(paint_crest)

	# 6. Fever ribbon with a draining timer bar (only visible during Fever!).
	var fever_back := Control.new()
	fever_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(top, fever_back, Rect2(740, 202, 154, 56))
	fever_back.draw.connect(func() -> void:
		var hot := a_coral.lerp(a_gold, 0.42)
		fever_back.draw_style_box(S.cushion(hot, 18.0, bark, 5.0, 0.34), Rect2(0, 0, 154, 54))
		var left := clampf(game.fever / 20.0, 0.0, 1.0)
		fever_back.draw_style_box(S.flat(Color(bark, 0.38), 4.0), Rect2(14, 38, 126, 7))
		if left > 0.02: fever_back.draw_style_box(S.flat(cream, 4.0), Rect2(14, 38, 126.0 * left, 7))
	)
	fever = S.label(fever_back, "", Rect2(2, 1, 150, 38), 20, cream)
	fever.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	S.outlined(fever, 20, cream, bark, 6, 0.75, 0.0)

func paint_portrait(c: Control) -> void:
	var mid := Vector2(78, 76)
	S.disc(c, mid + Vector2(0, 9), 72.0, Color(bark, 0.20))
	# Scalloped oak frame.
	for k in 16:
		S.disc(c, mid + Vector2.from_angle(TAU * float(k) / 16.0) * 61.0, 15.5, bark)
	for k in 16:
		var dir := Vector2.from_angle(TAU * float(k) / 16.0)
		S.disc(c, mid + dir * 61.0, 12.5, wood_lo if dir.y > 0.45 else wood)
	for k in 16:
		var dir := Vector2.from_angle(TAU * float(k) / 16.0)
		if dir.y < -0.2: S.disc(c, mid + dir * 65.0 + Vector2(-1.5, -1.5), 4.0, Color(wood_hi, 0.85))
	# Glowing cream vignette behind Mina.
	S.disc(c, mid, 48.0, surface.lerp(a_gold, 0.36))
	S.disc(c, mid, 41.0, surface.lerp(a_gold, 0.16))
	S.disc(c, mid + Vector2(0, -3), 31.0, cream)
	var mina: Texture2D = game.theme_pack.texture("characters/manager.png")
	if mina != null:
		var bust := Rect2(0, 0, mina.get_width(), mina.get_width())
		c.draw_texture_rect_region(mina, Rect2(mid.x - 45.0, mid.y - 41.0, 90, 90), bust)
	S.crescent(c, mid, 42.0, 0.20)
	# Bezel: oak ring, cocoa groove, live mint XP arc.
	S.ring(c, mid, 57.0, wood, 20.0)
	S.ring(c, mid, 63.5, wood_hi, 3.0, -PI * 0.92, -PI * 0.08)
	S.ring(c, mid, 51.5, cocoa, 11.0)
	var progress := clampf(float(game.data.story_step) / 10.0, 0.06, 1.0)
	S.ring(c, mid, 51.5, a_mint, 7.0, -PI * 0.5, -PI * 0.5 + TAU * progress)
	S.ring(c, mid, 53.0, a_mint.lightened(0.55), 2.0, -PI * 0.5, -PI * 0.5 + TAU * progress)
	S.ring(c, mid, 45.5, bark, 2.5)
	# Golden star ribbon tucked across the bottom rim.
	var ribbon := a_gold.lerp(Color("#FFD76A"), 0.35)
	for side: float in [-1.0, 1.0]:
		var x := mid.x + side * 66.0
		var tail := PackedVector2Array([
			Vector2(x - side * 16.0, 126), Vector2(x + side * 10.0, 126), Vector2(x + side * 2.0, 143),
			Vector2(x + side * 10.0, 160), Vector2(x - side * 16.0, 160)
		])
		S.shape(c, tail, ribbon.darkened(0.24), bark, 3.0)
	c.draw_style_box(S.cushion(ribbon, 12.0, bark, 5.0, 0.42), Rect2(14, 115, 128, 42))
	S.star(c, Vector2(46, 133), 13.0, cream, bark, 2.5)

func paint_rate_tag() -> void:
	var plate := Color("#4A4C94") if rate_night else brass
	for x: float in [40.0, 176.0]:
		rate_tag.draw_line(Vector2(x, 0), Vector2(x, 14), bark, 5.0, true)
		rate_tag.draw_line(Vector2(x, 0), Vector2(x, 14), wood_hi, 2.0, true)
	rate_tag.draw_style_box(S.cushion(plate, 13.0, bark, 4.0, 0.30, 0.0, 0.18), Rect2(0, 9, 216, 40))
	for x: float in [14.0, 202.0]:
		S.disc(rate_tag, Vector2(x, 27), 4.2, plate.darkened(0.42))
		S.disc(rate_tag, Vector2(x - 1.0, 26), 1.8, plate.lightened(0.55))

func style_rate_tag() -> void:
	var type := S.inked(income_rate_label, 24, cream if rate_night else bark, 0.7)
	if not rate_night:
		# A light edge under dark type reads as engraving in brass.
		type.shadow_color = Color(1, 1, 1, 0.42)
		type.shadow_size = 0
		type.shadow_offset = Vector2(0, 1.6)
	rate_tag.queue_redraw()

func paint_coin_burst() -> void:
	if burst >= 1.0: return
	var mid := coin_burst.size * 0.5
	var fade := 1.0 - burst
	S.ring(coin_burst, mid, 40.0 + burst * 30.0, Color(coin_ink, fade * 0.8), 5.0 * fade + 1.0)
	for k in 6:
		var dir := Vector2.from_angle(TAU * float(k) / 6.0 + 0.3)
		S.sparkle(coin_burst, mid + dir * (44.0 + burst * 30.0), 13.0 * fade + 2.0, Color(1.0, 0.96, 0.72, fade))

func ticket_points(half_w: float, half_h: float, corner: float, notch: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var arcs := [
		[Vector2(-half_w + corner, -half_h + corner), corner, PI, PI * 1.5],
		[Vector2(half_w - corner, -half_h + corner), corner, PI * 1.5, TAU],
		[Vector2(half_w, 0), notch, PI * 1.5, PI * 0.5],
		[Vector2(half_w - corner, half_h - corner), corner, 0.0, PI * 0.5],
		[Vector2(-half_w + corner, half_h - corner), corner, PI * 0.5, PI],
		[Vector2(-half_w, 0), notch, PI * 0.5, -PI * 0.5]
	]
	for arc: Array in arcs:
		var at: Vector2 = arc[0]
		var reach: float = arc[1]
		for i in 7:
			var angle := lerpf(arc[2], arc[3], float(i) / 6.0)
			pts.append(at + Vector2(cos(angle), sin(angle)) * reach)
	return pts

func paint_ticket(c: Control) -> void:
	var paper := a_gold.lerp(Color("#FFD76A"), 0.40)
	var body := ticket_points(45.0, 28.0, 8.0, 8.0)
	c.draw_set_transform(Vector2(58, 61), deg_to_rad(-13.0), Vector2.ONE)
	c.draw_colored_polygon(body, Color(bark, 0.26))
	c.draw_set_transform(Vector2(58, 55), deg_to_rad(-13.0), Vector2.ONE)
	S.shape(c, body, paper, bark, 3.0)
	c.draw_line(Vector2(-34, -20), Vector2(34, -20), Color(1, 1, 1, 0.55), 3.5, true)
	c.draw_line(Vector2(-34, 21), Vector2(34, 21), paper.darkened(0.22), 4.0, true)
	c.draw_dashed_line(Vector2(-19, -21), Vector2(-19, 21), Color(bark, 0.60), 2.6, 5.0)
	S.disc(c, Vector2(-31, 0), 3.6, Color(bark, 0.55))
	S.star(c, Vector2(13, 0), 14.0, cream, bark, 2.6)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func paint_jewel(c: Control) -> void:
	var mid := Vector2(30, 29)
	var gem := a_mint.darkened(0.06)
	S.disc(c, mid + Vector2(0, 4), 27.0, Color(bark, 0.32))
	S.disc(c, mid, 28.0, bark)
	S.disc(c, mid, 25.0, gem.darkened(0.30))
	S.disc(c, mid + Vector2(0, -2.5), 23.5, gem)
	S.crescent(c, mid + Vector2(0, -2.5), 19.5, 0.42)
	for tone: Array in [[bark, 10.0], [Color.WHITE, 5.5]]:
		S.stroke(c, PackedVector2Array([mid + Vector2(-10, -1), mid + Vector2(10, -1)]), tone[0], tone[1])
		S.stroke(c, PackedVector2Array([mid + Vector2(0, -11), mid + Vector2(0, 9)]), tone[0], tone[1])

func gear_points(at: Vector2, root: float, tip_reach: float, teeth := 8) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in teeth:
		var a := TAU * float(i) / float(teeth) - PI * 0.5
		for corner: Array in [[root, -0.27], [tip_reach, -0.16], [tip_reach, 0.16], [root, 0.27]]:
			var angle: float = a + float(corner[1])
			pts.append(at + Vector2(cos(angle), sin(angle)) * float(corner[0]))
	return pts

func paint_gear(c: Control) -> void:
	var mid := Vector2(58, 57)
	var up := mid - Vector2(0, 3)
	var enamel := surface.lerp(a_gold, 0.14)
	S.disc(c, mid + Vector2(0, 8), 54.0, Color(bark, 0.22))
	S.disc(c, mid, 56.0, bark)
	S.disc(c, mid, 53.0, brass.darkened(0.26))
	S.disc(c, up, 51.5, brass)
	S.ring(c, up, 46.5, brass.lightened(0.55), 4.0, -PI * 0.95, -PI * 0.52)
	S.disc(c, up, 41.5, brass.lerp(bark, 0.72))
	S.disc(c, up, 39.5, enamel)
	S.ring(c, up, 36.0, enamel.darkened(0.10), 5.0, PI * 0.12, PI * 0.80)
	S.shape(c, gear_points(up + Vector2(0, 3), 21.0, 30.0), brass.darkened(0.30), bark, 3.0)
	S.shape(c, gear_points(up, 21.0, 30.0), brass, bark, 3.0)
	S.ring(c, up, 16.0, brass.lightened(0.45), 3.0, -PI * 0.95, -PI * 0.45)
	S.disc(c, up, 10.5, bark)
	S.disc(c, up, 7.5, enamel)
	S.crescent(c, up, 35.0, 0.34, -PI * 0.90, -PI * 0.32)
	S.sparkle(c, up + Vector2(25, -25), 10.0, Color.WHITE, bark, 2.0)

func paint_sign(c: Control) -> void:
	var width := c.size.x
	# Short hanging links above the awning.
	for x: float in [70.0, width - 70.0]:
		c.draw_line(Vector2(x, -20), Vector2(x, 14), bark, 6.0, true)
		c.draw_line(Vector2(x, -20), Vector2(x, 14), wood_hi, 2.4, true)
	# Oak board with a lighter plank face.
	c.draw_style_box(S.frame(wood.lerp(wood_hi, 0.45), 24.0, wood, bark, 6.0, 6.0), Rect2(0, 14, width, 86))
	for y: float in [46.0, 70.0]:
		c.draw_line(Vector2(92, y), Vector2(width - 92, y), Color(wood_lo, 0.20), 2.0, true)
	# Striped awning valance.
	var stripe_a := a_coral.lerp(surface, 0.10)
	var stripe_b := cream
	var from_x := 18.0
	var to_x := width - 18.0
	var count := 12
	var step := (to_x - from_x) / float(count)
	c.draw_style_box(S.flat(bark, 7.0), Rect2(from_x - 3.0, 4, to_x - from_x + 6.0, 22))
	S.scallops(c, from_x, to_x, 24.0, step * 0.5, stripe_a, stripe_b, bark)
	for i in count:
		c.draw_rect(Rect2(from_x + step * float(i), 7, step + 0.5, 17), stripe_a if i % 2 == 0 else stripe_b)
	c.draw_line(Vector2(from_x + 2.0, 10), Vector2(to_x - 2.0, 10), Color(1, 1, 1, 0.38), 3.0, true)

func paint_knob(c: Control, dir: float) -> void:
	var mid := Vector2(c.size.x * 0.5, 41.0)
	S.disc(c, mid + Vector2(0, 5), 26.0, Color(bark, 0.26))
	S.disc(c, mid, 27.5, bark)
	S.disc(c, mid, 24.5, surface.darkened(0.16))
	S.disc(c, mid + Vector2(0, -2.5), 23.0, cream)
	var chevron := PackedVector2Array([
		mid + Vector2(-dir * 5.0, -13.5), mid + Vector2(dir * 7.0, -2.5), mid + Vector2(-dir * 5.0, 8.5)
	])
	S.stroke(c, chevron, bark, 7.0)

func paint_crest() -> void:
	var c := sign_crest
	var mid := Vector2(24, 24)
	S.disc(c, mid + Vector2(0, 3), 22.0, Color(bark, 0.28))
	S.disc(c, mid, 23.5, bark)
	if sign_time == "Night":
		var sky := Color("#3B3E86")
		S.disc(c, mid, 20.5, sky)
		S.disc(c, mid + Vector2(-2, 0), 10.5, Color("#FFE9A6"))
		S.disc(c, mid + Vector2(3.5, -3.5), 9.0, sky)
		S.sparkle(c, mid + Vector2(9, 8), 5.0, Color("#FFF6CC"))
		S.disc(c, mid + Vector2(-9, -10), 1.8, Color("#FFF6CC"))
	elif sign_time == "Sunset":
		S.disc(c, mid, 20.5, Color("#FFC08A"))
		S.disc(c, mid + Vector2(0, 3), 10.5, Color("#FF7A45"))
		var ground := PackedVector2Array()
		for i in 13:
			var angle := lerpf(0.30, PI - 0.30, float(i) / 12.0)
			ground.append(mid + Vector2(cos(angle), sin(angle)) * 20.5)
		S.shape(c, ground, Color("#E7625F"))
		c.draw_line(mid + Vector2(-19, 6), mid + Vector2(19, 6), Color("#FFE9C4"), 2.2, true)
	else:
		S.disc(c, mid, 20.5, Color("#A6DCFA"))
		for k in 8:
			var dir := Vector2.from_angle(TAU * float(k) / 8.0)
			c.draw_line(mid + dir * 12.5, mid + dir * 17.0, Color("#F6A21E"), 3.2, true)
		S.disc(c, mid, 10.0, Color("#E8901A"))
		S.disc(c, mid, 8.2, Color("#FFD23F"))
	S.crescent(c, mid, 17.5, 0.30, -PI * 0.90, -PI * 0.35)

# --- Side rails: glossy enamel pin charms ------------------------------------

## One enamel pin: tinted metal rim, lighter enamel face, layered icon, specular
## crescent and an arched ribbon nameplate. Returns its button, label and canvas.
func charm(parent: Control, at: Vector2, tint: Color, caption: String, hint: String, action: Callable, art: Callable) -> Dictionary:
	var b := bare_button(parent, Rect2(at, CHARM_SIZE), action, hint)
	var canvas := skin_of(b, func(c: Control) -> void:
		paint_pin(c, Vector2(58, 54), 50.0, tint, art)
		paint_nameplate(c, Vector2(58, 104), 55.0, tint)
	)
	var plate := S.label(b, caption, Rect2(2, 84, 112, 34), 22, cream)
	plate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	S.outlined(plate, 22, cream, bark, 6, 0.75, 0.0)
	interactions.append(b)
	return {"button": b, "label": plate, "skin": canvas}

func paint_pin(c: Control, mid: Vector2, radius: float, tint: Color, art: Callable) -> void:
	var face := tint.lerp(Color.WHITE, 0.62)
	var up := mid - Vector2(0, 3)
	S.disc(c, mid + Vector2(0, 8), radius, Color(bark, 0.22))
	S.disc(c, mid, radius + 3.0, bark)
	S.disc(c, mid, radius, tint.darkened(0.24))
	S.disc(c, up, radius - 1.5, tint)
	S.ring(c, up, radius - 6.0, tint.lightened(0.50), 4.0, -PI * 0.95, -PI * 0.55)
	S.disc(c, up, radius - 10.5, tint.lerp(bark, 0.72))
	S.disc(c, up, radius - 12.5, face)
	S.ring(c, up, radius - 16.0, face.darkened(0.10), 5.0, PI * 0.12, PI * 0.80)
	if art.is_valid(): art.call(c, up)
	S.crescent(c, up, radius - 16.5, 0.40, -PI * 0.90, -PI * 0.30)

func paint_nameplate(c: Control, mid: Vector2, half: float, tint: Color) -> void:
	var steps := 12
	var upper := PackedVector2Array()
	var lower := PackedVector2Array()
	for i in steps + 1:
		var t := lerpf(-1.0, 1.0, float(i) / float(steps))
		var sag := -7.0 * t * t
		upper.append(mid + Vector2(t * half, sag - 15.0))
		lower.append(mid + Vector2(t * half, sag + 15.0))
	var band := upper.duplicate()
	band.append(mid + Vector2(half - 9.0, -7.0))
	for i in range(steps, -1, -1): band.append(lower[i])
	band.append(mid + Vector2(-half + 9.0, -7.0))
	var shadow := PackedVector2Array()
	for p in band: shadow.append(p + Vector2(0, 4))
	c.draw_colored_polygon(shadow, Color(bark, 0.22))
	S.shape(c, band, tint.darkened(0.10), bark, 3.0)
	var sheen := PackedVector2Array()
	for i in range(2, steps - 1): sheen.append(upper[i] + Vector2(0, 5))
	c.draw_polyline(sheen, Color(1, 1, 1, 0.42), 2.6, true)

func art_rush(c: Control, mid: Vector2) -> void:
	var pct := clampf(float(game.rush_charge) / float(game.RUSH_GOAL), 0.0, 1.0)
	var ready: bool = pct >= 1.0 and game.fever <= 0.0
	# The charge fills the pin's metal rim.
	S.ring(c, mid, 43.8, Color(bark, 0.30), 7.0)
	if pct > 0.0: S.ring(c, mid, 43.8, a_gold.lerp(Color.WHITE, 0.62), 5.5, -PI * 0.5, -PI * 0.5 + TAU * pct)
	var bolt := PackedVector2Array()
	for p: Vector2 in [Vector2(6, -29), Vector2(-17, 4), Vector2(-3, 4), Vector2(-9, 29), Vector2(17, -8), Vector2(3, -8)]:
		bolt.append(mid + p)
	S.shape(c, bolt, a_gold.lerp(Color("#FFE45C"), 0.55) if ready else cream.lerp(a_gold, 0.22 + pct * 0.40), bark, 3.5)
	c.draw_line(mid + Vector2(3, -22), mid + Vector2(-10, -1), Color(1, 1, 1, 0.65), 3.0, true)
	if ready: S.sparkle(c, mid + Vector2(24, -22), 9.0, Color.WHITE, bark, 2.0)

func art_promo(c: Control, at: Vector2) -> void:
	var mid := at + Vector2(-7, 1)
	var cone := PackedVector2Array([mid + Vector2(-20, -7), mid + Vector2(16, -24), mid + Vector2(16, 22), mid + Vector2(-20, 6)])
	var grip := PackedVector2Array([mid + Vector2(-11, 7), mid + Vector2(1, 10), mid + Vector2(-2, 27), mid + Vector2(-14, 24)])
	S.shape(c, grip, a_gold.lerp(Color("#FFD76A"), 0.30), bark, 3.0)
	S.shape(c, cone, cream, bark, 3.2)
	c.draw_line(mid + Vector2(-14, -5), mid + Vector2(10, -16), Color(1, 1, 1, 0.9), 3.0, true)
	c.draw_style_box(S.flat(a_coral, 4.0, bark, 3), Rect2(mid + Vector2(-30, -8), Vector2(12, 15)))
	S.shape(c, S.ellipse_points(mid + Vector2(16, -1), 7.0, 24.0), a_coral.lerp(surface, 0.18), bark, 3.0)
	for reach: float in [15.0, 25.0]:
		S.ring(c, mid + Vector2(20, -1), reach, bark, 3.6, -0.62, 0.62)

func art_gacha(c: Control, mid: Vector2) -> void:
	var half := PackedVector2Array()
	for i in 17:
		var angle := PI * float(i) / 16.0
		half.append(mid + Vector2(cos(angle), sin(angle)) * 27.0)
	S.disc(c, mid, 30.0, bark)
	S.disc(c, mid, 27.0, a_coral.lerp(surface, 0.10))
	c.draw_colored_polygon(half, cream)
	S.ring(c, mid, 28.5, bark, 3.4)
	c.draw_line(mid + Vector2(-28, 0), mid + Vector2(28, 0), bark, 4.0, true)
	S.ring(c, mid, 20.0, Color(1, 1, 1, 0.75), 4.0, -PI * 0.88, -PI * 0.58)
	S.disc(c, mid, 10.0, bark)
	S.disc(c, mid, 7.2, a_gold.lerp(Color("#FFD76A"), 0.35))
	S.disc(c, mid + Vector2(-2, -2), 2.4, Color(1, 1, 1, 0.8))

func art_gift(c: Control, mid: Vector2) -> void:
	var wrap := a_coral.lerp(surface, 0.08)
	var bow := a_gold.lerp(Color("#FFD76A"), 0.30)
	for side: float in [-1.0, 1.0]:
		S.shape(c, S.ellipse_points(mid + Vector2(side * 12.0, -26), 11.5, 8.0, 18), bow, bark, 3.0)
		S.disc(c, mid + Vector2(side * 12.0, -26), 3.4, bow.darkened(0.26))
	c.draw_style_box(S.flat(wrap.darkened(0.08), 6.0, bark, 3), Rect2(mid + Vector2(-25, -8), Vector2(50, 36)))
	c.draw_style_box(S.flat(wrap.lightened(0.22), 6.0, bark, 3), Rect2(mid + Vector2(-30, -20), Vector2(60, 17)))
	c.draw_rect(Rect2(mid + Vector2(-6.5, -17), Vector2(13, 42)), bow)
	for x: float in [-6.5, 6.5]:
		c.draw_line(mid + Vector2(x, -17), mid + Vector2(x, 25), bark, 2.2, true)
	c.draw_line(mid + Vector2(-24, -15), mid + Vector2(-12, -15), Color(1, 1, 1, 0.65), 3.0, true)
	S.disc(c, mid + Vector2(0, -24), 6.5, bark)
	S.disc(c, mid + Vector2(0, -24), 4.2, bow)

func art_event(c: Control, mid: Vector2) -> void:
	if game.events.critic_ready and not game.events.delivery_active:
		S.star(c, mid + Vector2(0, 5), 30.0, a_gold.darkened(0.22), bark, 3.2)
		S.star(c, mid + Vector2(0, 2), 30.0, a_gold.lerp(Color("#FFE45C"), 0.5), bark, 3.2)
		c.draw_line(mid + Vector2(-9, -8), mid + Vector2(-3, -17), Color(1, 1, 1, 0.7), 3.0, true)
	else:
		var bowl: Texture2D = game.theme_pack.texture("ui/icon_ramen.png")
		if bowl != null: c.draw_texture_rect(bowl, Rect2(mid - Vector2(33, 34), Vector2(66, 66)), false)

func build_left_rail() -> void:
	left_rail = Control.new()
	left_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(left_rail)

	# Pin 1: free 2× Cozy Rush meter (sunset amber).
	var rush := charm(left_rail, Vector2.ZERO, a_gold.lerp(a_coral, 0.24).lerp(surface, 0.12), "0/8",
		"Serve shoppers to charge Free 2× Cozy Rush!", func(): game.trigger_rush_boost(), art_rush)
	rush_rail_btn = rush.button
	rush_rail_ring = rush.skin
	rush_rail_lbl = rush.label
	rush_rail_dot = make_dot(rush_rail_btn, Vector2(78, -8), "2×", a_mint.darkened(0.08))
	rush_rail_dot.visible = false

	# Pin 2: Street Promote megaphone (mint teal).
	var promo := charm(left_rail, Vector2(0, CHARM_STEP), a_mint.lerp(Color("#3FC3C9"), 0.35).lerp(surface, 0.22), "Promo",
		"Street Promote — Call fresh shoppers into the Mart!", func(): game.street_promote(), art_promo)
	promo_rail_btn = promo.button
	promo_rail_lbl = promo.label

func build_right_rail() -> void:
	rail = Control.new()
	right_rail = rail
	rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rail)

	# Pin 1: Gachapon capsule (coral cream), always visible.
	var gacha := charm(rail, Vector2.ZERO, a_coral.lerp(surface, 0.30), "Gacha", "In-Store Gachapon", open_page.bind(6), art_gacha)
	gacha_rail_btn = gacha.button
	gacha_rail_dot = make_dot(gacha_rail_btn, Vector2(78, -8), "2")
	gacha_rail_dot_lbl = gacha_rail_dot.get_child(0)

	# Pin 2: Daily gift (warm honey gold), hides once claimed.
	var daily := charm(rail, Vector2(0, CHARM_STEP), a_gold.lerp(surface, 0.16), "Gift!", "Claim Daily Gift!",
		func(): game.events.claim_daily(), art_gift)
	daily_rail_btn = daily.button
	make_dot(daily_rail_btn, Vector2(78, -8), "!")

	# Pin 3: live event, a scooter delivery or the food critic (jade mint).
	var live := charm(rail, Vector2(0, CHARM_STEP * 2.0), a_mint.lerp(Color("#8FD6A4"), 0.45).lerp(surface, 0.14), "30s", "", tap_event_pill, art_event)
	event_rail_btn = live.button
	event_rail_lbl = live.label
	event_rail_skin = live.skin
	make_dot(event_rail_btn, Vector2(78, -8), "!")
	event_rail_btn.visible = false
	event_pill = event_rail_btn

# --- Bottom thumb zone: parchment quest memo above an oak counter tray --

func memo_paper(tone: Color, ready: bool) -> StyleBox:
	var paper := S.Layered.new()
	var base := S.flat(bark if ready else wood_lo.lerp(bark, 0.35), 28.0)
	base.shadow_color = Color(bark, 0.22)
	base.shadow_size = 10
	base.shadow_offset = Vector2(0, 5)
	paper.add(base)
	paper.add(S.flat(tone.darkened(0.16).lerp(wood, 0.22), 25.0), 3.0, 3.0, 3.0, 3.0)
	paper.add(S.flat(tone, 25.0), 3.0, 3.0, 3.0, 10.0)
	paper.add(S.gloss_band(0.50, 20.0), 10.0, 8.0, 10.0, 0.0, 0.30)
	return paper

func build_dock() -> void:
	dock = Control.new()
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dock)

	# Leave room for the full lift and scale of a held tab.
	quest = bare_button(dock, Rect2(34, -140, 972, 104), tap_quest)
	quest_skin = skin_of(quest, paint_memo)
	quest_check_badge = Control.new()
	quest_check_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(quest, quest_check_badge, Rect2(10, 6, 92, 92))
	quest_check_badge.draw.connect(paint_seal)
	quest_check_badge.pivot_offset = Vector2(46, 46)
	quest_meta = S.label(quest, "", Rect2(118, 9, 560, 32), 22, muted)
	S.inked(quest_meta, 22, ink.lerp(wood, 0.45), 0.6)
	quest_text = S.label(quest, "", Rect2(118, 39, 640, 50), 33, ink)
	S.inked(quest_text, 33, ink, 0.7)
	quest_stamp = Control.new()
	quest_stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(quest, quest_stamp, Rect2(650, 12, 304, 78))
	quest_stamp.pivot_offset = Vector2(152, 39)
	quest_stamp.draw.connect(paint_stamp)
	quest_badge = S.label(quest, "", Rect2(650, 12, 304, 74), 30, ink)
	quest_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interactions.append(quest)
	style_quest(false)

	# Sculpted oak counter tray housing five cushioned tabs.
	tray = Panel.new()
	tray.mouse_filter = Control.MOUSE_FILTER_STOP
	tray.add_theme_stylebox_override("panel", S.trough(surface.lerp(edge, 0.62), 42.0, wood, bark, 10.0, 8.0, 0.30))
	S.place(dock, tray, Rect2(0, -6, HUD_WIDTH, 184))
	shields.append(tray)
	var highlight := skin_of(tray, func(c: Control) -> void:
		# Soft bevel highlight along the top of the timber rim.
		c.draw_line(Vector2(44, 6.5), Vector2(c.size.x - 44.0, 6.5), Color(1, 1, 1, 0.30), 3.0, true)
	)
	highlight.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dock_items := [
		["Decor", 0, "props/snack_shelf_front.png", a_coral.lerp(a_gold, 0.60).lerp(surface, 0.52), Rect2(8, -6, 164, 88)],
		["Staff", 1, "characters/manager.png", a_mint.lerp(Color("#A9C79B"), 0.45).lerp(surface, 0.52), Rect2(42, -12, 96, 98)],
		["Book", 5, "ui/icon_ramen.png", a_gold.lerp(surface, 0.46), Rect2(42, -12, 96, 96)],
		["R&D", 2, "ui/token_crate.png", Color("#6FBDF0").lerp(surface, 0.50), Rect2(42, -12, 96, 96)],
		["Tabs", 3, "ui/clipboard_icon.png", surface.lerp(wood, 0.30), Rect2(42, -12, 96, 98)]
	]
	for i in dock_items.size():
		var item: Array = dock_items[i]
		var target_page: int = item[1]
		var tint: Color = item[3]
		var b := Button.new()
		b.add_theme_stylebox_override("normal", pillow(tint, 30.0))
		b.add_theme_stylebox_override("hover", pillow(tint.lightened(0.10), 30.0))
		b.add_theme_stylebox_override("pressed", pillow(tint.darkened(0.06), 30.0, 4.0))
		b.add_theme_stylebox_override("focus", S.flat(Color.TRANSPARENT, 30.0, ink, 4))
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect(open_page.bind(target_page))
		S.place(dock, b, Rect2(TRAY_PADDING + TAB_STEP * i, 12, TAB_WIDTH, 144))
		dock_buttons.append(b)
		interactions.append(b)
		b.tooltip_text = HEADERS[target_page]
		var sprite := S.icon(b, game.theme_pack.texture(item[2]), item[4])
		attach_lift(b, sprite)
		var title := S.label(b, item[0], Rect2(0, 86, TAB_WIDTH, 46), 28, cream)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		S.outlined(title, 28, cream, bark, 7, 0.75, 0.22)
		var dot := make_dot(b, Vector2(TAB_WIDTH - 38, -10))
		dot.visible = false
		dock_dots.append(dot)

	# Chalk-tag room cue above the memo.
	var hint_back := Panel.new()
	hint_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_back.position = Vector2(150, quest.position.y - 148)
	hint_back.size = Vector2(740, 52)
	var hint_look := S.Layered.new()
	hint_look.add(S.flat(Color(bark, 0.94), 26.0)).add(S.flat(Color(wood_hi, 0.85), 23.0), 3.0, 3.0, 3.0, 3.0).add(S.flat(Color(cocoa, 0.97), 21.0), 5.5, 5.5, 5.5, 5.5)
	hint_back.add_theme_stylebox_override("panel", hint_look)
	dock.add_child(hint_back)
	tip = S.label(hint_back, "", Rect2(16, 0, 708, 52), 25, cream)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	S.inked(tip, 25, cream, 0.5)
	hint_back.modulate.a = 0

func paint_memo(c: Control) -> void:
	var paper := surface.lerp(a_gold, 0.34) if quest_ready else surface
	c.draw_style_box(memo_paper(paper, quest_ready), Rect2(Vector2.ZERO, c.size))
	# Perforated stub under the wax seal, like a tear-off task slip.
	c.draw_dashed_line(Vector2(108, 14), Vector2(108, c.size.y - 22.0), Color(wood_lo, 0.50), 2.6, 7.0)
	if not quest_ready:
		c.draw_style_box(S.flat(Color(wood, 0.16), 26.0), Rect2(c.size.x - 208.0, 26, 184, 52))
	# Folded corner.
	var fold := PackedVector2Array([Vector2(c.size.x - 40.0, 3.5), Vector2(c.size.x - 3.5, 38), Vector2(c.size.x - 34.0, 32)])
	S.shape(c, fold, paper.darkened(0.12).lerp(wood, 0.18), Color(wood_lo, 0.75), 2.0)

func paint_seal() -> void:
	var c := quest_check_badge
	var mid := Vector2(46, 46)
	var wax := a_mint.darkened(0.10) if quest_ready else a_coral.lerp(wood_lo, 0.30)
	var rim := wax.lerp(bark, 0.62)
	if quest_ready:
		S.disc(c, mid, 46.0, Color(a_mint, 0.20))
		S.disc(c, mid, 41.5, Color(a_mint, 0.28))
	else:
		S.disc(c, mid + Vector2(0, 5), 35.0, Color(bark, 0.22))
	for k in 12: S.disc(c, mid + Vector2.from_angle(TAU * float(k) / 12.0) * 27.0, 11.5, rim)
	S.disc(c, mid, 29.0, rim)
	for k in 12: S.disc(c, mid + Vector2.from_angle(TAU * float(k) / 12.0) * 27.0, 8.8, wax)
	S.disc(c, mid, 28.0, wax)
	S.ring(c, mid, 21.5, wax.darkened(0.22), 3.0)
	S.ring(c, mid, 21.5, wax.lightened(0.40), 3.0, -PI * 0.95, -PI * 0.45)
	if quest_ready:
		var tick := PackedVector2Array([mid + Vector2(-12, 0), mid + Vector2(-3, 9), mid + Vector2(13, -10)])
		S.stroke(c, tick, wax.darkened(0.45), 11.0)
		S.stroke(c, tick, Color.WHITE, 6.5)
	else:
		S.star(c, mid + Vector2(0, 1), 15.0, cream, wax.darkened(0.45), 2.6)
	S.crescent(c, mid, 24.0, 0.30, -PI * 0.92, -PI * 0.40)

func paint_stamp() -> void:
	var c := quest_stamp
	var plate := a_gold.lerp(Color("#FFD76A"), 0.30)
	c.draw_style_box(S.cushion(plate, 22.0, bark, 7.0, 0.46, 0.0, 0.26), Rect2(Vector2.ZERO, c.size))
	c.draw_style_box(S.flat(Color.TRANSPARENT, 15.0, Color(1, 1, 1, 0.55), 2), Rect2(9, 8, c.size.x - 18.0, c.size.y - 24.0))
	S.sparkle(c, Vector2(c.size.x - 12.0, 8), 15.0, Color.WHITE, bark, 2.4)
	S.sparkle(c, Vector2(14, c.size.y - 14.0), 9.0, Color.WHITE, bark, 2.0)

## Switches the memo between its resting look and the gleaming claim state.
func style_quest(ready: bool) -> void:
	quest_ready = ready
	quest_stamp.visible = ready
	if ready:
		S.outlined(quest_badge, 31, Color.WHITE, bark, 9, 0.8)
		quest_badge.position = Vector2(quest_stamp.position.x, 10)
		quest_badge.size = Vector2(304, 70)
	else:
		S.inked(quest_badge, 27, ink, 0.65)
		quest_badge.position = Vector2(quest.size.x - 208.0, 26)
		quest_badge.size = Vector2(184, 50)
	quest_skin.queue_redraw()
	quest_check_badge.queue_redraw()
	if stamp_pulse: stamp_pulse.kill()
	quest_stamp.scale = Vector2.ONE
	quest_check_badge.scale = Vector2.ONE
	if ready:
		stamp_pulse = quest_stamp.create_tween().set_loops()
		stamp_pulse.tween_property(quest_stamp, "scale", Vector2(1.045, 1.045), 0.55).set_trans(Tween.TRANS_SINE)
		stamp_pulse.parallel().tween_property(quest_check_badge, "scale", Vector2(1.08, 1.08), 0.55).set_trans(Tween.TRANS_SINE)
		stamp_pulse.tween_property(quest_stamp, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_SINE)
		stamp_pulse.parallel().tween_property(quest_check_badge, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_SINE)

func cycle_room(delta: int) -> void:
	var count: int = game.ROOM_NAMES.size()
	var next_room: int = (game.current_room + delta + count) % count
	for i in count:
		if is_hud_visible(game.tutorial.ROOMS[next_room]):
			game.visit(next_room)
			return
		next_room = (next_room + delta + count) % count

func blocks_world(at: Vector2) -> bool:
	if is_overlay_open(): return true
	if is_instance_valid(tutorial_overlay) and tutorial_overlay.skip.is_visible_in_tree() and tutorial_overlay.skip.get_global_rect().has_point(at): return true
	for control in interactions:
		if control.is_visible_in_tree() and control.get_global_rect().has_point(at): return true
	for control in shields:
		if control.is_visible_in_tree() and control.get_global_rect().has_point(at): return true
	return false

func _process(delta: float) -> void:
	bob_time += delta
	roll_coins(delta)
	position_charms()
	if delivery_modal_open and is_instance_valid(delivery_timer_label) and game.events.delivery_active:
		delivery_timer_label.text = "Tap the 3 requested items before the rider leaves! (%ds)" % ceili(game.events.delivery_timer)
	if not editing_tab or not DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD): return
	var current := DisplayServer.virtual_keyboard_get_height()
	if current != keyboard_height:
		keyboard_height = current
		layout()

func position_charms() -> void:
	if is_instance_valid(daily_rail_btn) and daily_rail_btn.visible:
		daily_rail_btn.position.y = CHARM_STEP + sin(bob_time * 4.2) * 5.0
	if is_instance_valid(event_rail_btn) and event_rail_btn.visible:
		var base_y := CHARM_STEP * 2.0 if (is_instance_valid(daily_rail_btn) and daily_rail_btn.visible) else CHARM_STEP
		event_rail_btn.position.y = base_y + sin(bob_time * 4.8) * 5.0
	if is_instance_valid(rush_rail_btn) and game.rush_charge >= game.RUSH_GOAL and game.fever <= 0.0:
		rush_rail_btn.position.y = sin(bob_time * 5.2) * 5.0
	elif is_instance_valid(rush_rail_btn):
		rush_rail_btn.position.y = 0.0
	if is_instance_valid(promo_rail_btn):
		if game.promo_wait <= 0.0:
			promo_rail_btn.position.y = promo_rest_y + sin(bob_time * 3.8 + 1.0) * 4.0
		else:
			promo_rail_btn.position.y = promo_rest_y

## The counter rolls toward the real balance instead of jumping: most of the
## gap closes in about 0.3s, and it always moves at least one coin per frame.
func roll_coins(delta: float) -> void:
	if not is_instance_valid(money) or display_coins < 0.0: return
	var target := float(game.data.coins)
	if is_equal_approx(display_coins, target): return
	var step := maxf(absf(target - display_coins) * minf(1.0, delta * 12.0), 1.0)
	display_coins = move_toward(display_coins, target, step)
	show_coins(roundi(display_coins))

## Long balances step the type down instead of being cut off with an ellipsis.
func show_coins(amount: int) -> void:
	money.text = digits(amount)
	fit_counter(money, 44)

func fit_counter(counter: Label, maximum: int) -> void:
	var font := counter.label_settings.font
	var width := font.get_string_size(counter.text, HORIZONTAL_ALIGNMENT_LEFT, -1, maximum).x
	counter.label_settings.font_size = mini(maximum, floori(maximum * (counter.size.x - 6.0) / maxf(width, 1.0)))

## Golden pop when coins arrive: the coin bounces, the number flashes white and a ring of sparkles opens.
func pop_coins() -> void:
	pop_widget(wallet_panel)
	if coin_fx: coin_fx.kill()
	coin_icon.scale = Vector2(1.30, 1.30)
	burst = 0.0
	coin_fx = coin_icon.create_tween().set_parallel(true)
	coin_fx.tween_property(coin_icon, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	coin_fx.tween_property(money.label_settings, "font_color", coin_ink, 0.40).from(Color.WHITE)
	coin_fx.tween_method(func(value: float) -> void:
		burst = value
		coin_burst.queue_redraw()
	, 0.0, 1.0, 0.45)

func layout() -> void:
	var viewport := get_viewport_rect().size
	var left := (viewport.x - HUD_WIDTH) * 0.5
	var safe_top := 0.0
	var safe_bottom := 0.0
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var window_size := Vector2(get_window().size)
		var ratio := viewport.y / maxf(window_size.y, 1.0)
		safe_top = maxf(0.0, safe.position.y) * ratio
		safe_bottom = maxf(0.0, window_size.y - safe.end.y) * ratio
	top.position = Vector2(left, 18 + safe_top)
	if is_instance_valid(rail):
		rail.position = Vector2(left + HUD_WIDTH - CHARM_SIZE.x - 12, 188 + safe_top)
	if is_instance_valid(left_rail):
		left_rail.position = Vector2(left + 12, 224 + safe_top)
		# At default zoom the staff passage sits under Promo on shorter screens.
		# Reserve its floating tag without moving the HUD during pans.
		var passage: Rect2 = game.rooms[1].doorway("staff_passage")
		var door_y: float = passage.get_center().y + (viewport.y - game.theme_pack.canvas.y) * 0.5
		promo_rest_y = CHARM_STEP
		if absf(left_rail.position.y + CHARM_STEP + CHARM_SIZE.y * 0.5 - door_y) < CHARM_SIZE.y * 0.5 + 64.0:
			promo_rest_y = maxf(CHARM_STEP, door_y + 64.0 - left_rail.position.y)
		position_charms()
	dock.position = Vector2(left, viewport.y - 186 - safe_bottom)
	if is_instance_valid(pane):
		pane.position = Vector2(left, (viewport.y - pane.size.y) * 0.5)
	if is_instance_valid(sub_card):
		var ratio := viewport.y / maxf(get_window().size.y, 1.0)
		var available := viewport.y - maxf(safe_bottom, keyboard_height * ratio)
		sub_card.position = Vector2((viewport.x - sub_card.size.x) * 0.5,
			maxf(24 + safe_top, (available - sub_card.size.y) * 0.5))
	if is_instance_valid(dialogue_card):
		dialogue_card.position = Vector2(left + 26, viewport.y - safe_bottom - dialogue_card.size.y - 34)
	if is_instance_valid(toast_card):
		toast_card.position.x = left + (HUD_WIDTH - toast_card.size.x) * 0.5

func pop_widget(node: Control) -> void:
	if not is_instance_valid(node): return
	node.pivot_offset = node.size * 0.5
	var tw := node.create_tween()
	tw.tween_property(node, "scale", Vector2(1.06, 1.06), 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func is_hud_visible(feature_id: String) -> bool:
	return game.tutorial.feature_visible(feature_id)

func reveal_features() -> void:
	story_button.visible = is_hud_visible("story")
	room_sign.visible = is_hud_visible("room_sign")
	ticket_panel.visible = is_hud_visible("gacha")
	rate_tag.visible = is_hud_visible("idle")
	rush_rail_btn.visible = is_hud_visible("rush")
	promo_rail_btn.visible = is_hud_visible("promo")
	left_rail.visible = rush_rail_btn.visible or promo_rail_btn.visible
	gacha_rail_btn.visible = ticket_panel.visible
	rail.visible = gacha_rail_btn.visible or daily_rail_btn.visible or event_rail_btn.visible
	quest.visible = is_hud_visible("quest")
	for i in dock_buttons.size():
		dock_buttons[i].visible = is_hud_visible(DOCK_FEATURES[i])
	layout_tabs()

func layout_tabs() -> void:
	var count := 0
	for tab in dock_buttons:
		if tab.visible: count += 1
	dock.visible = quest.visible or count > 0
	tray.visible = count > 0
	tray.size.x = 2.0 * TRAY_PADDING + TAB_STEP * count - TAB_GAP
	tray.position.x = (HUD_WIDTH - tray.size.x) * 0.5
	var x := tray.position.x + TRAY_PADDING
	for tab in dock_buttons:
		if tab.visible:
			tab.position.x = x
			x += TAB_STEP

func fly_coin(start: Vector2) -> void:
	var coin := S.icon(self, game.theme_pack.texture("ui/coin_icon.png"), Rect2(start, Vector2(82, 82)))
	coin.z_index = 90
	var generation: int = game.session_generation
	var flight := coin.create_tween()
	flight.tween_method(func(t: float):
		if generation != game.session_generation or not is_instance_valid(coin_icon):
			coin.hide()
			return
		var dest := coin_icon.get_global_rect().get_center()
		coin.position = start.bezier_interpolate(start + Vector2(-360, -180), dest + Vector2(-200, 270), dest, t) - coin.size / 2
	, 0.0, 1.0, 0.58)
	flight.tween_callback(func():
		if generation == game.session_generation: pop_coins()
		coin.queue_free()
	)

func update_live() -> void:
	if not is_instance_valid(money): return
	if is_instance_valid(star_ribbon_label):
		star_ribbon_label.text = "%.1f" % game.data.store_stars
	if is_instance_valid(portrait_ring):
		portrait_ring.queue_redraw()
	update_quest()
	if display_coins < 0.0:
		# First paint after a (re)build: show the balance at once, no roll.
		display_coins = float(game.data.coins)
		show_coins(game.data.coins)
	elif last_coins >= 0 and game.data.coins > last_coins:
		pop_coins()
	last_coins = game.data.coins
	if last_tickets >= 0 and game.data.tickets > last_tickets:
		pop_widget(ticket_panel)
	last_tickets = game.data.tickets
	if is_instance_valid(ticket_label):
		ticket_label.text = "%d" % game.data.tickets
		fit_counter(ticket_label, 42)
	if is_instance_valid(gacha_rail_dot):
		gacha_rail_dot.visible = game.data.tickets > 0 and game.data.story_step >= 1
		gacha_rail_dot_lbl.text = str(mini(99, game.data.tickets))
	if is_instance_valid(room_pill_label) and game.current_room >= 0:
		room_pill_label.text = game.ROOM_NAMES[game.current_room]
		var tod: String = str(game.visual_atmosphere().label)
		if tod != sign_time:
			sign_time = tod
			sign_crest.queue_redraw()
		sign_crest.tooltip_text = tod
	if is_instance_valid(income_rate_label):
		# The moon tracks the simulated clock (the Night Owl window), not the lighting look.
		var night: bool = game.is_sim_midnight()
		income_rate_label.text = ("☽ +%d C/min" if night else "+%d C/min") % game.idle_rate_per_min()
		if night != rate_night:
			rate_night = night
			style_rate_tag()
	if is_instance_valid(rush_rail_ring):
		rush_rail_ring.queue_redraw()
		var rush_ready: bool = game.rush_charge >= game.RUSH_GOAL and game.fever <= 0.0
		rush_rail_lbl.text = "2× GO!" if rush_ready else ("%d/%d" % [game.rush_charge, game.RUSH_GOAL])
		rush_rail_dot.visible = rush_ready
	if is_instance_valid(promo_rail_lbl):
		promo_rail_lbl.text = "Promo" if game.promo_wait <= 0.0 else ("%ds" % ceili(game.promo_wait))
		promo_rail_btn.modulate.a = 1.0 if game.promo_wait <= 0.0 else 0.72
	update_event_pill()
	reveal_features()
	var fever_back: Control = fever.get_parent()
	fever_back.visible = game.fever > 0
	fever_back.queue_redraw()
	fever.text = "2× FEVER %ds" % ceili(game.fever)
	update_dock_dots()
	for check in checks:
		if is_instance_valid(check.button): check.button.disabled = check.test.call()

func update_dock_dots() -> void:
	if dock_dots.size() < 5: return
	# Progressive disclosure: keep Day-1 shift focused on serving first 3 shoppers before lighting up secondary dots
	var past_onboarding: bool = game.data.story_step >= 1
	# 0: Decor affordable
	var can_decor := false
	for i in game.DECOR.size():
		if game.decor_block(i) == "" and game.data.coins >= game.DECOR[i][1]:
			can_decor = true
			break
	dock_dots[0].visible = can_decor and past_onboarding
	# 1: Staff hire/train affordable
	var can_staff := false
	for i in game.STAFF.size():
		if game.room_open(game.STAFF[i][3]) and game.data.staff[i] < 3 and game.data.coins >= game.staff_cost(i):
			can_staff = true
			break
	dock_dots[1].visible = can_staff and past_onboarding
	# 2: Book (Menu upgrade affordable or Regular Side-Quest ready to claim)
	var can_menu: bool = game.side_quests.any_ready()
	for item: Dictionary in game.menu.ITEMS:
		if game.menu.can_upgrade(item.id):
			can_menu = true
			break
	dock_dots[2].visible = can_menu and past_onboarding
	# 3: R&D free crate available + board space
	dock_dots[3].visible = game.data.crates > 0 and game.data.board.has("") and past_onboarding
	# 4: Clipboard unsettled tab due/notice today
	var today: int = int(Time.get_date_dict_from_system().day)
	var due_today := false
	for tab: Dictionary in game.data.expenses:
		if not tab.settled and (tab.day == today or tab.notice == today):
			due_today = true
			break
	dock_dots[4].visible = due_today and past_onboarding

func show_room_tip(index: int) -> void:
	if tip_tween: tip_tween.kill()
	var back: Panel = tip.get_parent()
	back.modulate.a = 1
	tip.text = [
		"Pinch to explore  ·  Tap Mochi to say hello",
		"Tap coin bubbles to scan  ·  Tap low shelves to refill",
		"Seated guests leave tips as they eat",
		"Tap a golden crate to collect a free R&D token"
	][index]
	# Keep the first-shift scan cue visible until the first shopper is actually served
	if index == 1 and game.data.customers_served == 0:
		return
	tip_tween = create_tween()
	tip_tween.tween_interval(5.0)
	tip_tween.tween_property(back, "modulate:a", 0.0, 0.5)

func digits(n: int) -> String:
	var out := str(n)
	var i := out.length() - 3
	while i > 0:
		out = out.insert(i, ",")
		i -= 3
	return out

func is_overlay_open() -> bool:
	return is_instance_valid(curtain) or is_instance_valid(sub) or is_instance_valid(dialogue_shade)

func dismiss() -> bool:
	if is_instance_valid(dialogue_shade):
		finish_dialogue()
		return true
	if resume_modal:
		close_welcome()
		return true
	if is_instance_valid(sub):
		dismiss_sub()
		return true
	if is_instance_valid(curtain):
		close_page()
		return true
	return false

func shade(alpha: float, callback: Callable) -> ColorRect:
	var dim := ColorRect.new()
	dim.color = Color(ink, alpha)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			callback.call()
	)
	return dim

func tap_quest() -> void:
	if game.tutorial.is_active() and not game.tutorial.allows_action("claim"):
		game.tutorial.guide_current_step()
		return
	if game.story.complete():
		var sq: Dictionary = game.side_quests.next_active()
		if not sq.is_empty() and game.side_quests.is_ready(sq):
			game.side_quests.claim(str(sq.id))
		elif not sq.is_empty():
			book_tab = 2
			open_page(5)
		elif game.side_quests.post_gold_ready():
			game.side_quests.claim_post_gold()
		elif game.side_quests.post_gold_unlocked():
			book_tab = 2
			open_page(5)
		else:
			story_journal()
	elif game.story.ready(): game.story.claim()
	else: game.story.guide()

func update_quest() -> void:
	var chapter: int = game.story.chapter()
	var step: int = game.data.story_step
	var complete: bool = game.story.complete()
	var ready: bool = game.story.ready()
	if complete:
		var sq: Dictionary = game.side_quests.next_active()
		if not sq.is_empty():
			var sq_ready: bool = game.side_quests.is_ready(sq)
			ready = sq_ready
			quest_meta.text = "REGULAR REQUEST  ·  %s" % str(sq.regular).to_upper()
			quest_text.text = "%s (%d/%d)" % [str(sq.title), game.side_quests.progress(sq), int(sq.goal)]
			quest_badge.text = "CLAIM +%d C" % int(sq.coins) if sq_ready else "Requests  ›"
		elif game.side_quests.post_gold_unlocked():
			var order: Dictionary = game.side_quests.post_gold_order()
			ready = game.side_quests.post_gold_ready()
			quest_meta.text = str(order.regular).to_upper()
			quest_text.text = "%s (%d/%d)" % [str(order.title), game.side_quests.post_gold_progress(), int(order.goal)]
			quest_badge.text = "CLAIM +%d C" % int(order.coins) if ready else "Requests  ›"
		else:
			quest_meta.text = "STORY & REQUESTS COMPLETE"
			quest_text.text = game.story.caption()
			quest_badge.text = "Journal  ›"
	else:
		quest_meta.text = "CH. %d  /  %s" % [chapter + 1, game.story.CHAPTERS[chapter]]
		quest_text.text = game.story.caption()
		quest_badge.text = "CLAIM +%d C" % game.story.QUESTS[step][1] if ready else "Guide  ›"
	quest.tooltip_text = "%s  ·  %s" % [quest_text.text, quest_badge.text]
	# Leave the Backroom return tag tappable beside the memo.
	var inset := 188.0 if game.current_room == 3 else 0.0
	if ready != quest_ready or quest.position.x != 34.0 + inset:
		quest.position.x = 34.0 + inset
		quest.size.x = 972.0 - inset
		quest_skin.size = quest.size
		quest.pivot_offset = quest.size * 0.5
		quest_stamp.position.x = quest.size.x - 322.0
		style_quest(ready)
		var available := quest_badge.position.x - quest_text.position.x - 8.0
		quest_text.size.x = available
		quest_meta.size.x = available
	quest_text.label_settings.font_size = 27 if inset > 0 else 33

func story_journal(focus_reset := false) -> void:
	game.cancel_gesture()
	var complete: bool = game.story.complete()
	var reset_y := 856 if complete else 745
	var card := dialog("Story Journal", reset_y + 152)
	S.label(card, game.story.TITLE, Rect2(36, 103, 871, 63), 43, ink)
	S.label(card, "%d/10 quests claimed  ·  %s XP" % [game.data.story_step, digits(game.data.story_xp)],
		Rect2(37, 174, 870, 48), 28, muted)
	for i in game.story.CHAPTERS.size():
		var unlocked: bool = i <= game.story.chapter()
		var entry := panel(card, Rect2(35, 240 + i * 122, 882, 108), tile, 22)
		S.label(entry, "CHAPTER %d" % (i + 1), Rect2(20, 6, 600, 39), 23, muted)
		S.label(entry, game.story.CHAPTERS[i], Rect2(20, 42, 609, 56), 35, ink)
		var replay := button(entry, "Replay" if unlocked else "Locked", Rect2(655, 14, 207, 80), mint,
			game.story.play.bind(i), 28)
		replay.disabled = not unlocked
	if complete:
		button(card, "Replay epilogue", Rect2(35, 745, 882, 90), gold, game.story.play.bind(4), 29)
	var reset := reset_button(card, Rect2(35, reset_y, 882, 128), true)
	if focus_reset: reset.grab_focus()

func reset_button(parent: Node, rect: Rect2, from_story: bool) -> Button:
	var fill := coral.lerp(game.theme_pack.color("accent_coral"), 0.40)
	var opener := button(parent, "Reset Save (Dev)", rect, fill, Callable(), 34)
	opener.pressed.connect(confirm_reset.bind(opener, from_story))
	return opener

func confirm_reset(opener: Button, from_story: bool) -> void:
	var card := dialog("Restart from Day 1?", 440, false)
	description(card, "This permanently deletes this shop's progress and custom Clipboard tabs. The Prologue will start again.", 103, 886, 104, 31)
	var error := description(card, "", 218, 886, 45, 27)
	reset_confirm_cancel = func():
		if from_story:
			story_journal(true)
		else:
			close_sub()
			if is_instance_valid(opener): opener.grab_focus()
	var cancel := button(card, "Cancel", Rect2(35, 282, 293, 128), tile, dismiss_sub, 34)
	var fill := gold.lerp(game.theme_pack.color("accent_gold"), 0.28)
	var restart := button(card, "Restart from Day 1", Rect2(354, 282, 563, 128), fill, func():
		if not game.reset_save(): error.text = "Could not delete the save. Try again or cancel."
	, 34)
	for pair in [[cancel, restart], [restart, cancel]]:
		var target: NodePath = pair[1].get_path()
		pair[0].focus_next = target
		pair[0].focus_previous = target
		pair[0].focus_neighbor_left = target
		pair[0].focus_neighbor_right = target
		pair[0].focus_neighbor_top = target
		pair[0].focus_neighbor_bottom = target
	cancel.grab_focus()

func show_dialogue(heading: String, lines: Array, done: Callable) -> void:
	close_sub()
	game.cancel_gesture()
	dialogue_lines = lines
	dialogue_done = done
	dialogue_index = 0
	dialogue_shade = shade(0.31, func(): pass)
	dialogue_card = frame_card(dialogue_shade, Rect2(0, 0, 988, 423), 44)
	dialogue_card.mouse_filter = Control.MOUSE_FILTER_STOP
	header_band(dialogue_card, 62.0, page_tints[1], 31.0, 11.0)
	S.inked(S.label(dialogue_card, heading, Rect2(36, 16, 916, 56), 25, ink), 25, ink.lerp(wood_lo, 0.25), 0.65)
	well(dialogue_card, Rect2(28, 92, 215, 296), 30)
	dialogue_portrait = S.icon(dialogue_card, null, Rect2(40, 104, 191, 264))
	dialogue_speaker = S.label(dialogue_card, "", Rect2(269, 90, 678, 60), 40, ink)
	S.inked(dialogue_speaker, 40, ink, 0.8)
	dialogue_body = S.label(dialogue_card, "", Rect2(269, 159, 677, 148), 32, ink)
	dialogue_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_body.max_lines_visible = 3
	dialogue_next = button(dialogue_card, "", Rect2(656, 319, 291, 85), mint, advance_dialogue, 32)
	var skip := button(dialogue_card, "Skip", Rect2(271, 319, 127, 85), tile, finish_dialogue, 25)
	skip.visible = lines.size() > 1
	if game.tutorial.is_active():
		button(dialogue_card, "Skip Tutorial", Rect2(414, 319, 225, 85), tile, game.tutorial.skip_tutorial, 24)
	layout()
	render_dialogue()

func render_dialogue() -> void:
	var line: Array = dialogue_lines[dialogue_index]
	dialogue_speaker.text = line[0]
	dialogue_body.text = line[1]
	dialogue_portrait.texture = game.theme_pack.texture(game.story.PORTRAITS[line[0]])
	dialogue_next.text = "Next  ›" if dialogue_index + 1 < dialogue_lines.size() else "Continue"

func advance_dialogue() -> void:
	dialogue_index += 1
	if dialogue_index >= dialogue_lines.size(): finish_dialogue()
	else: render_dialogue()

func finish_dialogue() -> void:
	if not is_instance_valid(dialogue_shade): return
	remove_child(dialogue_shade)
	dialogue_shade.queue_free()
	dialogue_shade = null
	dialogue_card = null
	dialogue_done.call()

func welcome_back() -> void:
	var card := dialog("Welcome Back!", 505)
	resume_modal = true
	card.get_children().filter(func(n): return n is Button)[0].hide()
	S.icon(card, game.theme_pack.texture("ui/coin_icon.png"), Rect2(39, 116, 131, 131))
	var seconds: int = game.data.offline_seconds
	var away := "%dh %02dm" % [floori(seconds / 3600.0), floori(seconds / 60.0) % 60]
	S.label(card, "+%s C while you were away" % digits(game.data.offline_coins), Rect2(189, 123, 721, 76), 39, ink)
	S.label(card, "%s of idle earnings  ·  8-hour cap" % away, Rect2(190, 198, 721, 55), 29, muted)
	description(card, "Your Facility and Service ratings kept the mart earning. The coins are already in your wallet.", 262, 860, 101, 29)
	button(card, "Back to the mart", Rect2(35, 386, 880, 86), mint, close_welcome, 31)

func close_welcome() -> void:
	resume_modal = false
	close_sub()
	game.acknowledge_offline()

func open_page(index: int, note := "") -> void:
	if not is_hud_visible(PAGE_FEATURES[index]):
		game.tutorial.request_intro(PAGE_FEATURES[index])
		return
	if game.tutorial.is_active() and index != 4 and not (index == 0 and game.tutorial.allows_action("decor")): return
	close_page()
	if index == 0: game.tutorial.on_game_event("decor")
	game.cancel_gesture()
	page = index
	game.merge_selection = -1
	curtain = shade(0.50, close_page)
	pane = frame_card(curtain, Rect2(0, 0, 1040, 1328), 44)
	pane.mouse_filter = Control.MOUSE_FILTER_STOP
	header_band(pane, 142.0, page_tints[index], 31.0)
	S.inked(S.label(pane, KICKERS[index], Rect2(42, 22, 759, 44), 23, ink), 23, ink.lerp(wood_lo, 0.20), 0.7)
	S.outlined(S.label(pane, HEADERS[index], Rect2(40, 60, 790, 84), 52, cream), 52, cream, bark, 10, 0.8)
	button(pane, "Close", Rect2(852, 46, 152, 82), coral.lerp(a_coral, 0.30), close_page, 27)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var from_y := 182
	if not note.is_empty():
		S.inked(S.label(pane, note, Rect2(42, 172, 932, 58), 30, ink), 30, ink, 0.6)
		from_y = 236
	var bottom := 1140 if page == 4 else 1291
	S.place(pane, scroll, Rect2(34, from_y, 972, bottom - from_y))
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 13)
	scroll.add_child(list)
	if page == 4:
		reset_button(pane, Rect2(35, 1165, 970, 128), false)
	layout()
	rebuild()

func close_page() -> void:
	if page == 0 and not game.data.decor[0] and game.tutorial.is_active() and game.data.ftue_step == "buy_chiller":
		game.tutorial.advance_to("open_decor")
	close_sub()
	if is_instance_valid(curtain):
		remove_child(curtain)
		curtain.queue_free()
	curtain = null
	pane = null
	page = -1
	checks.clear()

func refresh_page() -> void:
	if page < 0 or refresh_pending: return
	refresh_pending = true
	rebuild.call_deferred()

func rebuild() -> void:
	refresh_pending = false
	if page < 0: return
	var y := scroll.scroll_vertical
	checks.clear()
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	match page:
		0: decor_page()
		1: staff_page()
		2: research_page()
		3: clipboard_page()
		4: theme_page()
		5: book_page()
		6: gacha_page()
	update_live()
	scroll.set_deferred("scroll_vertical", y)

func row(height: int) -> Panel:
	var item := Panel.new()
	var paper := S.flat(tile, 22.0, edge.lerp(wood, 0.34), 3)
	paper.border_width_bottom = 6
	item.add_theme_stylebox_override("panel", paper)
	item.custom_minimum_size.y = height
	item.mouse_filter = Control.MOUSE_FILTER_PASS
	list.add_child(item)
	return item

func description(card: Node, body: String, y: int, width := 915, height := 56, font := 27) -> Label:
	var label := S.label(card, body, Rect2(22, y, width, height), font, muted)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func decor_page() -> void:
	for i in game.DECOR.size():
		if game.tutorial.is_active() and i != 0: continue
		if game.DECOR[i][3] >= 2 and not is_hud_visible(game.tutorial.ROOMS[game.DECOR[i][3]]): continue
		var entry: Array = game.DECOR[i]
		var card := row(128)
		var block: String = game.decor_block(i)
		S.label(card, entry[0], Rect2(22, 6, 668, 54), 33, ink)
		description(card, block if block != "" else game.ROOM_NAMES[entry[3]] + "  ·  " + entry[2], 58, 680)
		var buy := button(card, "Owned" if game.data.decor[i] else "%s C" % digits(entry[1]), Rect2(721, 24, 205, 81), mint, game.buy_decor.bind(i), 28)
		if i == 0: chiller_buy = buy
		checks.append({"button": buy, "test": func(): return game.decor_block(i) != "" or game.data.coins < entry[1]})

func staff_page() -> void:
	var boosts := ["Auto-scan -0.9s", "Tips +12 C", "Shelf +2 cap", "Faster arrivals"]
	for i in game.STAFF.size():
		if not is_hud_visible(game.tutorial.ROOMS[game.STAFF[i][3]]): continue
		var entry: Array = game.STAFF[i]
		var card := row(174)
		var level: int = game.data.staff[i]
		var cost: int = game.staff_cost(i)
		S.label(card, entry[0], Rect2(22, 6, 460, 48), 33, ink)
		# Next stat boost chip
		var boost_chip := panel(card, Rect2(476, 12, 210, 38), mint, 16)
		var bl := S.label(boost_chip, boosts[i], Rect2(0, 0, 210, 38), 19, ink)
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var status := "%s  ·  %s" % [game.ROOM_NAMES[entry[3]], ("Not hired" if level == 0 else "Lv %d / 3" % level)]
		if not game.room_open(entry[3]): status = "Unlock %s first" % game.ROOM_NAMES[entry[3]]
		S.label(card, status, Rect2(24, 54, 420, 34), 22, ink)
		# Visual level bar
		var bar_bg := panel(card, Rect2(24, 92, 340, 16), deep, 8)
		if level > 0:
			panel(bar_bg, Rect2(0, 0, roundi(340.0 * float(level) / 3.0), 16), Color("#00C48C"), 8)
		description(card, entry[2], 116, 665, 50, 22)
		var caption := "Max level" if level == 3 else "%s  %s C" % ["Hire" if level == 0 else "Train", digits(cost)]
		var buy := button(card, caption, Rect2(703, 40, 225, 93), mint, game.buy_staff.bind(i), 26)
		checks.append({"button": buy, "test": func(): return not game.room_open(entry[3]) or level == 3 or game.data.coins < cost})

func research_page() -> void:
	var tools := row(143)
	var crate := button(tools, "", Rect2(20, 14, 113, 112), deep, game.open_crate)
	S.icon(crate, game.theme_pack.texture("ui/token_crate.png"), Rect2(4, 4, 105, 105))
	crate.tooltip_text = "Open crate"
	S.label(tools, "Crate generator", Rect2(155, 12, 510, 49), 34, ink)
	var hint := "%d free  /  15 C after" % game.data.crates if game.data.crates > 0 else "15 C per crate"
	if not game.data.board.has(""): hint = "Board full  /  merge a matching pair"
	S.label(tools, "Open a crate, then tap two matching ingredients.", Rect2(155, 72, 767, 52), 26, muted)
	var open := button(tools, hint if game.data.board.has("") else "Board full", Rect2(635, 14, 291, 55), mint, game.open_crate, 23)
	for button in [crate, open]:
		checks.append({"button": button, "test": func(): return not game.data.board.has("") or game.data.crates == 0 and game.data.coins < 15})
	var grid := row(543)
	for i in 12:
		var key: String = game.data.board[i]
		var pos := Vector2(19 + (i % 4) * 231, 14 + floori(i / 4.0) * 175)
		var b := button(grid, "", Rect2(pos, Vector2(220, 164)), mint if i == game.merge_selection else deep, game.pick_ingredient.bind(i))
		b.disabled = key.is_empty()
		if key.is_empty():
			var empty := S.label(b, "·", Rect2(0, 0, 220, 164), 54, muted)
			empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		else:
			S.icon(b, game.theme_pack.texture("ui/tokens/token_" + key + ".png"), Rect2(53, 3, 114, 114))
			var title := S.label(b, key.capitalize(), Rect2(0, 115, 220, 43), 24, ink)
			title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.tooltip_text = "Tap a second %s to merge" % key
	var book := row(315)
	S.label(book, "RECIPE BOOK  /  %d OF 4" % game.data.recipes.size(), Rect2(22, 7, 896, 55), 28, ink)
	for i in game.RECIPE_BOOK.size():
		var recipe: Array = game.RECIPE_BOOK[i]
		var parts: Array[String] = []
		for part: String in recipe[1]:
			parts.append(("✓ " if int(game.data.parts.get(part, 0)) > 0 else "") + part.capitalize())
		var suffix := "Discovered" if recipe[0] in game.data.recipes else " + ".join(parts)
		var left := Rect2(22, 61 + 59 * i, 383, 53)
		S.label(book, recipe[0], left, 29, ink)
		var line_label := S.label(book, suffix, Rect2(404, left.position.y, 518, 53), 27, ink)
		line_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func clipboard_page() -> void:
	var actions := row(110)
	button(actions, "+ Add Tab", Rect2(14, 15, 240, 79), mint, add_tab, 26)
	var alert := button(actions, "Preview alert", Rect2(268, 15, 310, 79), deep, preview_next, 25)
	alert.disabled = game.data.expenses.is_empty()
	var ics_btn := button(actions, "iPhone Alerts (.ics)", Rect2(592, 15, 336, 79), gold, func(): game.export_calendar(), 24)
	ics_btn.disabled = game.data.expenses.is_empty()
	var privacy := row(104)
	var named: bool = game.data.ics_include_details
	S.label(privacy, "Include tab names in .ics", Rect2(24, 12, 640, 42), 29, ink)
	S.label(privacy, "Alerts show tab names and amounts" if named else "Alerts only say “Store Check-In #”", Rect2(24, 54, 640, 36), 22, muted)
	button(privacy, "ON" if named else "OFF", Rect2(720, 18, 205, 68), mint if named else tile, func():
		game.data.ics_include_details = not game.data.ics_include_details
		game.commit("restock", true)
	, 26)
	if game.data.expenses.is_empty():
		description(row(120), "No tabs yet. Add a tab to track a monthly due date.", 22, 896, 71, 28)
	var ordered: Array = game.data.expenses.duplicate()
	ordered.sort_custom(func(a, b): return a.day < b.day)
	for tab: Dictionary in ordered:
		var card := row(111)
		var name_button := button(card, tab.title, Rect2(13, 7, 682, 56), tile, detail.bind(tab), 29)
		name_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		S.label(card, schedule(tab), Rect2(28, 61, 676, 43), 25, ink)
		var settle_button := button(card, "Settled" if tab.settled else "SETTLE", Rect2(720, 16, 205, 79), gold, game.settle.bind(tab), 26)
		settle_button.disabled = tab.settled

func schedule(tab: Dictionary) -> String:
	return "%s C  ·  Monthly day %d%s" % [digits(tab.amount), tab.day, "  ·  Notice day %d" % tab.notice if tab.notice != tab.day else ""]

func dialog(title: String, height: int, show_close := true) -> Panel:
	close_sub()
	sub = shade(0.66, func():
		if not resume_modal: dismiss_sub()
	)
	sub_card = frame_card(sub, Rect2(0, 0, 952, height), 42)
	sub_card.mouse_filter = Control.MOUSE_FILTER_STOP
	header_band(sub_card, 78.0, page_tints[5], 29.0, 9.0)
	S.outlined(S.label(sub_card, title, Rect2(36, 14, 720, 76), 37, cream), 37, cream, bark, 8, 0.8)
	if show_close:
		button(sub_card, "Close", Rect2(784, 20, 138, 64), coral.lerp(a_coral, 0.30), close_sub, 25)
	layout()
	return sub_card

func dismiss_sub() -> void:
	if reset_confirm_cancel.is_valid(): reset_confirm_cancel.call()
	else: close_sub()

func close_sub() -> void:
	reset_confirm_cancel = Callable()
	editing_tab = false
	delivery_modal_open = false
	delivery_timer_label = null
	keyboard_height = 0
	if is_instance_valid(sub):
		remove_child(sub)
		sub.queue_free()
	sub = null
	sub_card = null

func detail(tab: Dictionary) -> void:
	var card := dialog("Store tab", 666)
	S.label(card, tab.title, Rect2(34, 111, 885, 65), 40, ink)
	S.label(card, schedule(tab), Rect2(36, 177, 880, 58), 31, ink)
	var hidden := description(card, "Manager note concealed", 244, 867, 90, 29)
	var hold := button(card, "Hold to peek", Rect2(34, 345, 883, 79), deep, Callable(), 28)
	var reveal := func(): hidden.text = tab.note if not tab.note.is_empty() else "No private note."
	var conceal := func(): hidden.text = "Manager note concealed"
	hold.button_down.connect(reveal)
	hold.button_up.connect(conceal)
	hold.mouse_exited.connect(conceal)
	hold.focus_exited.connect(conceal)
	var win := get_window()
	win.focus_exited.connect(conceal)
	card.tree_exiting.connect(func():
		if win.focus_exited.is_connected(conceal): win.focus_exited.disconnect(conceal)
	)
	button(card, "Preview alert", Rect2(34, 449, 282, 85), tile, preview.bind(tab), 26)
	button(card, "iPhone (.ics)", Rect2(330, 449, 282, 85), deep, func(): game.export_calendar([tab]), 26)
	var b := button(card, "Settled" if tab.settled else "SETTLE", Rect2(626, 449, 291, 85), gold, func():
		close_sub()
		game.settle(tab)
	, 27)
	b.disabled = tab.settled
	button(card, "Edit", Rect2(34, 550, 430, 85), mint, tab_form.bind(tab), 29)
	button(card, "Delete", Rect2(482, 550, 435, 85), coral, delete_tab.bind(tab), 29)

func delete_tab(tab: Dictionary) -> void:
	var card := dialog("Delete this tab?", 340)
	description(card, tab.title, 108, 884, 55, 32)
	description(card, "This removes the monthly reminder and private note.", 166, 884, 52, 27)
	button(card, "Keep tab", Rect2(34, 233, 430, 81), tile, detail.bind(tab), 28)
	button(card, "Delete tab", Rect2(482, 233, 435, 81), coral, func():
		var tabs: Array = game.data.expenses
		for i in tabs.size():
			if is_same(tabs[i], tab):
				tabs.remove_at(i)
				break
		close_sub()
		game.notice_stamp = ""
		game.commit("restock", true)
	, 28)

func field(card: Panel, prompt: String, y: int, limit: int) -> LineEdit:
	var f := LineEdit.new()
	f.placeholder_text = prompt
	f.max_length = limit
	f.add_theme_font_size_override("font_size", 31)
	var slot := S.flat(surface.lerp(edge, 0.50), 18.0, edge.lerp(wood_lo, 0.45), 3)
	slot.border_width_top = 6
	slot.content_margin_left = 20
	slot.content_margin_right = 20
	f.add_theme_stylebox_override("normal", slot)
	var lit: StyleBoxFlat = slot.duplicate()
	lit.border_color = a_mint.darkened(0.12)
	f.add_theme_stylebox_override("focus", lit)
	S.place(card, f, Rect2(34, y, 883, 79))
	return f

func add_tab() -> void:
	tab_form()

func tab_form(tab := {}) -> void:
	var editing := not tab.is_empty()
	var card := dialog("Edit store tab" if editing else "Add store tab", 816)
	editing_tab = true
	S.label(card, "Tab title", Rect2(36, 99, 880, 38), 25, muted)
	S.label(card, "Amount in coins", Rect2(36, 225, 880, 38), 25, muted)
	S.label(card, "Monthly due day", Rect2(36, 351, 880, 38), 25, muted)
	S.label(card, "Private manager note", Rect2(36, 477, 880, 38), 25, muted)
	var tab_name := field(card, "Window Display Supplies", 140, 52)
	var amount := field(card, "Positive amount", 266, 8)
	var day := field(card, "1–31 (short months use the last day)", 392, 2)
	var note := field(card, "Optional · never included in alerts", 518, 120)
	amount.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	day.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	note.secret = true
	if editing:
		tab_name.text = tab.title
		amount.text = str(tab.amount)
		day.text = str(tab.day)
		note.text = tab.note
	var error := S.label(card, "", Rect2(35, 610, 878, 62), 26, ink)
	button(card, "Save tab", Rect2(34, 691, 883, 88), mint, func():
		var name_text := tab_name.text.strip_edges()
		var due_day := day.text.to_int()
		if name_text.is_empty() or not amount.text.is_valid_int() or amount.text.to_int() < 1 or not day.text.is_valid_int() or due_day not in range(1, 32):
			error.text = "Enter a name, a positive amount and a day from 1 to 31."
			return
		if editing:
			if tab.day != due_day: tab.notice = due_day
			tab.title = name_text
			tab.amount = amount.text.to_int()
			tab.day = due_day
			tab.note = note.text.strip_edges()
			detail(tab)
		else:
			game.data.expenses.append(game.data.make_tab(name_text, amount.text.to_int(), due_day, note.text.strip_edges()))
			close_sub()
		game.notice_stamp = ""
		game.commit("restock", true)
	, 31)

func preview_next() -> void:
	var next: Dictionary = game.upcoming()
	if game.data.expenses.is_empty(): return
	if next.is_empty(): next = game.data.expenses[0]
	preview(next)

func preview(tab: Dictionary) -> void:
	var card := dialog("Lock-screen preview", 679)
	var sample := panel(card, Rect2(64, 117, 824, 488), mint, 57)
	var clock := S.label(sample, "11:47", Rect2(0, 55, 824, 132), 110, ink)
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var notice_day: int = tab.notice if tab.notice != tab.day else tab.day
	var sample_date := S.label(sample, "MONTHLY  /  DAY %02d" % notice_day, Rect2(0, 176, 824, 57), 34, ink)
	sample_date.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var notification := panel(sample, Rect2(34, 276, 754, 166), surface, 32)
	S.icon(notification, game.theme_pack.texture("ui/clipboard_icon.png"), Rect2(24, 48, 66, 66))
	S.label(notification, "RUSH MART 24/7  ·  STORE REMINDER", Rect2(107, 12, 618, 46), 22, ink)
	# Mirror what the exported .ics alert will really say for the current privacy setting.
	var named: bool = game.data.ics_include_details
	var position_in_list: int = game.data.expenses.find(tab)
	var headline: String = tab.title if named else "Store Check-In #%02d" % game.Calendar.check_in_number(tab, maxi(0, position_in_list))
	var detail_line: String = "%s C  ·  Monthly due day %d" % [digits(tab.amount), tab.day] if named else game.Calendar.DISCREET_DESCRIPTION
	S.label(notification, headline, Rect2(107, 56, 618, 52), 32, ink)
	S.label(notification, detail_line, Rect2(107, 108, 618, 47), 25, ink)
	S.label(card, "Preview only  ·  Private notes never appear here", Rect2(76, 615, 798, 48), 23, ink)

func clear_toast() -> void:
	toast_priority_active = false
	if toast_anim: toast_anim.kill()
	if is_instance_valid(toast_card):
		remove_child(toast_card)
		toast_card.queue_free()
	toast_card = null

func toast(title: String, body: String, priority := false) -> void:
	if toast_priority_active and not priority and is_instance_valid(toast_card):
		return
	clear_toast()
	toast_priority_active = priority
	var upper := title.to_upper()
	var is_gold := upper.contains("NEW REGULAR") or upper.contains("MEMENTO") or upper.contains("FEVER") or upper.contains("RUSH") or upper.contains("DAILY") or upper.contains("DELIVERY")
	var is_mint := upper.contains("QUEST") or upper.contains("RECIPE") or upper.contains("FIXTURE") or upper.contains("CREW") or upper.contains("TRAINING")
	var accent := a_gold.lerp(surface, 0.14) if is_gold else (a_mint.lerp(surface, 0.24) if is_mint else a_gold.lerp(surface, 0.34))
	var card_fill := surface.lerp(a_gold, 0.12) if is_gold else (surface.lerp(a_mint, 0.10) if is_mint else surface)

	toast_card = Panel.new()
	toast_card.mouse_filter = Control.MOUSE_FILTER_STOP
	toast_card.size = Vector2(680, 178)
	toast_card.add_theme_stylebox_override("panel", oak_frame(card_fill, 40.0, 9.0, 7.0))
	toast_card.z_index = 40
	toast_card.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed:
			clear_toast()
	)
	add_child(toast_card)

	# Twinkles around the celebration banner.
	var sparkles := Control.new()
	sparkles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(toast_card, sparkles, Rect2(-24, -24, 728, 226))
	sparkles.draw.connect(func():
		var star_col: Color = (a_gold if is_gold else a_mint).lerp(Color.WHITE, 0.55)
		for pt: Array in [[Vector2(688, 34), 17.0], [Vector2(700, 80), 10.0], [Vector2(672, 196), 13.0], [Vector2(34, 198), 11.0]]:
			S.sparkle(sparkles, pt[0], pt[1], star_col, bark, 2.4)
	)

	# Ribbon header sized to its title, riding the top rim of the card.
	var title_size := 33
	var title_width: float = S.font(0.75).get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
	if title_width > 488.0:
		title_size = maxi(24, floori(33.0 * 488.0 / title_width))
		title_width = S.font(0.75).get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
	var ribbon_width := clampf(title_width + 100.0, 300.0, 588.0)
	var ribbon := Control.new()
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(toast_card, ribbon, Rect2(maxf(54.0, (toast_card.size.x - ribbon_width) * 0.5 + 20.0), -24, ribbon_width, 70))
	ribbon.draw.connect(func():
		for side: float in [0.0, 1.0]:
			var x := lerpf(4.0, ribbon_width - 4.0, side)
			var out := -1.0 if side == 0.0 else 1.0
			var tail_shape := PackedVector2Array([
				Vector2(x - out * 22.0, 14), Vector2(x + out * 16.0, 14), Vector2(x + out * 5.0, 38),
				Vector2(x + out * 16.0, 62), Vector2(x - out * 22.0, 62)
			])
			S.shape(ribbon, tail_shape, accent.darkened(0.26), bark, 3.0)
		ribbon.draw_style_box(S.cushion(accent, 16.0, bark, 6.0, 0.36, 0.0, 0.24), Rect2(8, 0, ribbon_width - 16.0, 62))
	)
	toast_header = S.label(ribbon, title, Rect2(24, 2, ribbon_width - 48.0, 52), title_size, cream)
	toast_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_header.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	S.outlined(toast_header, title_size, cream, bark, 8)

	# Enamel medallion popping past the left rim.
	var badge := Control.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(toast_card, badge, Rect2(-12, 26, 128, 128))
	badge.draw.connect(func():
		paint_pin(badge, Vector2(64, 62), 56.0, accent, Callable())
		var mid := Vector2(64, 59)
		if is_gold:
			S.star(badge, mid + Vector2(0, 5), 27.0, accent.darkened(0.34), bark, 3.0)
			S.star(badge, mid + Vector2(0, 1), 27.0, cream, bark, 3.0)
		elif is_mint:
			var tick := PackedVector2Array([mid + Vector2(-17, 1), mid + Vector2(-5, 13), mid + Vector2(18, -13)])
			S.stroke(badge, tick, bark, 15.0)
			S.stroke(badge, tick, Color.WHITE, 9.0)
		else:
			var coin: Texture2D = game.theme_pack.texture("ui/coin_icon.png")
			if coin != null: badge.draw_texture_rect(coin, Rect2(mid - Vector2(34, 34), Vector2(68, 68)), false)
		S.crescent(badge, mid, 39.0, 0.32, -PI * 0.90, -PI * 0.30)
	)

	toast_body = S.label(toast_card, body, Rect2(126, 48, 536, 108), 25, ink)
	S.inked(toast_body, 25, ink.lerp(wood_lo, 0.18), 0.5)
	toast_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_body.max_lines_visible = 3
	toast_body.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	layout()

	# Springy entrance in the gap between the two pin rails and below the currency row,
	# so the coin roll-up stays in view and no HUD button is covered while it holds.
	toast_card.pivot_offset = toast_card.size * 0.5
	toast_card.scale = Vector2(0.72, 0.72)
	badge.pivot_offset = badge.size * 0.5
	badge.scale = Vector2(0.5, 0.5)
	var target_y := room_sign.get_global_rect().end.y + 72.0
	# It drops in from just above its resting place, never across the currency header.
	toast_card.position.y = target_y - 20.0
	toast_card.modulate.a = 0.0
	toast_anim = create_tween()
	toast_anim.set_parallel(true)
	toast_anim.tween_property(toast_card, "modulate:a", 1.0, 0.14)
	toast_anim.tween_property(toast_card, "position:y", target_y, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	toast_anim.tween_property(toast_card, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	toast_anim.tween_property(badge, "scale", Vector2.ONE, 0.44).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	toast_anim.chain().tween_interval(4.2)
	# chain() must sit on the tweener itself: a following set_parallel(true) would cancel it
	# and start the exit during the hold.
	toast_anim.chain().tween_property(toast_card, "position:y", target_y - 20.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	toast_anim.tween_property(toast_card, "modulate:a", 0.0, 0.32)
	toast_anim.chain().tween_callback(func():
		toast_priority_active = false
		if is_instance_valid(toast_card): toast_card.queue_free()
	)

func replay_guide() -> void:
	close_page()
	show_dialogue("MY FIRST SHIFT", [
		["Mina", "Watch a shopper pick a snack. Tap the coin or the register to check them out."],
		["Mina", "Tap shiny tips on the floor. Tap a low shelf to refill it."],
		["Mina", "Serve three shoppers and claim the memo. Open Decor and buy the Chiller."],
		["Mina", "Claim again, tap Street and pet Mochi. Come back to sell your first soda!"],
		["Mina", "Hire a helper in Staff. Match two buns from R&D crates for Cheese Siopao."]
	], game.offer_offline)

func theme_page() -> void:
	var sound_row := row(104)
	S.label(sound_row, "Cozy Audio & Lo-Fi BGM", Rect2(24, 14, 580, 42), 30, ink)
	S.label(sound_row, "Sound effects & ambient cafe music", Rect2(24, 54, 580, 36), 22, muted)
	button(sound_row, "Sound: ON" if game.data.sound_enabled else "Sound: MUTED", Rect2(660, 18, 270, 68),
		mint if game.data.sound_enabled else tile, func():
			game.toggle_sound()
			refresh_page()
	, 25)
	var light_row := row(104)
	S.label(light_row, "24/7 Store Lighting", Rect2(24, 14, 580, 42), 30, ink)
	S.label(light_row, "Looks only  ·  The ☽ store clock sets Night Owl +15%", Rect2(24, 54, 620, 36), 21, muted)
	button(light_row, game.LIGHTING_MODES[game.data.lighting_mode], Rect2(660, 18, 270, 68),
		gold, game.cycle_lighting_mode, 25)
	var palettes := [
		[mint, gold, coral],
		[Color("#FFAC71"), Color("#EA5455"), Color("#F79824")],
		[Color("#00D6B8"), Color("#29234A"), Color("#FF4D8D")],
		[Color("#C48E65"), Color("#E4B766"), Color("#8EA887")]
	]
	for i in game.theme_pack.CARDS.size():
		var entry: Array = game.theme_pack.CARDS[i]
		var card := row(236)
		var active: bool = game.theme_pack.active_id == entry[0]
		var available: bool = game.theme_pack.available(entry[0])
		var thumbnail := panel(card, Rect2(22, 22, 194, 191), palettes[i][0], 28)
		if i == 0:
			S.icon(thumbnail, Art.texture("res://assets/themes/cozy_mart_topdown/rooms/zone2_main_mart.png"), Rect2(40, 10, 114, 171))
		else:
			for j in 3:
				panel(thumbnail, Rect2(21 + j * 53, 37 + (2 - j) * 17, 46, 96), palettes[i][j], 20)
		S.label(card, entry[1], Rect2(245, 21, 676, 58), 41, ink)
		description(card, entry[2], 87, 659, 55, 27).position.x = 245
		var status := button(card, "Active" if active else ("Use theme" if available else "Coming Soon"),
			Rect2(245, 146, 262, 69), mint if active or available else deep, game.select_theme.bind(entry[0]))
		status.disabled = active or not available
		if active: status.add_theme_stylebox_override("disabled", pillow(mint, 26.0, 4.0))
	var note := row(100)
	S.label(note, "Themes keep your shop progress.", Rect2(23, 12, 480, 75), 25, muted)
	if game.tutorial.is_active():
		button(note, "Skip Tutorial", Rect2(504, 12, 436, 76), mint, game.tutorial.skip_tutorial, 26)
	else:
		button(note, "How to Play / Replay Guide", Rect2(504, 12, 436, 76), mint, replay_guide, 26)

func update_event_pill() -> void:
	if is_instance_valid(daily_rail_btn):
		daily_rail_btn.visible = is_hud_visible("daily") and game.events.daily_ready()
	if not is_instance_valid(event_rail_btn): return
	if game.events.delivery_active:
		event_rail_btn.visible = true
		event_rail_lbl.text = "%ds!" % ceili(game.events.delivery_timer)
	elif game.events.critic_ready:
		event_rail_btn.visible = true
		event_rail_lbl.text = "Critic!"
	else:
		event_rail_btn.visible = false

func tap_event_pill() -> void:
	if game.events.delivery_active:
		open_delivery_modal()
	elif game.events.critic_ready:
		open_critic_modal()
	elif game.events.daily_ready():
		game.events.claim_daily()

func open_delivery_modal() -> void:
	if not game.events.delivery_active: return
	var card := dialog("Scooter Delivery Order", 780)
	delivery_modal_open = true
	delivery_timer_label = S.label(card, "Tap the 3 requested items before the rider leaves! (%ds)" % ceili(game.events.delivery_timer),
		Rect2(34, 98, 884, 52), 27, muted)
	S.label(card, "Reward: +%s C  ·  +1 Golden Ticket" % digits(game.events.delivery_reward_coins),
		Rect2(34, 146, 884, 46), 28, ink)
	# Order slots
	for i in 3:
		var item_id: String = game.events.delivery_items[i]
		var item: Dictionary = game.menu.item_by_id(item_id)
		var done: bool = game.events.delivery_packed[i]
		var slot := panel(card, Rect2(34 + i * 302, 206, 280, 148), mint if done else tile, 24)
		S.icon(slot, game.theme_pack.texture("ui/" + item.icon + ".png"), Rect2(102, 10, 76, 76))
		var lbl := S.label(slot, ("✓ " if done else "") + item.name, Rect2(8, 90, 264, 50), 23, ink)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Menu picker buttons (available items, larger legible 24px labels)
	var choices: Array = game.menu.available_items()
	for i in choices.size():
		var item: Dictionary = choices[i]
		var col: int = i % 4
		var r: int = floori(float(i) / 4.0)
		var b := button(card, "", Rect2(34 + col * 224, 382 + r * 182, 210, 166), deep, func():
			if game.events.pack_delivery_item(item.id) and game.events.delivery_active:
				open_delivery_modal()
		, 24)
		S.icon(b, game.theme_pack.texture("ui/" + item.icon + ".png"), Rect2(68, 10, 74, 74))
		var t := S.label(b, item.name, Rect2(8, 88, 194, 68), 24, ink)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func open_critic_modal() -> void:
	var res: Dictionary = game.events.evaluate_critic_review()
	if res.improved:
		var ceremony := dialog("✦ STORE RATING UP ✦", 610, false)
		var tier := "Neighborhood Favorite" if res.stars < 2 else ("Local Star" if res.stars < 3.5 else "City Landmark")
		var stars := S.label(ceremony, "✦   ★   ✦", Rect2(30, 98, 892, 105), 78, a_gold)
		var rating := S.label(ceremony, "%.1f → %.1f stars" % [res.previous, res.stars], Rect2(30, 205, 892, 94), 62, ink)
		var title := S.label(ceremony, tier, Rect2(30, 300, 892, 72), 42, ink)
		var reward := S.label(ceremony, "+%d C  ·  +1 Golden Ticket" % res.reward, Rect2(30, 378, 892, 64), 34, ink)
		for label in [stars, rating, title, reward]: label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stars.pivot_offset = stars.size / 2
		var tw := stars.create_tween().set_loops()
		tw.tween_property(stars, "scale", Vector2.ONE * 1.16, 0.55)
		tw.tween_property(stars, "scale", Vector2.ONE, 0.55)
		reset_confirm_cancel = show_review.bind(res)
		button(ceremony, "Read the review", Rect2(34, 478, 884, 86), mint, dismiss_sub, 31)
	else: show_review(res)

func show_review(res: Dictionary) -> void:
	var card := dialog("Mystery Food Critic Review!", 580)
	S.icon(card, game.theme_pack.texture("characters/customer_vip.png"), Rect2(44, 114, 170, 230))
	S.label(card, "Store Rating: ★ %.1f / 5.0" % float(res.stars), Rect2(240, 122, 670, 62), 42, ink)
	S.label(card, "+%s C%s" % [digits(int(res.reward)), "  ·  +1 Golden Ticket (New Record!)" if res.improved else ""],
		Rect2(240, 192, 670, 50), 29, ink)
	description(card, "\"%s\"" % str(res.quote), 260, 660, 130, 29).position.x = 240
	button(card, "Awesome!", Rect2(34, 462, 884, 86), mint, close_sub, 31)

func book_page() -> void:
	var tabs := row(96)
	var labels := [
		"Codex (%d/%d)" % [game.codex.discovered_count(), game.codex.REGULARS.size()],
		"Menu (%d★)" % game.menu.total_stars(),
		"Requests (%d/%d)" % [game.side_quests.claimed_count(), game.side_quests.REQUESTS.size()],
		"Charms"
	]
	for i in 4:
		var active := book_tab == i
		var b := button(tabs, labels[i], Rect2(10 + i * 234, 12, 226, 72), mint if active else deep, func():
			book_tab = i
			refresh_page()
		, 21)
		b.disabled = active
		if active: b.add_theme_stylebox_override("disabled", pillow(mint, 26.0, 4.0))
	if book_tab == 0:
		codex_tab()
	elif book_tab == 1:
		menu_tab()
	elif book_tab == 2:
		requests_tab()
	else:
		charms_tab()

func requests_tab() -> void:
	var summary := row(84)
	S.label(summary, "Requests: %d/%d  ·  Checkout coins: %s" % [
		game.side_quests.claimed_count(), game.side_quests.REQUESTS.size(), game.side_quests.summary_text()
	], Rect2(22, 16, 908, 52), 25, ink)
	for req: Dictionary in game.side_quests.REQUESTS:
		var card := row(174)
		var claimed: bool = game.side_quests.is_claimed(str(req.id))
		var prog: int = game.side_quests.progress(req)
		var goal: int = int(req.goal)
		var ready: bool = game.side_quests.is_ready(req)
		var pbox := panel(card, Rect2(18, 22, 114, 128), deep, 22)
		S.icon(pbox, game.theme_pack.texture("characters/" + str(req.sprite) + ".png"), Rect2(12, 10, 90, 108))
		S.label(card, str(req.regular), Rect2(148, 8, 530, 40), 30, ink)
		S.label(card, str(req.title), Rect2(148, 48, 540, 36), 23, muted)
		var bar_bg := panel(card, Rect2(148, 90, 320, 18), deep, 9)
		var pct := clampf(float(prog) / maxf(1.0, float(goal)), 0.0, 1.0)
		if pct > 0.0:
			panel(bar_bg, Rect2(0, 0, roundi(320.0 * pct), 18), Color("#00C48C") if ready or claimed else game.theme_pack.color("accent_gold"), 9)
		S.label(card, "Perk: %s  (+%d C, +%d Tickets)" % [str(req.perk), int(req.coins), int(req.tickets)], Rect2(148, 116, 545, 42), 22, ink)
		var lbl := "Done ✓" if claimed else ("CLAIM!" if ready else "%d/%d" % [prog, goal])
		var btn := button(card, lbl, Rect2(704, 42, 228, 88), gold if ready else tile, game.side_quests.claim.bind(str(req.id)), 26)
		btn.disabled = not ready
	# Renewable Neighborhood Requests: the next objective once all six are claimed.
	var hood := row(174)
	var hood_box := panel(hood, Rect2(18, 22, 114, 128), deep, 22)
	S.icon(hood_box, game.theme_pack.texture("characters/customer_1.png"), Rect2(12, 10, 90, 108))
	if not game.side_quests.post_gold_unlocked():
		S.label(hood, "Neighborhood Requests", Rect2(148, 8, 780, 40), 30, muted)
		description(hood, "Claim all 6 Regular Requests to unlock rotating neighborhood orders with Coin and Golden Ticket rewards.", 52, 770, 96, 23).position.x = 148
		return
	var order: Dictionary = game.side_quests.post_gold_order()
	var done: int = game.side_quests.post_gold_progress()
	var target: int = int(order.goal)
	var order_ready: bool = game.side_quests.post_gold_ready()
	S.label(hood, str(order.regular), Rect2(148, 8, 530, 40), 30, ink)
	S.label(hood, str(order.title), Rect2(148, 48, 540, 36), 23, muted)
	var hood_bar := panel(hood, Rect2(148, 90, 320, 18), deep, 9)
	if done > 0:
		panel(hood_bar, Rect2(0, 0, roundi(320.0 * float(done) / float(target)), 18), Color("#00C48C") if order_ready else game.theme_pack.color("accent_gold"), 9)
	S.label(hood, "Renewable  (+%d C, +%d Golden Ticket)" % [int(order.coins), int(order.tickets)], Rect2(148, 116, 545, 42), 22, ink)
	var claim_btn := button(hood, "CLAIM!" if order_ready else "%d/%d" % [done, target], Rect2(704, 42, 228, 88), gold if order_ready else tile, game.side_quests.claim_post_gold, 26)
	claim_btn.disabled = not order_ready

func codex_tab() -> void:
	var summary := row(84)
	S.label(summary, "Discovered: %d/%d  ·  Mementos: %d  ·  +%d%% Coins" % [
		game.codex.discovered_count(), game.codex.REGULARS.size(),
		game.codex.memento_count(), roundi((game.codex.coin_multiplier() - 1.0) * 100.0)
	], Rect2(22, 16, 908, 52), 26, ink)
	for reg: Dictionary in game.codex.REGULARS:
		var discovered: bool = game.codex.is_discovered(reg.id)
		var visits: int = game.codex.visits(reg.id)
		var has_mem: bool = game.codex.has_memento(reg.id)
		var card := row(154)
		var portrait_box := panel(card, Rect2(18, 17, 118, 120), deep, 22)
		var pic := S.icon(portrait_box, game.theme_pack.texture("characters/" + reg.sprite + ".png"), Rect2(14, 10, 90, 100))
		pic.modulate = reg.tint if discovered else Color(0.18, 0.14, 0.12, 0.92)
		if discovered:
			S.label(card, reg.name, Rect2(154, 10, 560, 48), 32, ink)
			description(card, reg.bio, 54, 580, 52, 23).position.x = 154
			var mem_text := "Memento: %s (%s)" % [reg.memento, game.codex.bonus_text(reg)] if has_mem else "Visits: %d/%d for %s" % [visits, game.codex.MEMENTO_VISITS, reg.memento]
			S.label(card, mem_text, Rect2(154, 106, 760, 40), 23, ink if has_mem else muted)
		else:
			S.label(card, "???  (Undiscovered)", Rect2(154, 14, 620, 48), 32, muted)
			S.label(card, "Unlock Hint: " + reg.hint, Rect2(154, 68, 760, 46), 25, ink)
			S.label(card, "Gift Memento: ???", Rect2(154, 110, 760, 38), 22, muted)

func menu_tab() -> void:
	var summary := row(84)
	S.label(summary, "Total Stars: %d / %d  ·  Recipe Scrolls: %d" % [
		game.menu.total_stars(), game.menu.ITEMS.size() * game.menu.MAX_STARS, game.data.recipe_scrolls
	], Rect2(22, 16, 908, 52), 27, ink)
	for item: Dictionary in game.menu.ITEMS:
		var card := row(164)
		var st: int = game.menu.stars(item.id)
		var cost: int = game.menu.upgrade_cost(item.id)
		var price: int = game.menu.sale_price(item.id)
		var maxed: bool = st >= game.menu.MAX_STARS
		var next_price: int = game.menu.sale_price_at(item.id, st + 1)
		var box_icon := panel(card, Rect2(18, 28, 104, 104), deep, 22)
		S.icon(box_icon, game.theme_pack.texture("ui/" + item.icon + ".png"), Rect2(12, 12, 80, 80))
		S.label(card, "%s  %s" % [item.name, game.menu.stars_text(st)], Rect2(142, 8, 548, 42), 28, ink)
		# Visual star progress bar + Next price boost chip
		var bar_bg := panel(card, Rect2(142, 54, 250, 16), deep, 8)
		panel(bar_bg, Rect2(0, 0, roundi(250.0 * float(st) / float(game.menu.MAX_STARS)), 16), game.theme_pack.color("accent_gold"), 8)
		var boost_txt := "%d C (MAX)" % price if maxed else "%d C → %d C" % [price, next_price]
		var chip := panel(card, Rect2(406, 46, 200, 34), mint if not maxed else tile, 15)
		var cl := S.label(chip, boost_txt, Rect2(0, 0, 200, 34), 20, ink)
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		description(card, item.desc, 92, 540, 52, 22).position.x = 142
		var caption := "MAX 5★" if maxed else ("Upgrade %s C" % digits(cost))
		var up := button(card, caption, Rect2(702, 40, 232, 84), gold if not maxed else tile, game.menu.upgrade.bind(item.id, false), 24)
		checks.append({"button": up, "test": func(): return maxed or game.data.coins < cost})

func charms_tab() -> void:
	var header1 := row(68)
	S.label(header1, "MOCHI THE CAT OUTFITS  (Visible in Street Zone!)", Rect2(22, 12, 900, 46), 26, ink)
	for outfit: Dictionary in game.gacha.OUTFITS:
		var owned: bool = game.gacha.has_outfit(outfit.id)
		var equipped: bool = game.data.equipped_outfit == outfit.id
		var card := row(126)
		S.label(card, "%s  [%s]" % [outfit.name, outfit.rarity], Rect2(22, 10, 650, 48), 30, ink if owned else muted)
		description(card, outfit.desc if owned else "Pull from the In-Store Gachapon Machine!", 60, 660, 54, 24)
		var lbl := "Equipped" if equipped else ("Equip" if owned else "Locked")
		var btn := button(card, lbl, Rect2(710, 24, 220, 78), mint if owned and not equipped else tile, game.gacha.equip_outfit.bind(outfit.id), 26)
		btn.disabled = not owned or equipped
	var header2 := row(68)
	S.label(header2, "PERMANENT LUCKY CHARMS", Rect2(22, 12, 900, 46), 26, ink)
	for charm: Dictionary in game.gacha.CHARMS:
		var owned: bool = game.gacha.has_charm(charm.id)
		var card := row(122)
		S.label(card, "%s  [%s]" % [charm.name, charm.rarity], Rect2(22, 10, 660, 48), 30, ink if owned else muted)
		description(card, charm.desc, 60, 680, 50, 24)
		var tag := S.label(card, "ACTIVE" if owned else "LOCKED", Rect2(740, 36, 180, 48), 26, ink if owned else muted)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func gacha_page() -> void:
	# Daily Check-In banner inside Gacha too for easy access
	var daily_card := row(118)
	var ready: bool = game.events.daily_ready()
	S.label(daily_card, "Daily Check-In Streak: Day %d / 7" % game.data.daily_streak, Rect2(22, 12, 620, 46), 30, ink)
	S.label(daily_card, "Zero Ads! Earn Golden Tickets from Daily Check-In, Deliveries, Story & Clipboard.", Rect2(22, 62, 640, 44), 22, muted)
	var claim_btn := button(daily_card, "Claim Gift" if ready else "Claimed", Rect2(688, 20, 242, 78), mint if ready else tile, game.events.claim_daily, 26)
	claim_btn.disabled = not ready

	# Capsule Machine Card
	var machine := row(376)
	var dome := panel(machine, Rect2(36, 22, 236, 236), gold, 118)
	S.icon(dome, game.theme_pack.texture("props/stray_cat_front.png"), Rect2(44, 44, 148, 148))
	S.label(machine, "RUSH MART GACHAPON", Rect2(304, 22, 620, 52), 38, ink)
	S.label(machine, "Golden Tickets: %d   ·   Coins: %s" % [game.data.tickets, digits(game.data.coins)], Rect2(304, 78, 620, 44), 27, ink)
	S.label(machine, "Pity Counter: Guaranteed Rare+ in %d pull%s!" % [game.gacha.pulls_until_pity(), "s" if game.gacha.pulls_until_pity() > 1 else ""],
		Rect2(304, 126, 620, 44), 25, muted)
	description(machine, "Win Mochi Outfits, Permanent Lucky Charms, Menu Recipe Scrolls, R&D Crates & Jackpots. Duplicates refund Coins + Ticket!",
		174, 614, 86, 23).position.x = 304

	var b1 := button(machine, "1× Pull  (1 Ticket)", Rect2(24, 276, 294, 82), mint, func(): run_gacha_pull(1, false), 25)
	var b2 := button(machine, "1× Pull  (120 C)", Rect2(334, 276, 294, 82), gold, func(): run_gacha_pull(1, true), 25)
	var b5 := button(machine, "5× Pull  (5 Tickets)", Rect2(644, 276, 294, 82), coral, func(): run_gacha_pull(5, false), 25)
	checks.append({"button": b1, "test": func(): return not game.gacha.can_pull_ticket(1)})
	checks.append({"button": b2, "test": func(): return not game.gacha.can_pull_coins()})
	checks.append({"button": b5, "test": func(): return not game.gacha.can_pull_ticket(5)})

	# Last pull results
	if not last_gacha_results.is_empty():
		var res_header := row(62)
		S.label(res_header, "LATEST CAPSULE PULLS", Rect2(22, 10, 880, 44), 26, ink)
		for res: Dictionary in last_gacha_results:
			var rcard := row(112)
			var pill := panel(rcard, Rect2(18, 22, 130, 68), res.get("color", gold), 20)
			var rlbl := S.label(pill, str(res.rarity), Rect2(0, 0, 130, 68), 24, ink)
			rlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			S.label(rcard, str(res.name), Rect2(166, 12, 740, 46), 30, ink)
			S.label(rcard, str(res.detail), Rect2(166, 60, 740, 42), 23, muted)

func run_gacha_pull(count: int, use_coins: bool) -> void:
	var pulled: Array[Dictionary] = game.gacha.pull(count, use_coins)
	if pulled.is_empty(): return
	last_gacha_results = pulled
	if game.data.sound_enabled: game.sfx.cue("gacha")
	show_gacha_reveal(pulled)

func show_gacha_reveal(pulled: Array[Dictionary]) -> void:
	var card := dialog("Capsule Pop!", 560 if pulled.size() == 1 else 780)
	# Juicy bounce animation on the reveal card
	card.pivot_offset = card.size * 0.5
	card.scale = Vector2(0.84, 0.84)
	var tw := card.create_tween()
	tw.tween_property(card, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in pulled.size():
		var res: Dictionary = pulled[i]
		var entry := panel(card, Rect2(34, 104 + i * 114, 884, 102), tile, 22)
		var badge := panel(entry, Rect2(16, 18, 126, 66), res.get("color", gold), 18)
		var bl := S.label(badge, str(res.rarity), Rect2(0, 0, 126, 66), 23, ink)
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		S.label(entry, str(res.name), Rect2(158, 10, 706, 44), 30, ink)
		S.label(entry, str(res.detail), Rect2(158, 54, 706, 38), 22, muted)
	button(card, "Collect!", Rect2(34, card.size.y - 108, 884, 82), mint, func():
		close_sub()
		refresh_page()
	, 30)
