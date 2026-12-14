extends Control

const S := preload("res://scripts/MartStyle.gd")
const Art := preload("res://scripts/MartArt.gd")
const V2 := "res://assets_v2/"
const HEADERS := ["Decor & facilities", "The shift crew", "Product R&D", "Manager’s Clipboard", "Settings & Themes", "Store Collection Book", "In-Store Gachapon"]
const KICKERS := ["01   /   MAKE ROOM TO GROW", "02   /   THE PEOPLE ON SHIFT", "03   /   TEST KITCHEN", "04   /   PRIVATE STORE TABS", "PREFERENCES   /   LOOK & SOUND", "05   /   CODEX · MENU · CHARMS", "06   /   ZERO-AD CAPSULE MACHINE"]

var game: Node
var top: Control
var dock: Control
var rail: Control
var left_rail: Control
var room_buttons: Array[Button] = []
var lock_icons: Array[Control] = []
var room_pill_label: Label
var income_rate_label: Label
var star_ribbon_label: Label
var portrait_ring: Control
var rank: Label
var story_button: Button
var wallet_panel: Panel
var ticket_panel: Button
var rush_rail_btn: Button
var rush_rail_ring: Control
var rush_rail_lbl: Label
var rush_rail_dot: Panel
var promo_rail_btn: Button
var promo_rail_lbl: Label
var quest_check_badge: Panel
var gacha_rail_btn: Button
var gacha_rail_dot: Panel
var gacha_rail_dot_lbl: Label
var daily_rail_btn: Button
var event_rail_btn: Button
var event_rail_lbl: Label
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
var interactions: Array[Button] = []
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

func panel(parent: Node, rect: Rect2, fill: Color, radius := 24) -> Panel:
	var card := S.panel(parent, rect, fill, radius)
	var style := box(fill, radius)
	style.shadow_color = Color(ink, 0.15)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 5)
	card.add_theme_stylebox_override("panel", style)
	return card

func button(parent: Node, text: String, rect: Rect2, fill: Color, action: Callable, font := 28) -> Button:
	var result := S.button(parent, text, rect, fill, action, font)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var shade := fill
		if state == "hover": shade = fill.lightened(0.13)
		if state == "pressed": shade = fill.darkened(0.09)
		if state == "disabled": shade = surface.lerp(edge, 0.22)
		result.add_theme_stylebox_override(state, box(shade, 25))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		result.add_theme_color_override(state, ink)
	result.add_theme_color_override("font_disabled_color", muted)
	var focus := box(Color.TRANSPARENT, 25, ink)
	focus.set_border_width_all(4)
	result.add_theme_stylebox_override("focus", focus)
	return result

func setup(host: Node) -> void:
	game = host
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_viewport().size_changed.connect(layout)
	apply_theme()

func cozy_box(fill: Color, radius := 24, border := Color.TRANSPARENT, lip := 6) -> StyleBoxFlat:
	var warm_wood := Color("#8C6249")
	var b := S.box(fill, radius, warm_wood if border.a == 0 else border)
	b.border_width_left = 3
	b.border_width_top = 3
	b.border_width_right = 3
	b.border_width_bottom = lip
	b.shadow_color = Color(warm_wood, 0.22)
	b.shadow_size = 12
	b.shadow_offset = Vector2(0, 6)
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

func make_dot(parent: Node, pos: Vector2, text := "", fill := Color("#FF5A73")) -> Panel:
	var dot := Panel.new()
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.position = pos
	var w := 42 if text != "" else 30
	dot.size = Vector2(w, w)
	var st := StyleBoxFlat.new()
	st.bg_color = fill
	st.set_corner_radius_all(w / 2)
	st.set_border_width_all(3)
	st.border_color = surface
	dot.add_theme_stylebox_override("panel", st)
	parent.add_child(dot)
	if text != "":
		var l := S.label(dot, text, Rect2(0, -2, w, w), 24, Color.WHITE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
	interactions.clear()
	last_coins = -1
	last_tickets = -1
	surface = game.theme_pack.color("surface")
	ink = game.theme_pack.color("ink")
	edge = game.theme_pack.color("border")
	mint = surface.lerp(game.theme_pack.color("accent_mint"), 0.24)
	gold = surface.lerp(game.theme_pack.color("accent_gold"), 0.38)
	coral = surface.lerp(game.theme_pack.color("accent_coral"), 0.24)
	tile = surface.lerp(edge, 0.25)
	deep = surface.lerp(edge, 0.44)
	muted = ink.lerp(edge, 0.23)
	var skin := Theme.new()
	skin.set_color("font_color", "LineEdit", ink)
	skin.set_color("font_placeholder_color", "LineEdit", muted)
	skin.set_color("caret_color", "LineEdit", ink)
	theme = skin

	# --- TOP PERIMETER (Floating individual pills, NO solid bar!) ---
	top = Control.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)

	# 1. Mina Circular Portrait Medallion (Top-Left, 58pt) -> Story Journal & Rank
	story_button = button(top, "", Rect2(12, 4, 144, 144), surface, story_journal)
	for st_name in ["normal", "hover", "pressed"]:
		var col := surface.lightened(0.08) if st_name == "hover" else (surface.darkened(0.06) if st_name == "pressed" else surface)
		story_button.add_theme_stylebox_override(st_name, cozy_box(col, 72, Color.TRANSPARENT, 8))
	attach_squash(story_button)
	story_button.tooltip_text = "Story Journal & Store Rank"
	S.icon(story_button, game.theme_pack.texture("characters/manager.png"), Rect2(18, 10, 108, 114))
	portrait_ring = Control.new()
	portrait_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(story_button, portrait_ring, Rect2(0, 0, 144, 144))
	portrait_ring.draw.connect(func():
		var progress := clampf(float(game.data.story_step) / 10.0, 0.08, 1.0)
		portrait_ring.draw_arc(Vector2(72, 72), 66, -PI * 0.5, -PI * 0.5 + TAU * progress, 36, game.theme_pack.color("accent_mint"), 6.5, true)
	)
	var ribbon := Panel.new()
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon.position = Vector2(6, 108)
	ribbon.size = Vector2(132, 42)
	ribbon.add_theme_stylebox_override("panel", cozy_box(gold.lerp(game.theme_pack.color("accent_gold"), 0.45), 20, Color.TRANSPARENT, 4))
	story_button.add_child(ribbon)
	star_ribbon_label = S.label(ribbon, "★ 1.0", Rect2(0, -1, 132, 40), 26, ink)
	star_ribbon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rank = star_ribbon_label

	# 2. Floating Coins Capsule (Oversized Coin icon + Live Idle Rate Ticker beneath)
	wallet_panel = Panel.new()
	wallet_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wallet_panel.position = Vector2(194, 14)
	wallet_panel.size = Vector2(284, 80)
	wallet_panel.add_theme_stylebox_override("panel", cozy_box(surface, 40, Color.TRANSPARENT, 7))
	top.add_child(wallet_panel)
	S.icon(wallet_panel, game.theme_pack.texture("ui/coin_icon.png"), Rect2(-26, -10, 96, 96))
	money = S.label(wallet_panel, "", Rect2(70, -2, 198, 76), 40, ink)
	money.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var rate_pill := Panel.new()
	rate_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rate_pill.position = Vector2(226, 100)
	rate_pill.size = Vector2(222, 42)
	var rate_st := StyleBoxFlat.new()
	rate_st.bg_color = Color(surface, 0.90)
	rate_st.set_corner_radius_all(21)
	rate_st.set_border_width_all(2)
	rate_st.border_color = Color("#8C6249")
	rate_pill.add_theme_stylebox_override("panel", rate_st)
	top.add_child(rate_pill)
	income_rate_label = S.label(rate_pill, "+2 C/min", Rect2(0, -1, 222, 40), 25, ink)
	income_rate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# 3. Floating Golden Tickets Capsule (Oversized Ticket icon + green '+' shortcut)
	ticket_panel = button(top, "", Rect2(520, 14, 248, 80), surface, open_page.bind(6))
	for st_name in ["normal", "hover", "pressed"]:
		var col := surface.lightened(0.08) if st_name == "hover" else (surface.darkened(0.06) if st_name == "pressed" else surface)
		ticket_panel.add_theme_stylebox_override(st_name, cozy_box(col, 40, Color.TRANSPARENT, 7))
	attach_squash(ticket_panel)
	ticket_panel.tooltip_text = "Golden Tickets — Open Gachapon"
	var t_icon := Control.new()
	t_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(ticket_panel, t_icon, Rect2(-24, -2, 84, 80))
	t_icon.draw.connect(func():
		var ticket_fill := gold.lerp(game.theme_pack.color("accent_gold"), 0.65)
		t_icon.draw_style_box(cozy_box(ticket_fill, 14, Color.TRANSPARENT, 5), Rect2(4, 12, 76, 54))
		t_icon.draw_circle(Vector2(6, 39), 8.0, Color("#8C6249"))
		t_icon.draw_circle(Vector2(78, 39), 8.0, Color("#8C6249"))
		t_icon.draw_circle(Vector2(42, 39), 7.5, surface)
	)
	ticket_label = S.label(ticket_panel, "", Rect2(64, -2, 114, 76), 38, ink)
	ticket_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var plus_pill := Panel.new()
	plus_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plus_pill.position = Vector2(186, 13)
	plus_pill.size = Vector2(48, 48)
	plus_pill.add_theme_stylebox_override("panel", cozy_box(mint.lerp(game.theme_pack.color("accent_mint"), 0.55), 24, Color.TRANSPARENT, 4))
	ticket_panel.add_child(plus_pill)
	var plus_lbl := S.label(plus_pill, "+", Rect2(0, -4, 48, 48), 34, ink)
	plus_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# 4. Top-Right Circular Settings Gear (50pt: Sound + Themes + Reset)
	var gear_btn := button(top, "", Rect2(900, 8, 126, 126), surface, open_page.bind(4))
	for st_name in ["normal", "hover", "pressed"]:
		var col := surface.lightened(0.08) if st_name == "hover" else (surface.darkened(0.06) if st_name == "pressed" else surface)
		gear_btn.add_theme_stylebox_override(st_name, cozy_box(col, 63, Color.TRANSPARENT, 8))
	attach_squash(gear_btn)
	gear_btn.tooltip_text = "Settings, Sound & Themes"
	var gear_icon := Control.new()
	gear_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(gear_btn, gear_icon, Rect2(0, 0, 126, 126))
	gear_icon.draw.connect(func():
		var c := Vector2(63, 60)
		for k in 8:
			var ang := TAU * float(k) / 8.0
			var tip := c + Vector2(cos(ang), sin(ang)) * 31.0
			gear_icon.draw_line(c, tip, ink, 11.0, true)
		gear_icon.draw_circle(c, 23.0, ink)
		gear_icon.draw_circle(c, 15.0, gold)
		gear_icon.draw_circle(c, 8.0, ink)
	)
	mute = gear_btn
	interactions.append(story_button)
	interactions.append(gear_btn) # interactions[1] opens page 4 (Settings & Themes)!
	interactions.append(ticket_panel)

	# 5. Room Switcher Pill (< Main Mart >) right below Tickets (generous tap targets)
	var room_bar := Panel.new()
	room_bar.position = Vector2(490, 102)
	room_bar.size = Vector2(316, 62)
	var r_style := cozy_box(Color(surface, 0.92), 31, Color.TRANSPARENT, 5)
	room_bar.add_theme_stylebox_override("panel", r_style)
	top.add_child(room_bar)
	var prev_btn := button(room_bar, "‹", Rect2(0, 0, 86, 60), Color.TRANSPARENT, func(): cycle_room(-1), 38)
	var next_btn := button(room_bar, "›", Rect2(230, 0, 86, 60), Color.TRANSPARENT, func(): cycle_room(1), 38)
	for rb in [prev_btn, next_btn]:
		for st_name in ["normal", "hover", "pressed"]:
			rb.add_theme_stylebox_override(st_name, StyleBoxEmpty.new())
		interactions.append(rb)
	room_pill_label = S.label(room_bar, "Main Mart", Rect2(68, -1, 180, 56), 28, ink)
	room_pill_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	room_buttons = [prev_btn, next_btn]

	# 6. Sleek Golden Fever Progress Bar (only visible during Fever!)
	var fever_back := Panel.new()
	fever_back.position = Vector2(194, 152)
	fever_back.size = Vector2(284, 50)
	fever_back.add_theme_stylebox_override("panel", cozy_box(coral.lerp(game.theme_pack.color("accent_gold"), 0.55), 25, Color.TRANSPARENT, 5))
	top.add_child(fever_back)
	fever = S.label(fever_back, "", Rect2(0, -1, 284, 46), 26, ink)
	fever.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# --- LEFT SIDE-RAIL (Zero-Ad Cozy 2x Rush Boost Meter, 50pt!) ---
	left_rail = Control.new()
	left_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(left_rail)
	rush_rail_btn = button(left_rail, "", Rect2(0, 0, 124, 124), surface, func(): game.trigger_rush_boost())
	for st_name in ["normal", "hover", "pressed"]:
		var col := surface.lightened(0.08) if st_name == "hover" else (surface.darkened(0.06) if st_name == "pressed" else surface)
		rush_rail_btn.add_theme_stylebox_override(st_name, cozy_box(col, 62, Color.TRANSPARENT, 8))
	attach_squash(rush_rail_btn)
	rush_rail_btn.tooltip_text = "Serve shoppers to charge Free 2× Cozy Rush!"
	rush_rail_ring = Control.new()
	rush_rail_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(rush_rail_btn, rush_rail_ring, Rect2(0, 0, 124, 124))
	rush_rail_ring.draw.connect(func():
		var pct := clampf(float(game.rush_charge) / float(game.RUSH_GOAL), 0.0, 1.0)
		rush_rail_ring.draw_arc(Vector2(62, 58), 53, 0, TAU, 32, Color(edge, 0.55), 7.0, true)
		if pct > 0.0:
			rush_rail_ring.draw_arc(Vector2(62, 58), 53, -PI * 0.5, -PI * 0.5 + TAU * pct, 32,
				game.theme_pack.color("accent_gold"), 7.5, true)
		var bolt := PackedVector2Array([
			Vector2(67, 24), Vector2(44, 62), Vector2(60, 62),
			Vector2(54, 90), Vector2(80, 50), Vector2(63, 50)
		])
		rush_rail_ring.draw_colored_polygon(bolt, gold.lerp(game.theme_pack.color("accent_gold"), 0.65) if pct >= 1.0 else tile)
		rush_rail_ring.draw_polyline(bolt + PackedVector2Array([bolt[0]]), ink, 3.0, true)
	)
	var rush_tag := Panel.new()
	rush_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rush_tag.position = Vector2(5, 96)
	rush_tag.size = Vector2(114, 36)
	rush_tag.add_theme_stylebox_override("panel", cozy_box(surface, 17, Color.TRANSPARENT, 4))
	rush_rail_btn.add_child(rush_tag)
	rush_rail_lbl = S.label(rush_tag, "0/8", Rect2(0, -2, 114, 36), 24, ink)
	rush_rail_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rush_rail_dot = make_dot(rush_rail_btn, Vector2(82, -6), "2×", Color("#00C48C"))
	rush_rail_dot.visible = false
	interactions.append(rush_rail_btn)

	# Badge 2 (Left): Street Promote Megaphone (Active "call shoppers in!" button, 50pt!)
	promo_rail_btn = button(left_rail, "", Rect2(0, 152, 124, 124), mint, func(): game.street_promote())
	for st_name in ["normal", "hover", "pressed"]:
		var col := mint.lightened(0.08) if st_name == "hover" else (mint.darkened(0.06) if st_name == "pressed" else mint)
		promo_rail_btn.add_theme_stylebox_override(st_name, cozy_box(col, 62, Color.TRANSPARENT, 8))
	attach_squash(promo_rail_btn)
	promo_rail_btn.tooltip_text = "Street Promote — Call fresh shoppers into the Mart!"
	var mega := Control.new()
	mega.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(promo_rail_btn, mega, Rect2(14, 12, 96, 86))
	mega.draw.connect(func():
		# Megaphone cone + handle + sound waves
		var cone := PackedVector2Array([Vector2(22, 42), Vector2(64, 20), Vector2(64, 66), Vector2(22, 52)])
		mega.draw_colored_polygon(cone, surface)
		mega.draw_polyline(cone + PackedVector2Array([cone[0]]), ink, 3.5, true)
		mega.draw_rect(Rect2(28, 52, 11, 20), gold.lerp(game.theme_pack.color("accent_gold"), 0.5))
		mega.draw_rect(Rect2(14, 40, 10, 14), coral.lerp(game.theme_pack.color("accent_coral"), 0.5))
		mega.draw_arc(Vector2(66, 43), 12, -0.7, 0.7, 12, ink, 3.5, true)
		mega.draw_arc(Vector2(66, 43), 21, -0.75, 0.75, 14, ink, 3.0, true)
	)
	var p_tag := Panel.new()
	p_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_tag.position = Vector2(5, 96)
	p_tag.size = Vector2(114, 36)
	p_tag.add_theme_stylebox_override("panel", cozy_box(surface, 17, Color.TRANSPARENT, 4))
	promo_rail_btn.add_child(p_tag)
	promo_rail_lbl = S.label(p_tag, "Promo", Rect2(0, -2, 114, 36), 24, ink)
	promo_rail_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interactions.append(promo_rail_btn)

	# --- RIGHT SIDE-RAIL (Floating Circular Game Badges, 50pt!) ---
	rail = Control.new()
	rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rail)

	# Badge 1: Gachapon Capsule (always visible)
	gacha_rail_btn = button(rail, "", Rect2(0, 0, 124, 124), surface, open_page.bind(6))
	for st_name in ["normal", "hover", "pressed"]:
		var col := surface.lightened(0.08) if st_name == "hover" else (surface.darkened(0.06) if st_name == "pressed" else surface)
		gacha_rail_btn.add_theme_stylebox_override(st_name, cozy_box(col, 62, Color.TRANSPARENT, 8))
	attach_squash(gacha_rail_btn)
	gacha_rail_btn.tooltip_text = "In-Store Gachapon"
	var cap := Control.new()
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(gacha_rail_btn, cap, Rect2(18, 12, 88, 88))
	cap.draw.connect(func():
		cap.draw_circle(Vector2(44, 44), 32, ink)
		cap.draw_circle(Vector2(44, 44), 29, coral.lerp(game.theme_pack.color("accent_coral"), 0.55))
		cap.draw_arc(Vector2(44, 44), 29, 0, PI, 24, surface, 23.0)
		cap.draw_arc(Vector2(44, 44), 30.5, 0, TAU, 28, ink, 4.0, true)
		cap.draw_line(Vector2(14, 44), Vector2(74, 44), ink, 4.0)
		cap.draw_circle(Vector2(44, 44), 9.5, gold.lerp(game.theme_pack.color("accent_gold"), 0.6))
		cap.draw_arc(Vector2(44, 44), 9.5, 0, TAU, 18, ink, 3.0, true)
	)
	var g_tag := Panel.new()
	g_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g_tag.position = Vector2(5, 96)
	g_tag.size = Vector2(114, 36)
	g_tag.add_theme_stylebox_override("panel", cozy_box(surface, 17, Color.TRANSPARENT, 4))
	gacha_rail_btn.add_child(g_tag)
	var g_lbl := S.label(g_tag, "Gacha", Rect2(0, -2, 114, 36), 24, ink)
	g_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gacha_rail_dot = make_dot(gacha_rail_btn, Vector2(82, -6), "2")
	gacha_rail_dot_lbl = gacha_rail_dot.get_child(0)
	interactions.append(gacha_rail_btn)

	# Badge 2: Daily Gift Box (contextual: hides once claimed!)
	daily_rail_btn = button(rail, "", Rect2(0, 152, 124, 124), gold, func(): game.events.claim_daily())
	for st_name in ["normal", "hover", "pressed"]:
		var col := gold.lightened(0.08) if st_name == "hover" else (gold.darkened(0.06) if st_name == "pressed" else gold)
		daily_rail_btn.add_theme_stylebox_override(st_name, cozy_box(col, 62, Color.TRANSPARENT, 8))
	attach_squash(daily_rail_btn)
	daily_rail_btn.tooltip_text = "Claim Daily Gift!"
	var gift_icon := Control.new()
	gift_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(daily_rail_btn, gift_icon, Rect2(18, 14, 88, 84))
	gift_icon.draw.connect(func():
		gift_icon.draw_style_box(cozy_box(coral.lerp(game.theme_pack.color("accent_coral"), 0.55), 10, Color.TRANSPARENT, 5), Rect2(16, 30, 56, 44))
		gift_icon.draw_style_box(cozy_box(surface, 8, Color.TRANSPARENT, 4), Rect2(10, 20, 68, 17))
		gift_icon.draw_rect(Rect2(39, 20, 10, 54), gold.lerp(game.theme_pack.color("accent_gold"), 0.6))
		gift_icon.draw_circle(Vector2(34, 16), 9, coral.lerp(game.theme_pack.color("accent_coral"), 0.55))
		gift_icon.draw_circle(Vector2(54, 16), 9, coral.lerp(game.theme_pack.color("accent_coral"), 0.55))
	)
	var d_tag := Panel.new()
	d_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d_tag.position = Vector2(5, 96)
	d_tag.size = Vector2(114, 36)
	d_tag.add_theme_stylebox_override("panel", cozy_box(surface, 17, Color.TRANSPARENT, 4))
	daily_rail_btn.add_child(d_tag)
	var d_lbl := S.label(d_tag, "Gift!", Rect2(0, -2, 114, 36), 24, ink)
	d_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	make_dot(daily_rail_btn, Vector2(82, -6), "!")
	interactions.append(daily_rail_btn)

	# Badge 3: Live Event (Scooter Delivery or Food Critic)
	event_rail_btn = button(rail, "", Rect2(0, 304, 124, 124), mint, tap_event_pill)
	for st_name in ["normal", "hover", "pressed"]:
		var col := mint.lightened(0.08) if st_name == "hover" else (mint.darkened(0.06) if st_name == "pressed" else mint)
		event_rail_btn.add_theme_stylebox_override(st_name, cozy_box(col, 62, Color.TRANSPARENT, 8))
	attach_squash(event_rail_btn)
	S.icon(event_rail_btn, game.theme_pack.texture("ui/icon_ramen.png"), Rect2(22, 14, 80, 80))
	var e_tag := Panel.new()
	e_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	e_tag.position = Vector2(0, 96)
	e_tag.size = Vector2(124, 36)
	e_tag.add_theme_stylebox_override("panel", cozy_box(gold, 17, Color.TRANSPARENT, 4))
	event_rail_btn.add_child(e_tag)
	event_rail_lbl = S.label(e_tag, "30s", Rect2(0, -2, 124, 36), 24, ink)
	event_rail_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	make_dot(event_rail_btn, Vector2(82, -6), "!")
	event_rail_btn.visible = false
	event_pill = event_rail_btn
	interactions.append(event_rail_btn)

	# --- BOTTOM THUMB-ZONE (Floating Quest Strip + 5 Plump Cozy Dock Buttons) ---
	dock = Control.new()
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dock)

	# Floating Quest Strip directly above the 5-button dock (40pt+ comfortable tap!)
	quest = button(dock, "", Rect2(16, -114, 1008, 98), surface, tap_quest)
	for st_name in ["normal", "hover", "pressed"]:
		var col := surface.lightened(0.08) if st_name == "hover" else (surface.darkened(0.06) if st_name == "pressed" else surface)
		quest.add_theme_stylebox_override(st_name, cozy_box(col, 36, Color.TRANSPARENT, 7))
	attach_squash(quest)
	quest_ready = false
	quest_check_badge = Panel.new()
	quest_check_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quest_check_badge.position = Vector2(18, 18)
	quest_check_badge.size = Vector2(58, 58)
	quest_check_badge.add_theme_stylebox_override("panel", cozy_box(tile, 29, Color.TRANSPARENT, 4))
	quest.add_child(quest_check_badge)
	var qc_lbl := S.label(quest_check_badge, "★", Rect2(0, -2, 58, 58), 32, ink)
	qc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quest_meta = S.label(quest, "", Rect2(90, 8, 600, 32), 24, muted)
	quest_text = S.label(quest, "", Rect2(90, 40, 610, 46), 33, ink)
	quest_badge = S.label(quest, "", Rect2(704, 12, 282, 68), 30, ink)
	quest_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	interactions.append(quest)

	var dock_items := [
		["Decor", 0, "props/snack_shelf_front.png"],
		["Staff", 1, "characters/manager.png"],
		["Book", 5, "ui/icon_ramen.png"],
		["R&D", 2, "ui/token_crate.png"],
		["Tabs", 3, "ui/clipboard_icon.png"]
	]
	for i in dock_items.size():
		var item: Array = dock_items[i]
		var target_page: int = item[1]
		var b := button(dock, "", Rect2(15 + 204 * i, 0, 194, 162), surface, open_page.bind(target_page))
		for st_name in ["normal", "hover", "pressed"]:
			var col := surface.lightened(0.08) if st_name == "hover" else (surface.darkened(0.06) if st_name == "pressed" else surface)
			b.add_theme_stylebox_override(st_name, cozy_box(col, 34, Color.TRANSPARENT, 8))
		attach_squash(b)
		interactions.append(b)
		b.tooltip_text = HEADERS[target_page]
		S.icon(b, game.theme_pack.texture(item[2]), Rect2(51, 10, 92, 86))
		var title := S.label(b, item[0], Rect2(0, 100, 194, 52), 31, ink)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var dot := make_dot(b, Vector2(158, -6))
		dot.visible = false
		dock_dots.append(dot)

	# Sleek translucent room cue pill above Quest strip
	var hint_back := Panel.new()
	hint_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_back.position = Vector2(150, -174)
	hint_back.size = Vector2(740, 48)
	var h_style := StyleBoxFlat.new()
	h_style.bg_color = Color(ink, 0.78)
	h_style.set_corner_radius_all(24)
	hint_back.add_theme_stylebox_override("panel", h_style)
	dock.add_child(hint_back)
	tip = S.label(hint_back, "", Rect2(14, 0, 712, 48), 25, surface)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_back.modulate.a = 0
	layout()
	update_live()
	if was_theme_picker: open_page(4)

func cycle_room(delta: int) -> void:
	var count: int = game.ROOM_NAMES.size()
	var next_room: int = (game.current_room + delta + count) % count
	game.visit(next_room)

func blocks_world(at: Vector2) -> bool:
	if is_overlay_open(): return true
	for control in interactions:
		if control.is_visible_in_tree() and control.get_global_rect().has_point(at): return true
	return false

func _process(delta: float) -> void:
	bob_time += delta
	if is_instance_valid(daily_rail_btn) and daily_rail_btn.visible:
		daily_rail_btn.position.y = 152.0 + sin(bob_time * 4.2) * 5.0
	if is_instance_valid(event_rail_btn) and event_rail_btn.visible:
		var base_y := 304.0 if (is_instance_valid(daily_rail_btn) and daily_rail_btn.visible) else 152.0
		event_rail_btn.position.y = base_y + sin(bob_time * 4.8) * 5.0
	if is_instance_valid(rush_rail_btn) and game.rush_charge >= game.RUSH_GOAL and game.fever <= 0.0:
		rush_rail_btn.position.y = sin(bob_time * 5.2) * 5.0
	elif is_instance_valid(rush_rail_btn):
		rush_rail_btn.position.y = 0.0
	if is_instance_valid(promo_rail_btn):
		if game.promo_wait <= 0.0:
			promo_rail_btn.position.y = 152.0 + sin(bob_time * 3.8 + 1.0) * 4.0
		else:
			promo_rail_btn.position.y = 152.0
	if delivery_modal_open and is_instance_valid(delivery_timer_label) and game.events.delivery_active:
		delivery_timer_label.text = "Tap the 3 requested items before the rider leaves! (%ds)" % ceili(game.events.delivery_timer)
	if not editing_tab or not DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD): return
	var current := DisplayServer.virtual_keyboard_get_height()
	if current != keyboard_height:
		keyboard_height = current
		layout()

func layout() -> void:
	var viewport := get_viewport_rect().size
	var left := (viewport.x - 1040) * 0.5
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
		rail.position = Vector2(left + 900, 158 + safe_top)
	if is_instance_valid(left_rail):
		left_rail.position = Vector2(left + 16, 178 + safe_top)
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
		toast_card.position.x = left + 50

func pop_widget(node: Control) -> void:
	if not is_instance_valid(node): return
	node.pivot_offset = node.size * 0.5
	var tw := node.create_tween()
	tw.tween_property(node, "scale", Vector2(1.12, 1.12), 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func update_live() -> void:
	if not is_instance_valid(money): return
	if is_instance_valid(star_ribbon_label):
		star_ribbon_label.text = "★ %.1f" % game.data.store_stars
	if is_instance_valid(portrait_ring):
		portrait_ring.queue_redraw()
	update_quest()
	if last_coins >= 0 and game.data.coins > last_coins:
		pop_widget(wallet_panel)
	last_coins = game.data.coins
	money.text = digits(game.data.coins)
	if last_tickets >= 0 and game.data.tickets > last_tickets:
		pop_widget(ticket_panel)
	last_tickets = game.data.tickets
	if is_instance_valid(ticket_label):
		ticket_label.text = "%d" % game.data.tickets
	if is_instance_valid(gacha_rail_dot):
		gacha_rail_dot.visible = game.data.tickets > 0 and game.data.story_step >= 1
		gacha_rail_dot_lbl.text = str(mini(99, game.data.tickets))
	if is_instance_valid(room_pill_label) and game.current_room >= 0:
		var tod: String = str(game.visual_atmosphere().label)
		room_pill_label.text = game.ROOM_NAMES[game.current_room] if tod == "Day" else "%s · %s" % [game.ROOM_NAMES[game.current_room], tod]
	if is_instance_valid(income_rate_label):
		# The moon tracks the simulated clock (the Night Owl window), not the lighting look.
		income_rate_label.text = ("☽ +%d C/min" if game.is_sim_midnight() else "+%d C/min") % game.idle_rate_per_min()
	if is_instance_valid(rush_rail_ring):
		rush_rail_ring.queue_redraw()
		var rush_ready: bool = game.rush_charge >= game.RUSH_GOAL and game.fever <= 0.0
		rush_rail_lbl.text = "2× GO!" if rush_ready else ("%d/%d" % [game.rush_charge, game.RUSH_GOAL])
		rush_rail_dot.visible = rush_ready
	if is_instance_valid(promo_rail_lbl):
		promo_rail_lbl.text = "Promo" if game.promo_wait <= 0.0 else ("%ds" % ceili(game.promo_wait))
		promo_rail_btn.modulate.a = 1.0 if game.promo_wait <= 0.0 else 0.72
	update_event_pill()
	fever.get_parent().visible = game.fever > 0
	fever.text = "2× FEVER  ·  %ds" % ceili(game.fever)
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
	if ready != quest_ready:
		quest_ready = ready
		var fill := gold if ready else surface
		for mode in ["normal", "hover", "pressed"]:
			var color := fill.lightened(0.10) if mode == "hover" else (fill.darkened(0.06) if mode == "pressed" else fill)
			quest.add_theme_stylebox_override(mode, cozy_box(color, 32, Color.TRANSPARENT, 6))
		if is_instance_valid(quest_check_badge):
			var badge_fill := Color("#00C48C") if ready else tile
			quest_check_badge.add_theme_stylebox_override("panel", cozy_box(badge_fill, 23, Color.TRANSPARENT, 3))
			var lbl: Label = quest_check_badge.get_child(0)
			lbl.text = "✓" if ready else "★"
			lbl.add_theme_color_override("font_color", Color.WHITE if ready else ink)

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
	dialogue_card = panel(dialogue_shade, Rect2(0, 0, 988, 423), surface, 42)
	dialogue_card.mouse_filter = Control.MOUSE_FILTER_STOP
	S.label(dialogue_card, heading, Rect2(33, 24, 919, 46), 26, muted)
	panel(dialogue_card, Rect2(28, 87, 215, 293), tile, 31)
	dialogue_portrait = S.icon(dialogue_card, null, Rect2(37, 100, 197, 269))
	dialogue_speaker = S.label(dialogue_card, "", Rect2(269, 85, 678, 63), 40, ink)
	dialogue_body = S.label(dialogue_card, "", Rect2(269, 159, 677, 148), 32, ink)
	dialogue_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_body.max_lines_visible = 3
	dialogue_next = button(dialogue_card, "", Rect2(656, 319, 291, 85), mint, advance_dialogue, 32)
	var skip := button(dialogue_card, "Skip", Rect2(271, 319, 127, 85), tile, finish_dialogue, 25)
	skip.visible = lines.size() > 1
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
	close_page()
	game.cancel_gesture()
	page = index
	game.merge_selection = -1
	curtain = shade(0.50, close_page)
	pane = panel(curtain, Rect2(0, 0, 1040, 1328), surface, 40)
	pane.mouse_filter = Control.MOUSE_FILTER_STOP
	S.label(pane, KICKERS[index], Rect2(41, 18, 759, 50), 25, muted)
	S.label(pane, HEADERS[index], Rect2(40, 67, 759, 84), 55, ink)
	button(pane, "Close", Rect2(847, 49, 158, 81), tile, close_page, 27)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var from_y := 167
	if not note.is_empty():
		S.label(pane, note, Rect2(42, 142, 932, 64), 31, ink)
		from_y = 215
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
	item.add_theme_stylebox_override("panel", box(tile, 21, edge))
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
		var entry: Array = game.DECOR[i]
		var card := row(128)
		var block: String = game.decor_block(i)
		S.label(card, entry[0], Rect2(22, 6, 668, 54), 33, ink)
		description(card, block if block != "" else game.ROOM_NAMES[entry[3]] + "  ·  " + entry[2], 58, 680)
		var buy := button(card, "Owned" if game.data.decor[i] else "%s C" % digits(entry[1]), Rect2(721, 24, 205, 81), mint, game.buy_decor.bind(i), 28)
		checks.append({"button": buy, "test": func(): return game.decor_block(i) != "" or game.data.coins < entry[1]})

func staff_page() -> void:
	var boosts := ["Auto-scan -0.9s", "Tips +12 C", "Shelf +2 cap", "Faster arrivals"]
	for i in game.STAFF.size():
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
	sub_card = panel(sub, Rect2(0, 0, 952, height), surface, 38)
	sub_card.mouse_filter = Control.MOUSE_FILTER_STOP
	S.label(sub_card, title, Rect2(35, 17, 693, 77), 38, ink)
	if show_close:
		button(sub_card, "Close", Rect2(779, 24, 138, 68), deep, close_sub, 26)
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
	f.add_theme_stylebox_override("normal", box(deep, 16))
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
	var accent := gold.lerp(game.theme_pack.color("accent_gold"), 0.62) if is_gold else (mint.lerp(game.theme_pack.color("accent_mint"), 0.55) if is_mint else gold)
	var card_fill := surface.lerp(gold, 0.24) if is_gold else (surface.lerp(mint, 0.22) if is_mint else surface)

	toast_card = Panel.new()
	toast_card.mouse_filter = Control.MOUSE_FILTER_STOP
	toast_card.position = Vector2(0, -190)
	toast_card.size = Vector2(940, 146)
	toast_card.add_theme_stylebox_override("panel", cozy_box(card_fill, 44, Color.TRANSPARENT, 9))
	toast_card.z_index = 40
	toast_card.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed:
			clear_toast()
	)
	add_child(toast_card)

	# Decorative sparkle stars around the celebration banner
	var sparkles := Control.new()
	sparkles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(toast_card, sparkles, Rect2(-24, -24, 988, 194))
	sparkles.draw.connect(func():
		var star_col: Color = game.theme_pack.color("accent_gold") if is_gold else game.theme_pack.color("accent_mint")
		for pt: Array in [[Vector2(936, 26), 13.0], [Vector2(954, 62), 8.0], [Vector2(920, 152), 10.0], [Vector2(18, 152), 9.0]]:
			var p: Vector2 = pt[0]
			var r: float = pt[1]
			var poly := PackedVector2Array([
				p + Vector2(0, -r), p + Vector2(r * 0.3, -r * 0.3), p + Vector2(r, 0),
				p + Vector2(r * 0.3, r * 0.3), p + Vector2(0, r), p + Vector2(-r * 0.3, r * 0.3),
				p + Vector2(-r, 0), p + Vector2(-r * 0.3, -r * 0.3)
			])
			sparkles.draw_colored_polygon(poly, star_col)
	)

	# Oversized overlapping left medallion badge with glow ring
	var badge := Panel.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.position = Vector2(-14, 18)
	badge.size = Vector2(106, 106)
	badge.add_theme_stylebox_override("panel", cozy_box(accent, 53, Color.TRANSPARENT, 6))
	toast_card.add_child(badge)
	if is_gold or is_mint:
		var glyph := S.label(badge, "★" if is_gold else "✓", Rect2(0, -4, 106, 106), 52, ink)
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		S.icon(badge, game.theme_pack.texture("ui/coin_icon.png"), Rect2(16, 16, 74, 74))

	toast_header = S.label(toast_card, title, Rect2(114, 12, 796, 48), 37, ink)
	toast_header.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	toast_body = S.label(toast_card, body, Rect2(114, 60, 796, 72), 27, muted)
	toast_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_body.max_lines_visible = 2
	toast_body.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	layout()

	# Dramatic springy entrance + badge pop + comfortable 4.2s reading hold
	toast_card.pivot_offset = toast_card.size * 0.5
	toast_card.scale = Vector2(0.72, 0.72)
	badge.pivot_offset = badge.size * 0.5
	badge.scale = Vector2(0.5, 0.5)
	var target_y := top.position.y + 114.0
	toast_anim = create_tween()
	toast_anim.set_parallel(true)
	toast_anim.tween_property(toast_card, "position:y", target_y, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	toast_anim.tween_property(toast_card, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	toast_anim.tween_property(badge, "scale", Vector2.ONE, 0.44).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	toast_anim.chain().tween_interval(4.2)
	toast_anim.chain().set_parallel(true)
	toast_anim.tween_property(toast_card, "position:y", target_y - 34.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	toast_anim.tween_property(toast_card, "modulate:a", 0.0, 0.32)
	toast_anim.chain().tween_callback(func():
		toast_priority_active = false
		if is_instance_valid(toast_card): toast_card.queue_free()
	)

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
		if active: status.add_theme_stylebox_override("disabled", box(mint, 25))
	var note := row(100)
	S.label(note, "Themes change the look, not your shop progress.", Rect2(23, 12, 908, 75), 28, muted)

func update_event_pill() -> void:
	if is_instance_valid(daily_rail_btn):
		daily_rail_btn.visible = game.events.daily_ready()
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
		if active: b.add_theme_stylebox_override("disabled", box(mint, 22))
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
