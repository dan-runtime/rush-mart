extends Control

const S := preload("res://scripts/MartStyle.gd")
const Art := preload("res://scripts/MartArt.gd")
const CREAM := Color("#fff2dc")
const HONEY := Color("#ffcf88")
const MINT := Color("#a5ebcd")
const ROSE := Color("#ffb8a7")
const GLASS := Color("#362839e8")
const TILE := Color("#4c3749")
const DEEP := Color("#312535")
const EDGE := Color("#856573")
const V1 := "res://assets/"
const V2 := "res://assets_v2/"
const HEADERS := ["Decor & facilities", "The shift crew", "Product R&D", "Manager's clipboard"]
const KICKERS := ["01   /   MAKE ROOM TO GROW", "02   /   THE PEOPLE ON SHIFT", "03   /   TEST KITCHEN", "04   /   PRIVATE STORE TABS"]

var game: Node
var top: Control
var dock: Control
var room_buttons: Array[Button] = []
var lock_icons: Array[Control] = []
var rank: Label
var ratings: Array[Label] = []
var money: Label
var mute: Button
var fever: Label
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

func setup(host: Node) -> void:
	game = host
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top = Control.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	var summary := S.panel(top, Rect2(12, 14, 1016, 128), GLASS, 32)
	S.label(summary, "RUSH MART 24/7", Rect2(26, 6, 256, 38), 23, HONEY)
	rank = S.label(summary, "", Rect2(26, 39, 240, 65), 42, CREAM)
	var divider := ColorRect.new()
	divider.color = Color("#b58e8160")
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(summary, divider, Rect2(270, 22, 2, 82))
	for i in 3:
		var x := 283 + 127 * i
		var pillar := S.label(summary, ["FACILITY", "SERVICE", "PRODUCT"][i], Rect2(x, 14, 119, 37), 22, MINT)
		pillar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var score := S.label(summary, "", Rect2(x, 52, 119, 57), 34, CREAM)
		score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ratings.append(score)
	S.icon(summary, Art.texture(V1 + "ui/coin_icon.png"), Rect2(677, 41, 47, 47))
	S.label(summary, "TILL", Rect2(733, 13, 150, 32), 20, HONEY)
	money = S.label(summary, "", Rect2(732, 44, 160, 55), 33, HONEY)
	mute = S.button(summary, "", Rect2(887, 27, 111, 71), TILE, game.toggle_sound, 22)
	for i in 4:
		var b := S.button(top, game.ROOM_NAMES[i], Rect2(12 + 256 * i, 153, 248, 75), GLASS, game.visit.bind(i), 28)
		room_buttons.append(b)
		var lock := Control.new()
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		S.place(b, lock, Rect2(197, 26, 25, 25))
		lock.draw.connect(func():
			lock.draw_arc(Vector2(12, 8), 6, PI, TAU, 12, HONEY, 3, true)
			lock.draw_style_box(S.box(HONEY, 4, HONEY), Rect2(3, 8, 18, 15))
			lock.draw_circle(Vector2(12, 15), 2, DEEP)
		)
		lock_icons.append(lock)
	var fever_back := S.panel(top, Rect2(258, 243, 524, 54), Color("#65364af0"), 22)
	fever = S.label(fever_back, "", Rect2(0, 0, 524, 54), 25, HONEY)
	fever.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dock = Control.new()
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dock)
	var art := [V2 + "props/potted_plant.png", V1 + "characters/manager.png", V2 + "merge_tokens/token_crate.png", V1 + "ui/clipboard_icon.png"]
	for i in 4:
		var b := S.button(dock, "", Rect2(130 + 200 * i, 54, 178, 140), GLASS, open_page.bind(i), 25)
		b.tooltip_text = HEADERS[i]
		var icon_rect := Rect2(54, 15, 70, 69)
		S.icon(b, Art.thumbnail(art[i]), icon_rect)
		var title := S.label(b, ["Decor", "Staff", "R&D", "Clipboard"][i], Rect2(6, 91, 166, 40), 26, CREAM)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hint_back := S.panel(dock, Rect2(126, 0, 788, 52), Color("#402e41e8"), 22)
	tip = S.label(hint_back, "", Rect2(8, 0, 772, 52), 24, CREAM)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	get_viewport().size_changed.connect(layout)
	layout()

func layout() -> void:
	var viewport := get_viewport_rect().size
	var left := (viewport.x - 1040) * 0.5
	top.position = Vector2(left, 15)
	dock.position = Vector2(left, viewport.y - 221)
	if is_instance_valid(pane):
		pane.position = Vector2(left, (viewport.y - pane.size.y) * 0.5)
	if is_instance_valid(sub_card):
		sub_card.position = (viewport - sub_card.size) * 0.5
	if is_instance_valid(toast_card):
		toast_card.position.x = left + 20

func update_live() -> void:
	if not is_instance_valid(money): return
	var p: Vector3i = game.pillars()
	for i in 3: ratings[i].text = "%02d" % p[i]
	rank.text = game.rank_name()
	money.text = digits(game.data.coins)
	mute.text = "Sound" if game.data.sound_enabled else "Muted"
	mute.tooltip_text = "Toggle sound"
	fever.get_parent().visible = game.fever > 0
	fever.text = "RUSH HOUR  /  2× CHECKOUT  /  %ds" % ceili(game.fever)
	for i in room_buttons.size():
		var active: bool = game.current_room == i
		var locked: bool = not game.room_open(i)
		lock_icons[i].visible = locked
		room_buttons[i].add_theme_stylebox_override("normal", S.box(Color("#2c5a54ea") if active else GLASS, 30, MINT if active else EDGE))
		room_buttons[i].add_theme_color_override("font_color", MINT if active else (Color("#e0cbd1") if locked else CREAM))
	for check in checks:
		if is_instance_valid(check.button): check.button.disabled = check.test.call()

func show_room_tip(index: int) -> void:
	if tip_tween: tip_tween.kill()
	var back: Panel = tip.get_parent()
	back.modulate.a = 1
	tip.text = [
		"Drag to explore  ·  Tap the sleeping cat",
		"Drag to explore  ·  Tap coin bubbles and low shelves",
		"Seated guests leave tips as they eat",
		"Tap a delivery to collect coins and a crate"
	][index]
	tip_tween = create_tween()
	tip_tween.tween_interval(7.0)
	tip_tween.tween_property(back, "modulate:a", 0.0, 0.5)

func digits(n: int) -> String:
	var out := str(n)
	var i := out.length() - 3
	while i > 0:
		out = out.insert(i, ",")
		i -= 3
	return out

func is_overlay_open() -> bool:
	return is_instance_valid(curtain) or is_instance_valid(sub)

func dismiss() -> bool:
	if is_instance_valid(sub):
		close_sub()
		return true
	if is_instance_valid(curtain):
		close_page()
		return true
	return false

func shade(alpha: float, callback: Callable) -> ColorRect:
	var dim := ColorRect.new()
	dim.color = Color(0.13, 0.08, 0.14, alpha)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			callback.call()
	)
	return dim

func open_page(index: int, note := "") -> void:
	close_page()
	game.cancel_gesture()
	page = index
	game.merge_selection = -1
	curtain = shade(0.50, close_page)
	pane = S.panel(curtain, Rect2(0, 0, 1040, 1328), Color("#372939fc"), 40)
	pane.mouse_filter = Control.MOUSE_FILTER_STOP
	S.label(pane, KICKERS[index], Rect2(41, 18, 759, 50), 25, MINT)
	S.label(pane, HEADERS[index], Rect2(40, 67, 759, 84), 55, CREAM)
	S.button(pane, "Close", Rect2(847, 49, 158, 81), TILE, close_page, 27)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var from_y := 167
	if not note.is_empty():
		S.label(pane, note, Rect2(42, 142, 932, 64), 31, HONEY)
		from_y = 215
	S.place(pane, scroll, Rect2(34, from_y, 972, 1291 - from_y))
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 13)
	scroll.add_child(list)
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
	update_live()
	scroll.set_deferred("scroll_vertical", y)

func row(height: int) -> Panel:
	var item := Panel.new()
	item.add_theme_stylebox_override("panel", S.box(TILE, 21, Color("#775766")))
	item.custom_minimum_size.y = height
	item.mouse_filter = Control.MOUSE_FILTER_PASS
	list.add_child(item)
	return item

func description(card: Node, body: String, y: int, width := 915, height := 56, font := 27) -> Label:
	var label := S.label(card, body, Rect2(22, y, width, height), font, Color("#e2c9ce"))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func decor_page() -> void:
	for i in game.DECOR.size():
		var entry: Array = game.DECOR[i]
		var card := row(128)
		var block: String = game.decor_block(i)
		S.label(card, entry[0], Rect2(22, 6, 668, 54), 33, CREAM)
		description(card, block if block != "" else entry[2], 58, 680)
		var buy := S.button(card, "Owned" if game.data.decor[i] else "%s C" % digits(entry[1]), Rect2(721, 24, 205, 81), MINT, game.buy_decor.bind(i), 28)
		checks.append({"button": buy, "test": func(): return game.decor_block(i) != "" or game.data.coins < entry[1]})

func staff_page() -> void:
	for i in game.STAFF.size():
		var entry: Array = game.STAFF[i]
		var card := row(163)
		var level: int = game.data.staff[i]
		var cost: int = game.staff_cost(i)
		S.label(card, entry[0], Rect2(22, 6, 668, 55), 35, CREAM)
		var status := "%s  /  %s" % [game.ROOM_NAMES[entry[3]], ("Not hired" if level == 0 else "Level %d of 3" % level)]
		if not game.room_open(entry[3]): status = "Unlock %s first" % game.ROOM_NAMES[entry[3]]
		S.label(card, status, Rect2(24, 59, 680, 43), 24, MINT)
		description(card, entry[2], 102, 685, 54, 24)
		var caption := "Max level" if level == 3 else "%s  %s C" % ["Hire" if level == 0 else "Train", digits(cost)]
		var buy := S.button(card, caption, Rect2(703, 35, 225, 93), MINT, game.buy_staff.bind(i), 26)
		checks.append({"button": buy, "test": func(): return not game.room_open(entry[3]) or level == 3 or game.data.coins < cost})

func research_page() -> void:
	var tools := row(143)
	var crate := S.button(tools, "", Rect2(20, 14, 113, 112), DEEP, game.open_crate)
	S.icon(crate, Art.texture(V2 + "merge_tokens/token_crate.png"), Rect2(4, 4, 105, 105))
	crate.tooltip_text = "Open crate"
	S.label(tools, "Crate generator", Rect2(155, 12, 510, 49), 34, CREAM)
	var hint := "%d free  /  15 C after" % game.data.crates if game.data.crates > 0 else "15 C per crate"
	if not game.data.board.has(""): hint = "Board full  /  merge a matching pair"
	S.label(tools, "Open a crate, then tap two matching ingredients.", Rect2(155, 72, 767, 52), 26, Color("#e2c9ce"))
	var open := S.button(tools, hint if game.data.board.has("") else "Board full", Rect2(635, 14, 291, 55), MINT, game.open_crate, 23)
	for button in [crate, open]:
		checks.append({"button": button, "test": func(): return not game.data.board.has("") or game.data.crates == 0 and game.data.coins < 15})
	var grid := row(543)
	for i in 12:
		var key: String = game.data.board[i]
		var pos := Vector2(19 + (i % 4) * 231, 14 + floori(i / 4.0) * 175)
		var b := S.button(grid, "", Rect2(pos, Vector2(220, 164)), Color("#305b53") if i == game.merge_selection else DEEP, game.pick_ingredient.bind(i))
		b.disabled = key.is_empty()
		if key.is_empty():
			var empty := S.label(b, "·", Rect2(0, 0, 220, 164), 54, Color("#8b6375"))
			empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		else:
			S.icon(b, Art.texture(V2 + "merge_tokens/token_" + key + ".png"), Rect2(53, 3, 114, 114))
			var title := S.label(b, key.capitalize(), Rect2(0, 115, 220, 43), 24, CREAM)
			title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.tooltip_text = "Tap a second %s to merge" % key
	var book := row(315)
	S.label(book, "RECIPE BOOK  /  %d OF 4" % game.data.recipes.size(), Rect2(22, 7, 896, 55), 28, MINT)
	for i in game.RECIPE_BOOK.size():
		var recipe: Array = game.RECIPE_BOOK[i]
		var parts: Array[String] = []
		for part: String in recipe[1]:
			parts.append(("✓ " if int(game.data.parts.get(part, 0)) > 0 else "") + part.capitalize())
		var suffix := "Discovered" if recipe[0] in game.data.recipes else " + ".join(parts)
		var left := Rect2(22, 61 + 59 * i, 383, 53)
		S.label(book, recipe[0], left, 29, CREAM)
		var line_label := S.label(book, suffix, Rect2(404, left.position.y, 518, 53), 27, HONEY)
		line_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func clipboard_page() -> void:
	var actions := row(110)
	S.button(actions, "+ Add Tab", Rect2(17, 15, 297, 79), MINT, add_tab, 29)
	S.button(actions, "Preview lock-screen alert", Rect2(330, 15, 596, 79), DEEP, preview_next, 27)
	var ordered: Array = game.data.expenses.duplicate()
	ordered.sort_custom(func(a, b): return a.day < b.day)
	for tab: Dictionary in ordered:
		var card := row(111)
		var name_button := S.button(card, tab.title, Rect2(13, 7, 682, 56), TILE, detail.bind(tab), 29)
		name_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		S.label(card, schedule(tab), Rect2(28, 61, 676, 43), 25, HONEY)
		var settle_button := S.button(card, "Settled" if tab.settled else "SETTLE", Rect2(720, 16, 205, 79), HONEY, game.settle.bind(tab), 26)
		settle_button.disabled = tab.settled

func schedule(tab: Dictionary) -> String:
	return "%s C  ·  Dec %d%s" % [digits(tab.amount), tab.day, "  ·  Notice Dec %d" % tab.notice if tab.notice != tab.day else ""]

func dialog(title: String, height: int) -> Panel:
	close_sub()
	sub = shade(0.66, close_sub)
	sub_card = S.panel(sub, Rect2(0, 0, 952, height), Color("#473247"), 38)
	sub_card.mouse_filter = Control.MOUSE_FILTER_STOP
	S.label(sub_card, title, Rect2(35, 17, 693, 77), 38, CREAM)
	S.button(sub_card, "Close", Rect2(779, 24, 138, 68), DEEP, close_sub, 26)
	layout()
	return sub_card

func close_sub() -> void:
	if is_instance_valid(sub):
		remove_child(sub)
		sub.queue_free()
	sub = null
	sub_card = null

func detail(tab: Dictionary) -> void:
	var card := dialog("Store tab", 571)
	S.label(card, tab.title, Rect2(34, 111, 885, 65), 40, CREAM)
	S.label(card, schedule(tab), Rect2(36, 177, 880, 58), 31, HONEY)
	var hidden := description(card, "Manager note concealed", 244, 867, 90, 29)
	var hold := S.button(card, "Hold to peek", Rect2(34, 345, 883, 79), DEEP, Callable(), 28)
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
	S.button(card, "Preview alert", Rect2(34, 449, 430, 85), TILE, preview.bind(tab), 29)
	var b := S.button(card, "Settled" if tab.settled else "SETTLE", Rect2(482, 449, 435, 85), HONEY, func():
		close_sub()
		game.settle(tab)
	, 29)
	b.disabled = tab.settled

func field(card: Panel, prompt: String, y: int, limit: int) -> LineEdit:
	var f := LineEdit.new()
	f.placeholder_text = prompt
	f.max_length = limit
	f.add_theme_font_size_override("font_size", 31)
	f.add_theme_stylebox_override("normal", S.box(DEEP, 16))
	S.place(card, f, Rect2(34, y, 883, 79))
	return f

func add_tab() -> void:
	var card := dialog("Add store tab", 710)
	var tab_name := field(card, "Disguised store tab name", 109, 52)
	var amount := field(card, "Amount in coins", 205, 8)
	var day := field(card, "December due day (1–31)", 301, 2)
	var note := field(card, "Private manager note (optional)", 397, 120)
	amount.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	day.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	note.secret = true
	var error := S.label(card, "", Rect2(35, 490, 878, 67), 26, ROSE)
	S.button(card, "Save tab", Rect2(34, 578, 883, 88), MINT, func():
		var name_text := tab_name.text.strip_edges()
		if name_text.is_empty() or not amount.text.is_valid_int() or amount.text.to_int() < 1 or not day.text.is_valid_int() or day.text.to_int() not in range(1, 32):
			error.text = "Enter a name, a positive amount and a day from 1 to 31."
			return
		game.data.expenses.append(game.data.make_tab(name_text, amount.text.to_int(), day.text.to_int(), note.text.strip_edges()))
		close_sub()
		game.commit("restock", true)
		toast("Store tab added", name_text)
	, 31)

func preview_next() -> void:
	var next: Dictionary = game.upcoming()
	if next.is_empty(): next = game.data.expenses[0]
	preview(next)

func preview(tab: Dictionary) -> void:
	var card := dialog("Lock-screen preview", 679)
	var sample := S.panel(card, Rect2(64, 117, 824, 488), Color("#3f5366"), 57)
	var clock := S.label(sample, "11:47", Rect2(0, 55, 824, 132), 110, CREAM)
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var notice_day: int = tab.notice if tab.notice != tab.day else tab.day
	var sample_date := S.label(sample, "DECEMBER %02d" % notice_day, Rect2(0, 176, 824, 57), 34, MINT)
	sample_date.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var notification := S.panel(sample, Rect2(34, 276, 754, 166), Color("#2d354bf1"), 32)
	S.icon(notification, Art.texture(V1 + "ui/clipboard_icon.png"), Rect2(24, 48, 66, 66))
	S.label(notification, "RUSH MART 24/7  ·  STORE REMINDER", Rect2(107, 12, 618, 46), 22, MINT)
	S.label(notification, tab.title, Rect2(107, 56, 618, 52), 32, CREAM)
	S.label(notification, "%s C  ·  Due Dec %d" % [digits(tab.amount), tab.day], Rect2(107, 108, 618, 47), 27, HONEY)
	S.label(card, "Preview only  ·  Private notes never appear here", Rect2(76, 615, 798, 48), 23, CREAM)

func toast(title: String, body: String) -> void:
	if toast_anim: toast_anim.kill()
	if is_instance_valid(toast_card): toast_card.queue_free()
	toast_card = S.panel(self, Rect2(0, -144, 1000, 125), Color("#392d45fa"), 31)
	toast_card.z_index = 40
	S.icon(toast_card, Art.texture(V1 + "ui/coin_icon.png"), Rect2(24, 28, 66, 66))
	toast_header = S.label(toast_card, title, Rect2(109, 9, 860, 51), 30, MINT)
	toast_body = S.label(toast_card, body, Rect2(110, 63, 858, 50), 28, CREAM)
	layout()
	toast_anim = create_tween()
	toast_anim.tween_property(toast_card, "position:y", 21.0, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	toast_anim.tween_interval(2.7)
	toast_anim.tween_property(toast_card, "position:y", -144.0, 0.22)
	toast_anim.tween_callback(toast_card.queue_free)
