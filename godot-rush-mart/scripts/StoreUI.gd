extends Control

const S := preload("res://scripts/MartStyle.gd")
const Save := preload("res://scripts/SaveManager.gd")
const CLIP := preload("res://assets/ui/clipboard_icon.png")
const COIN := preload("res://assets/ui/coin_icon.png")
const TIPS := ["Each level adds 12 C to every checkout.", "Earn 20 C more per level on hot orders.",
	"Serve frozen drinks with a 28 C bonus per level.", "Ring up waiting shoppers automatically.",
	"Refill low stations and expand stock capacity.", "Attract shoppers faster and earn 6 C more per sale."]
var game
var page := 0
var pane: Panel
var scroll: ScrollContainer
var list: VBoxContainer
var page_title: Label
var buttons: Array[Button] = []
var level_tag: Label
var xp: ProgressBar
var served: Label
var money: Label
var mute: Button
var status: Label
var scan_button: Button
var modal: ColorRect
var toast_card: Panel
var toast_anim: Tween
var refresh_pending := false
var keep_scroll := 0

func setup(host: Node) -> void:
	game = host
	size = Vector2(1080, 1920)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.label(self, "RUSH MART", Rect2(38, 15, 450, 65), 50)
	S.label(self, "24 / 7", Rect2(343, 24, 160, 48), 33, S.MINT)
	status = S.label(self, "", Rect2(560, 20, 478, 54), 30, S.GOLD)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var top := S.panel(self, Rect2(30, 91, 1020, 128))
	level_tag = S.label(top, "", Rect2(25, 9, 225, 52), 33, S.MINT)
	xp = ProgressBar.new()
	xp.show_percentage = false
	xp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	xp.add_theme_stylebox_override("background", S.box(S.INK, 8))
	xp.add_theme_stylebox_override("fill", S.box(S.MINT, 8, S.MINT))
	S.place(top, xp, Rect2(28, 73, 181, 16))
	S.label(top, "SERVED", Rect2(252, 11, 170, 38), 21, S.MUTED)
	served = S.label(top, "", Rect2(252, 45, 180, 64), 40)
	S.icon(top, COIN, Rect2(448, 37, 58, 58))
	S.label(top, "TILL BALANCE", Rect2(519, 11, 268, 38), 21, S.MUTED)
	money = S.label(top, "", Rect2(519, 45, 300, 64), 40, S.GOLD)
	mute = S.button(top, "", Rect2(827, 23, 169, 80), S.INK, toggle_sound, 23)
	scan_button = S.button(self, "", Rect2(30, 1190, 575, 103), S.MINT, game.scan, 40)
	S.button(self, "RESTOCK", Rect2(619, 1190, 431, 103), S.GOLD, game.restock, 35)
	pane = S.panel(self, Rect2(30, 1311, 1020, 442))
	page_title = S.label(pane, "", Rect2(24, 10, 760, 65), 38)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	S.place(pane, scroll, Rect2(20, 80, 980, 342))
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	var nav := S.panel(self, Rect2(30, 1774, 1020, 113))
	for i in 3:
		var b := S.button(nav, ["Store", "Upgrades", "Clipboard"][i], Rect2(10 + i * 335, 10, 327, 92), S.INK, select_page.bind(i), 31)
		buttons.append(b)
	S.icon(buttons[2], CLIP, Rect2(15, 20, 52, 52))
	select_page(0)

func toggle_sound() -> void:
	game.data.sound_enabled = not game.data.sound_enabled
	game.sfx.volume_db = -7 if game.data.sound_enabled else -80
	game.sound("restock")
	game.data.save()
	update_live()

func select_page(index: int) -> void:
	page = index
	keep_scroll = 0
	scroll.scroll_vertical = 0
	for i in buttons.size():
		buttons[i].add_theme_stylebox_override("normal", S.box(Color("#235348") if page == i else S.INK, 20, S.MINT if page == i else S.GLASS))
	refresh_page()

func update_live() -> void:
	if not is_instance_valid(money): return
	level_tag.text = "LEVEL  %02d" % game.data.level
	xp.max_value = game.data.level * 60
	xp.value = game.data.xp
	served.text = str(game.data.customers_served)
	money.text = digits(game.data.coins)
	mute.text = "Sound on" if game.data.sound_enabled else "Muted"
	if game.fever > 0:
		status.text = "FEVER   •   2× COINS   •   %ds" % ceili(game.fever)
	elif game.combo > 1:
		status.text = "RUSH   ×%d" % game.combo
	else:
		status.text = "OPEN   •   NIGHT SHIFT"
	scan_button.text = "SCAN  (%d)" % game.line.size()
	scan_button.disabled = game.line.is_empty() or not game.line[0].at_register

func digits(n: int) -> String:
	var text := str(n)
	var i := text.length() - 3
	while i > 0:
		text = text.insert(i, ",")
		i -= 3
	return text

func refresh_page() -> void:
	if refresh_pending: return
	refresh_pending = true
	rebuild.call_deferred()

func rebuild() -> void:
	refresh_pending = false
	keep_scroll = scroll.scroll_vertical
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	page_title.text = ["Shift overview", "Store upgrades", "Manager’s clipboard"][page]
	match page:
		0: store_page()
		1: upgrade_page()
		2: clipboard_page()
	scroll.set_deferred("scroll_vertical", keep_scroll)

func row(height: int) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", S.box(Color("#363044"), 16))
	p.custom_minimum_size = Vector2(0, height)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	list.add_child(p)
	return p

func store_page() -> void:
	var tab: Dictionary = game.upcoming()
	var card := row(115)
	S.label(card, "NEXT STORE ALERT", Rect2(19, 5, 385, 39), 22, S.GOLD)
	if tab.is_empty():
		S.label(card, "All tabs settled", Rect2(19, 43, 880, 58), 32)
	else:
		S.label(card, "%s   ·   %s C" % [tab.title, digits(tab.amount)], Rect2(19, 45, 710, 55), 29)
		S.button(card, "Dec %d" % game.alert_day(tab), Rect2(756, 19, 185, 77), S.INK, detail.bind(tab))
	var n := 0
	for t in game.data.expenses:
		if not t.settled: n += 1
	var summary := row(88)
	var crew := "Helper on" if game.data.upgrades[3] > 0 else "Solo crew"
	S.label(summary, "%d C / checkout     •     %s     •     %d open tabs" % [game.base_pay(), crew, n], Rect2(18, 6, 929, 75), 30, S.MINT)
	var tip := row(97)
	S.label(tip, "Tap a shelf to refill it. Scan five in a row for a rush bonus.", Rect2(18, 9, 930, 77), 27)

func upgrade_page() -> void:
	for i in Save.CATALOG.size():
		var card := row(116)
		var lv: int = game.data.upgrades[i]
		S.label(card, "%s   ·   Lv %d" % [Save.CATALOG[i][0], lv], Rect2(19, 7, 704, 53), 31)
		S.label(card, TIPS[i], Rect2(19, 62, 704, 39), 24, S.MUTED)
		var buy := S.button(card, "%s C" % digits(game.cost(i)) if lv < 20 else "MAX", Rect2(730, 16, 211, 82), S.MINT, game.purchase.bind(i), 28)
		buy.disabled = lv >= 20 or game.data.coins < game.cost(i)

func clipboard_page() -> void:
	var actions := row(89)
	S.button(actions, "+ Add Tab", Rect2(10, 8, 282, 72), S.MINT, add_tab)
	S.button(actions, "Preview lock-screen store alerts", Rect2(305, 8, 636, 72), S.INK, preview_next, 27)
	var ordered: Array = game.data.expenses.duplicate()
	ordered.sort_custom(func(a, b): return a.day < b.day)
	for tab in ordered:
		var card := row(109)
		var info := S.button(card, tab.title, Rect2(9, 6, 620, 58), S.GLASS, detail.bind(tab), 28)
		info.alignment = HORIZONTAL_ALIGNMENT_LEFT
		S.label(card, schedule(tab), Rect2(24, 61, 690, 40), 24, S.MUTED)
		var settle_button := S.button(card, "Settled" if tab.settled else "SETTLE", Rect2(735, 16, 206, 77), S.GOLD, game.settle.bind(tab))
		settle_button.disabled = tab.settled

func schedule(tab: Dictionary) -> String:
	var suffix := ""
	if tab.day == 23: suffix = "   •   2× day"
	if tab.notice != tab.day: suffix = "   •   Notice Dec %d" % tab.notice
	return "%s C   •   Dec %d%s" % [digits(tab.amount), tab.day, suffix]

func overlay(title: String, height: int) -> Panel:
	close_modal()
	modal = ColorRect.new()
	modal.color = Color("#100e1bdc")
	S.place(self, modal, Rect2(-position, size))
	var card := S.panel(modal, Rect2(68, (1920 - height) / 2.0, 944, height), S.GLASS, 28)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	S.label(card, title, Rect2(30, 15, 730, 78), 38)
	S.button(card, "Close", Rect2(759, 18, 155, 68), S.INK, close_modal, 26)
	return card

func close_modal() -> void:
	if is_instance_valid(modal):
		remove_child(modal)
		modal.queue_free()
		modal = null

func detail(tab: Dictionary) -> void:
	var card := overlay("Tab details", 605)
	S.label(card, tab.title, Rect2(32, 100, 874, 71), 39)
	S.label(card, schedule(tab), Rect2(34, 174, 874, 58), 30, S.GOLD)
	var hidden := S.label(card, "Manager note concealed", Rect2(34, 238, 868, 110), 30, S.MUTED)
	hidden.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var hold := S.button(card, "Hold to peek", Rect2(32, 365, 880, 84), S.INK, Callable())
	var conceal := func(): hidden.text = "Manager note concealed"
	hold.button_down.connect(func(): hidden.text = tab.note if tab.note != "" else "No private note.")
	hold.button_up.connect(conceal)
	hold.mouse_exited.connect(conceal)
	get_window().focus_exited.connect(conceal)
	card.tree_exiting.connect(func():
		if get_window().focus_exited.is_connected(conceal): get_window().focus_exited.disconnect(conceal)
	)
	S.button(card, "Preview alert", Rect2(32, 474, 429, 90), S.GLASS, preview.bind(tab))
	var settle_button := S.button(card, "Settled" if tab.settled else "SETTLE", Rect2(479, 474, 433, 90), S.GOLD, func():
		close_modal()
		game.settle(tab)
	)
	settle_button.disabled = tab.settled

func field(card: Panel, hint: String, y: int, limit: int) -> LineEdit:
	var f := LineEdit.new()
	f.placeholder_text = hint
	f.max_length = limit
	f.add_theme_font_size_override("font_size", 31)
	f.add_theme_stylebox_override("normal", S.box(S.INK, 15))
	S.place(card, f, Rect2(32, y, 880, 85))
	return f

func add_tab() -> void:
	var card := overlay("Add store tab", 732)
	var title := field(card, "Store tab name", 110, 48)
	var amount := field(card, "Amount in coins", 212, 8)
	var day := field(card, "December due day (1–31)", 314, 2)
	var note := field(card, "Private manager note (optional)", 416, 120)
	amount.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	day.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	note.secret = true
	var error := S.label(card, "", Rect2(34, 515, 877, 62), 26, S.CORAL)
	S.button(card, "Save tab", Rect2(32, 601, 880, 91), S.MINT, func():
		var name_text := title.text.strip_edges()
		if name_text.is_empty() or not amount.text.is_valid_int() or amount.text.to_int() < 1 or not day.text.is_valid_int() or day.text.to_int() not in range(1, 32):
			error.text = "Enter a name, a positive amount and a day from 1 to 31."
			return
		game.data.expenses.append(game.data.make_tab(name_text, amount.text.to_int(), day.text.to_int(), note.text.strip_edges()))
		game.data.save()
		close_modal()
		refresh_page()
		toast("Clipboard updated", name_text)
	)

func preview_next() -> void:
	var next: Dictionary = game.upcoming()
	if next.is_empty(): next = game.data.expenses[0]
	preview(next)

func preview(tab: Dictionary) -> void:
	toast("Rush Mart 24/7   •   Store reminder", "%s   ·   %s C   ·   Dec %d" % [tab.title, digits(tab.amount), tab.day])

func toast(title: String, body: String) -> void:
	if toast_anim: toast_anim.kill()
	if is_instance_valid(toast_card): toast_card.queue_free()
	toast_card = S.panel(self, Rect2(47, -155, 986, 141), Color("#353244fc"), 32)
	toast_card.z_index = 10
	S.icon(toast_card, CLIP, Rect2(24, 30, 76, 76))
	S.label(toast_card, title, Rect2(123, 14, 839, 48), 24, S.MINT)
	S.label(toast_card, body, Rect2(123, 62, 839, 63), 31)
	toast_anim = create_tween()
	toast_anim.tween_property(toast_card, "position:y", 22.0, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	toast_anim.tween_interval(2.9)
	toast_anim.tween_property(toast_card, "position:y", -155.0, 0.25)
	toast_anim.tween_callback(toast_card.queue_free)
