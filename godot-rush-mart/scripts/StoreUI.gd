extends Control

const S := preload("res://scripts/MartStyle.gd")
const Art := preload("res://scripts/MartArt.gd")
const V2 := "res://assets_v2/"
const HEADERS := ["Decor & facilities", "The shift crew", "Product R&D", "Manager’s Clipboard", "Theme Switcher", "Store Collection Book", "In-Store Gachapon"]
const KICKERS := ["01   /   MAKE ROOM TO GROW", "02   /   THE PEOPLE ON SHIFT", "03   /   TEST KITCHEN", "04   /   PRIVATE STORE TABS", "LOOK & FEEL   /   COLLECTION", "05   /   CODEX · MENU · CHARMS", "06   /   ZERO-AD CAPSULE MACHINE"]

var game: Node
var top: Control
var dock: Control
var room_buttons: Array[Button] = []
var lock_icons: Array[Control] = []
var rank: Label
var story_button: Button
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

func apply_theme() -> void:
	var was_theme_picker := page == 4
	close_page()
	for layer in [top, dock, toast_card]:
		if is_instance_valid(layer):
			remove_child(layer)
			layer.queue_free()
	toast_card = null
	room_buttons.clear()
	lock_icons.clear()
	interactions.clear()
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
	top = Control.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	var summary := panel(top, Rect2(12, 0, 1016, 86), surface, 30)
	S.label(summary, "RUSH MART", Rect2(20, 6, 236, 40), 29, ink)
	rank = S.label(summary, "", Rect2(20, 44, 275, 34), 20, muted)
	var wallet := panel(summary, Rect2(292, 11, 200, 64), gold, 26)
	S.icon(wallet, game.theme_pack.texture("ui/coin_icon.png"), Rect2(10, 12, 40, 40))
	money = S.label(wallet, "", Rect2(56, 0, 136, 64), 29, ink)
	var ticket_btn := button(summary, "", Rect2(500, 11, 136, 64), mint, open_page.bind(6), 26)
	var t_icon := Control.new()
	t_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(ticket_btn, t_icon, Rect2(12, 15, 42, 34))
	t_icon.draw.connect(func():
		t_icon.draw_style_box(box(gold.lerp(game.theme_pack.color("accent_gold"), 0.5), 7, ink), Rect2(2, 4, 38, 26))
		t_icon.draw_circle(Vector2(2, 17), 4.5, mint)
		t_icon.draw_circle(Vector2(40, 17), 4.5, mint)
		t_icon.draw_circle(Vector2(21, 17), 4.0, ink)
	)
	ticket_label = S.label(ticket_btn, "", Rect2(56, 0, 74, 64), 28, ink)
	ticket_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ticket_btn.tooltip_text = "Golden Tickets — Tap to open Gachapon"
	mute = button(summary, "", Rect2(646, 10, 114, 66), tile, game.toggle_sound, 24)
	interactions.append(mute)
	interactions.append(button(summary, "Theme", Rect2(768, 10, 114, 66), tile, open_page.bind(4), 24))
	story_button = button(summary, "Story", Rect2(890, 10, 114, 66), mint, story_journal, 25)
	interactions.append(story_button)
	interactions.append(ticket_btn)
	for i in 4:
		var b := button(top, game.ROOM_NAMES[i], Rect2(12 + 256 * i, 96, 248, 60), surface, game.visit.bind(i), 27)
		room_buttons.append(b)
		interactions.append(b)
		var lock := Control.new()
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		S.place(b, lock, Rect2(204, 17, 25, 25))
		lock.draw.connect(func():
			lock.draw_arc(Vector2(11, 7), 5.5, PI, TAU, 12, ink, 2.8, true)
			lock.draw_style_box(box(gold, 4, ink), Rect2(3, 7, 17, 14))
			lock.draw_circle(Vector2(11, 14), 2, ink)
		)
		lock_icons.append(lock)
	quest = button(top, "", Rect2(12, 166, 650, 72), surface, tap_quest)
	quest_ready = false
	quest_meta = S.label(quest, "", Rect2(20, 4, 430, 28), 19, muted)
	quest_text = S.label(quest, "", Rect2(20, 30, 435, 38), 24, ink)
	quest_badge = S.label(quest, "", Rect2(455, 6, 182, 60), 23, ink)
	quest_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interactions.append(quest)
	event_pill = button(top, "", Rect2(674, 166, 354, 72), gold, tap_event_pill, 23)
	event_pill.visible = false
	interactions.append(event_pill)
	var fever_back := panel(top, Rect2(220, 248, 600, 48), coral, 20)
	fever = S.label(fever_back, "", Rect2(0, 0, 600, 48), 23, ink)
	fever.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dock = Control.new()
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dock)
	var dock_items := [
		["Decor", 0, "props/snack_shelf_front.png"],
		["Staff", 1, "characters/manager.png"],
		["Book", 5, "ui/icon_ramen.png"],
		["Gacha", 6, ""],
		["R&D", 2, "ui/token_crate.png"],
		["Clipboard", 3, "ui/clipboard_icon.png"]
	]
	for i in dock_items.size():
		var item: Array = dock_items[i]
		var target_page: int = item[1]
		var b := button(dock, "", Rect2(8 + 172 * i, 0, 162, 134), surface, open_page.bind(target_page))
		interactions.append(b)
		b.tooltip_text = HEADERS[target_page]
		if item[2] != "":
			S.icon(b, game.theme_pack.texture(item[2]), Rect2(44, 10, 74, 66))
		else:
			# Custom painted Gachapon capsule icon
			var cap := Control.new()
			cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			S.place(b, cap, Rect2(44, 10, 74, 66))
			cap.draw.connect(func():
				cap.draw_circle(Vector2(37, 34), 26, ink)
				cap.draw_circle(Vector2(37, 34), 23, coral.lerp(game.theme_pack.color("accent_coral"), 0.45))
				cap.draw_rect(Rect2(14, 34, 46, 24), surface)
				cap.draw_circle(Vector2(37, 34), 23, Color(0, 0, 0, 0))
				cap.draw_arc(Vector2(37, 34), 23, 0, PI, 20, surface, 18.0)
				cap.draw_arc(Vector2(37, 34), 24.5, 0, TAU, 24, ink, 3.5, true)
				cap.draw_line(Vector2(13, 34), Vector2(61, 34), ink, 3.5)
				cap.draw_circle(Vector2(37, 34), 7, gold.lerp(game.theme_pack.color("accent_gold"), 0.5))
				cap.draw_arc(Vector2(37, 34), 7, 0, TAU, 16, ink, 2.5, true)
			)
		var title := S.label(b, item[0], Rect2(0, 82, 162, 44), 24, ink)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# A short room-specific cue, with no persistent bottom panel.
	var hint_back := panel(dock, Rect2(126, -66, 788, 48), surface, 22)
	tip = S.label(hint_back, "", Rect2(8, 0, 772, 48), 25, ink)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_back.modulate.a = 0
	layout()
	update_live()
	if was_theme_picker: open_page(4)

func blocks_world(at: Vector2) -> bool:
	if is_overlay_open(): return true
	for control in interactions:
		if control.is_visible_in_tree() and control.get_global_rect().has_point(at): return true
	return false

func _process(_delta: float) -> void:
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
	top.position = Vector2(left, 24 + safe_top)
	dock.position = Vector2(left, viewport.y - 165 - safe_bottom)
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
		toast_card.position.x = left + 20

func update_live() -> void:
	if not is_instance_valid(money): return
	rank.text = "%s · ★%.1f · %s XP" % [game.rank_name(), game.data.store_stars, digits(game.data.story_xp)]
	update_quest()
	money.text = digits(game.data.coins)
	if is_instance_valid(ticket_label):
		ticket_label.text = "%d" % game.data.tickets
	mute.text = "Sound" if game.data.sound_enabled else "Muted"
	mute.tooltip_text = "Toggle sound"
	update_event_pill()
	fever.get_parent().visible = game.fever > 0
	fever.get_parent().position.y = 248
	fever.text = "Rush Hour Fever   /   2× checkout   /   %ds" % ceili(game.fever)
	for i in room_buttons.size():
		var active: bool = game.current_room == i
		var locked: bool = not game.room_open(i)
		lock_icons[i].visible = locked
		var fill := mint if active else (tile if locked else surface)
		var b := room_buttons[i]
		b.toggle_mode = true
		b.set_pressed_no_signal(active)
		var modes := {"normal": fill, "hover": fill.lightened(0.12), "pressed": fill.darkened(0.08)}
		for mode: String in modes:
			var style := box(modes[mode], 30)
			if locked: style.content_margin_right = 43
			b.add_theme_stylebox_override(mode, style)
	for check in checks:
		if is_instance_valid(check.button): check.button.disabled = check.test.call()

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
	if game.story.complete(): story_journal()
	elif game.story.ready(): game.story.claim()
	else: game.story.guide()

func update_quest() -> void:
	var chapter: int = game.story.chapter()
	var step: int = game.data.story_step
	var complete: bool = game.story.complete()
	var ready: bool = game.story.ready()
	quest_meta.text = "STORY COMPLETE  ·  10/10" if complete else "CH. %d  /  %s" % [chapter + 1, game.story.CHAPTERS[chapter]]
	quest_text.text = game.story.caption()
	quest_badge.text = "CLAIM +%d C" % game.story.QUESTS[step][1] if ready else ("Journal  ›" if complete else "Guide  ›")
	quest.tooltip_text = "%s  ·  %s" % [quest_text.text, quest_badge.text]
	if ready != quest_ready:
		quest_ready = ready
		var fill := gold if ready else surface
		for mode in ["normal", "hover", "pressed"]:
			var color := fill.lightened(0.12) if mode == "hover" else (fill.darkened(0.08) if mode == "pressed" else fill)
			quest.add_theme_stylebox_override(mode, box(color, 42))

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
	for i in game.STAFF.size():
		var entry: Array = game.STAFF[i]
		var card := row(163)
		var level: int = game.data.staff[i]
		var cost: int = game.staff_cost(i)
		S.label(card, entry[0], Rect2(22, 6, 668, 55), 35, ink)
		var status := "%s  /  %s" % [game.ROOM_NAMES[entry[3]], ("Not hired" if level == 0 else "Level %d of 3" % level)]
		if not game.room_open(entry[3]): status = "Unlock %s first" % game.ROOM_NAMES[entry[3]]
		S.label(card, status, Rect2(24, 59, 680, 43), 24, ink)
		description(card, entry[2], 102, 685, 54, 24)
		var caption := "Max level" if level == 3 else "%s  %s C" % ["Hire" if level == 0 else "Train", digits(cost)]
		var buy := button(card, caption, Rect2(703, 35, 225, 93), mint, game.buy_staff.bind(i), 26)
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
			S.icon(b, Art.texture(V2 + "merge_tokens/token_" + key + ".png"), Rect2(53, 3, 114, 114))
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
	button(actions, "+ Add Tab", Rect2(17, 15, 297, 79), mint, add_tab, 29)
	var alert := button(actions, "Preview lock-screen alert", Rect2(330, 15, 596, 79), deep, preview_next, 27)
	alert.disabled = game.data.expenses.is_empty()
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
	button(card, "Preview alert", Rect2(34, 449, 430, 85), tile, preview.bind(tab), 29)
	var b := button(card, "Settled" if tab.settled else "SETTLE", Rect2(482, 449, 435, 85), gold, func():
		close_sub()
		game.settle(tab)
	, 29)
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
	S.label(notification, tab.title, Rect2(107, 56, 618, 52), 32, ink)
	S.label(notification, "%s C  ·  Monthly due day %d" % [digits(tab.amount), tab.day], Rect2(107, 108, 618, 47), 27, ink)
	S.label(card, "Preview only  ·  Private notes never appear here", Rect2(76, 615, 798, 48), 23, ink)

func clear_toast() -> void:
	if toast_anim: toast_anim.kill()
	if is_instance_valid(toast_card):
		remove_child(toast_card)
		toast_card.queue_free()
	toast_card = null

func toast(title: String, body: String) -> void:
	clear_toast()
	toast_card = panel(self, Rect2(0, -144, 1000, 125), surface, 31)
	toast_card.z_index = 40
	S.icon(toast_card, game.theme_pack.texture("ui/coin_icon.png"), Rect2(24, 28, 66, 66))
	toast_header = S.label(toast_card, title, Rect2(109, 9, 860, 51), 30, ink)
	toast_body = S.label(toast_card, body, Rect2(110, 63, 858, 50), 28, ink)
	layout()
	toast_anim = create_tween()
	toast_anim.tween_property(toast_card, "position:y", top.position.y, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	toast_anim.tween_interval(2.7)
	toast_anim.tween_property(toast_card, "position:y", -144.0, 0.22)
	toast_anim.tween_callback(toast_card.queue_free)

func theme_page() -> void:
	var palettes := [[mint, gold, coral], [Color("#BD89F4"), Color("#73D8DF"), Color("#F985C6")],
		[Color("#C48E65"), Color("#E4B766"), Color("#8EA887")]]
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
			Rect2(245, 146, 262, 69), mint if active or available else deep, game.theme_pack.activate.bind(entry[0]))
		status.disabled = active or not available
		if active: status.add_theme_stylebox_override("disabled", box(mint, 25))
	var note := row(100)
	S.label(note, "Themes change the look, not your shop progress.", Rect2(23, 12, 908, 75), 28, muted)

func update_event_pill() -> void:
	if not is_instance_valid(event_pill): return
	if game.events.delivery_active:
		event_pill.visible = true
		event_pill.text = "Delivery!  %ds  ›" % ceili(game.events.delivery_timer)
	elif game.events.critic_ready:
		event_pill.visible = true
		event_pill.text = "Critic Review!  ›"
	elif game.events.daily_ready():
		event_pill.visible = true
		event_pill.text = "Daily Gift!  ›"
	else:
		event_pill.visible = false
	if is_instance_valid(quest):
		var wide := not event_pill.visible
		quest.size.x = 1016 if wide else 650
		quest_badge.position.x = 816 if wide else 455

func tap_event_pill() -> void:
	if game.events.delivery_active:
		open_delivery_modal()
	elif game.events.critic_ready:
		open_critic_modal()
	elif game.events.daily_ready():
		game.events.claim_daily()

func open_delivery_modal() -> void:
	if not game.events.delivery_active: return
	var card := dialog("Scooter Delivery Order", 760)
	delivery_modal_open = true
	S.label(card, "Tap the 3 requested items before the rider leaves! (%ds)" % ceili(game.events.delivery_timer),
		Rect2(34, 98, 884, 52), 27, muted)
	S.label(card, "Reward: +%s C  ·  +1 Golden Ticket" % digits(game.events.delivery_reward_coins),
		Rect2(34, 146, 884, 46), 28, ink)
	# Order slots
	for i in 3:
		var item_id: String = game.events.delivery_items[i]
		var item: Dictionary = game.menu.item_by_id(item_id)
		var done: bool = game.events.delivery_packed[i]
		var slot := panel(card, Rect2(34 + i * 302, 206, 280, 146), mint if done else tile, 24)
		S.icon(slot, game.theme_pack.texture("ui/" + item.icon + ".png"), Rect2(102, 12, 76, 76))
		var lbl := S.label(slot, ("✓ " if done else "") + item.name, Rect2(10, 92, 260, 44), 22, ink)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Menu picker buttons (8 items in 4x2 grid)
	for i in game.menu.ITEMS.size():
		var item: Dictionary = game.menu.ITEMS[i]
		var col: int = i % 4
		var r: int = floori(float(i) / 4.0)
		var b := button(card, "", Rect2(34 + col * 224, 382 + r * 170, 210, 154), deep, func():
			if game.events.pack_delivery_item(item.id) and game.events.delivery_active:
				open_delivery_modal()
		, 22)
		S.icon(b, game.theme_pack.texture("ui/" + item.icon + ".png"), Rect2(68, 12, 74, 74))
		var t := S.label(b, item.name, Rect2(8, 92, 194, 52), 20, ink)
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
		"Outfits & Charms"
	]
	for i in 3:
		var active := book_tab == i
		var b := button(tabs, labels[i], Rect2(14 + i * 314, 12, 302, 72), mint if active else deep, func():
			book_tab = i
			refresh_page()
		, 24)
		b.disabled = active
		if active: b.add_theme_stylebox_override("disabled", box(mint, 22))
	if book_tab == 0:
		codex_tab()
	elif book_tab == 1:
		menu_tab()
	else:
		charms_tab()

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
			var mem_text := "Memento: %s (%s)" % [reg.memento, reg.bonus] if has_mem else "Visits: %d/%d for %s" % [visits, game.codex.MEMENTO_VISITS, reg.memento]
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
		var card := row(148)
		var st: int = game.menu.stars(item.id)
		var cost: int = game.menu.upgrade_cost(item.id)
		var price: int = game.menu.sale_price(item.id)
		var box_icon := panel(card, Rect2(18, 22, 104, 104), deep, 22)
		S.icon(box_icon, game.theme_pack.texture("ui/" + item.icon + ".png"), Rect2(12, 12, 80, 80))
		S.label(card, "%s  %s" % [item.name, game.menu.stars_text(st)], Rect2(142, 10, 560, 46), 29, ink)
		S.label(card, "Sale Price: %d C per order" % price, Rect2(142, 56, 540, 38), 24, ink)
		description(card, item.desc, 94, 540, 46, 22).position.x = 142
		var maxed: bool = st >= game.menu.MAX_STARS
		var caption := "MAX 5★" if maxed else ("Upgrade %s C" % digits(cost))
		var up := button(card, caption, Rect2(702, 32, 232, 84), gold if not maxed else tile, game.menu.upgrade.bind(item.id, false), 24)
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
