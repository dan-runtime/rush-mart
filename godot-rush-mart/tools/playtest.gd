extends SceneTree
## Run with --headless --path godot-rush-mart --script res://tools/playtest.gd.
## Add -- --capture to a windowed run to save visual checks in TEMP.
const Main := preload("res://scenes/MainStore.tscn")
const Save := preload("res://scripts/SaveManager.gd")
const Themes := preload("res://scripts/ThemeManager.gd")
const Calendar := preload("res://scripts/CalendarExporter.gd")
const Customer := preload("res://scripts/CustomerActor.gd")
## Theme preference file used by the playtest, never the player's own.
const PREFS_QA := "user://rush_mart_prefs_qa.json"
var game: Node
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("PLAYTEST: " + message)

func mouse(at: Vector2, pressed: bool, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = button
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed and button == MOUSE_BUTTON_LEFT else 0
	event.pressed = pressed
	root.push_input(event, true)

func move_mouse(at: Vector2, relative := Vector2.ZERO) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	event.relative = relative
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if relative != Vector2.ZERO else 0
	root.push_input(event, true)

func click(at: Vector2) -> void:
	move_mouse(at)
	mouse(at, true)
	mouse(at, false)

func click_world(at: Vector2) -> void:
	click(root.get_canvas_transform() * at)

func touch(id: int, at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = at
	event.pressed = pressed
	root.push_input(event, true)

func drag(id: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = id
	event.position = at
	root.push_input(event, true)

func press(parent: Node, caption: String) -> void:
	if not is_instance_valid(parent):
		expect(false, "Missing panel for " + caption)
		return
	for child in parent.get_children():
		if child is Button and child.text == caption:
			if not child.disabled: click(child.get_global_rect().get_center())
			else: expect(false, caption + " is disabled")
			return
	expect(false, "Button not found: " + caption)

func claim_story() -> void:
	var coins: int = game.data.coins
	var xp: int = game.data.story_xp
	var step: int = game.data.story_step
	var reward: Array = game.story.QUESTS[step]
	expect(game.hud.quest_badge.text == "CLAIM +%d C" % reward[1], "quest pill shows the exact reward")
	click(game.hud.quest.get_global_rect().get_center())
	expect(game.data.story_step == step + 1 and game.data.coins == coins + reward[1] and game.data.story_xp == xp + reward[2], "claim %d advances and pays Coins and XP (step %d, coins %+d, XP %+d)" % [step, game.data.story_step, game.data.coins - coins, game.data.story_xp - xp])

func connected_door(room: int, key: String, next: int) -> void:
	var door: Rect2 = game.rooms[room].doorway(key)
	click_world(door.get_center())
	expect(game.current_room == next, "%s connects %d → %d" % [key, room, next])

func hit_art(room: int, key: String) -> bool:
	var sprite: Sprite2D = game.rooms[room].props[key]
	var rect := sprite.get_rect()
	for y in range(int(rect.position.y), int(rect.end.y), 6):
		var local := Vector2(0.0, y)
		if sprite.is_pixel_opaque(local):
			click_world(sprite.to_global(local))
			return true
	return false

func capture(key: String) -> void:
	if not OS.get_cmdline_user_args().has("--capture") or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image != null: image.save_png(OS.get_environment("TEMP").path_join("rush-mart-" + key + ".png"))

# Count protruding pips even when their notification is inactive.
func pin_bounds(pin: Button) -> Rect2:
	var bounds := pin.get_global_rect()
	for child in pin.get_children():
		if child is Panel: bounds = bounds.merge(child.get_global_rect())
	return bounds

func check_hud_spacing() -> void:
	var h: Control = game.hud
	var center := root.get_visible_rect().get_center().x
	var wallet: Rect2 = h.wallet_panel.get_global_rect()
	var tickets: Rect2 = h.ticket_panel.get_global_rect()
	var stub: Control = h.ticket_panel.get_child(0)
	var sign: Rect2 = h.room_sign.get_global_rect()
	var rate: Rect2 = h.rate_tag.get_global_rect()
	expect(h.coin_icon.get_global_rect().position.x - h.story_button.get_global_rect().end.x >= 24, "portrait clears coin medallion")
	expect(stub.get_global_rect().position.x - wallet.end.x >= 24, "wallet clears ticket stub")
	expect(h.mute.get_global_rect().position.x - tickets.end.x >= 24, "tickets clear gear")
	expect(is_equal_approx(rate.get_center().x, wallet.get_center().x) and is_equal_approx(sign.get_center().x, center), "rate and room sign are centered")
	expect(h.sign_crest.get_global_rect().position.y - maxf(rate.end.y, tickets.end.y) >= 24, "crest clears rate and tickets")
	var fever: Rect2 = h.fever.get_parent().get_global_rect()
	expect(fever.position.x - sign.end.x >= 24 and fever.end.x < h.right_rail.global_position.x and not fever.intersects(rate), "fever clears sign, rate and pins")

	var daily: Button = h.daily_rail_btn
	var event: Button = h.event_rail_btn
	var was_daily := daily.visible
	var was_event := event.visible
	var time: float = h.bob_time
	var charge: int = game.rush_charge
	game.rush_charge = game.RUSH_GOAL
	daily.visible = true
	event.visible = true
	var smallest := INF
	var header_gap := INF
	for i in 160:
		h.bob_time = i * 0.07
		h.position_charms()
		var rush := pin_bounds(h.rush_rail_btn)
		var gacha := pin_bounds(h.gacha_rail_btn)
		var gift := pin_bounds(daily)
		header_gap = minf(header_gap, rush.position.y - h.story_button.get_global_rect().end.y)
		header_gap = minf(header_gap, gacha.position.y - h.mute.get_global_rect().end.y)
		smallest = minf(smallest, pin_bounds(h.promo_rail_btn).position.y - rush.end.y)
		smallest = minf(smallest, gift.position.y - gacha.end.y)
		smallest = minf(smallest, pin_bounds(event).position.y - gift.end.y)
	daily.visible = false
	h.position_charms()
	expect(pin_bounds(event).position.y - pin_bounds(h.gacha_rail_btn).end.y >= 24, "event clears Gacha without Gift")
	daily.visible = was_daily
	event.visible = was_event
	h.bob_time = time
	game.rush_charge = charge
	h.position_charms()
	expect(header_gap >= 28 and smallest >= 24, "bobbing pins and badges clear header and adjacent banners")

	var passage: Rect2 = game.rooms[1].doorway("staff_passage")
	expect(not h.blocks_world(root.get_canvas_transform() * passage.get_center()), "staff passage remains tappable")
	var memo: Rect2 = h.quest.get_global_rect().merge(h.quest_stamp.get_global_rect())
	var cue: Rect2 = h.tip.get_parent().get_global_rect()
	var floor_tip := root.get_canvas_transform() * Vector2(590, 1370)
	expect(not h.blocks_world(floor_tip) and floor_tip.y < cue.position.y, "floor tip stays above the cue and tappable")
	expect(memo.position.y - cue.end.y >= 18, "cue clears memo")
	expect(memo.end.y <= h.dock.global_position.y and h.tray.global_position.y - memo.end.y >= 18, "memo clears dock and tray")
	var tray: Rect2 = h.tray.get_global_rect()
	var edge := tray.position.x
	for i in h.dock_buttons.size():
		var tab: Button = h.dock_buttons[i]
		var rect := tab.get_global_rect()
		var icon: TextureRect = tab.get_child(0)
		var badge: Panel = h.dock_dots[i]
		expect(rect.position.x - edge >= (24 if i == 0 else 14), "tray padding and tab gutters")
		# The held sprite grows around its bottom pivot while rising above the rim.
		var held_top: float = icon.global_position.y - h.TAB_LIFT - icon.pivot_offset.y * (h.TAB_SCALE - 1.0)
		expect(minf(held_top, badge.global_position.y) - memo.end.y >= 18, "held tab art and pip clear quest")
		edge = rect.end.x
	expect(tray.end.x - edge >= 24 and is_equal_approx(tray.get_center().x, center), "centered tray with right padding")

	# Exercise each reveal width synchronously, then restore the actual unlocks.
	for count in range(1, h.dock_buttons.size() + 1):
		for i in h.dock_buttons.size():
			h.dock_buttons[i].visible = i < count
		h.layout_tabs()
		tray = h.tray.get_global_rect()
		var first: Rect2 = h.dock_buttons[0].get_global_rect()
		var last: Rect2 = h.dock_buttons[count - 1].get_global_rect()
		expect(is_equal_approx(tray.get_center().x, center) and is_equal_approx(first.position.x - tray.position.x, 26.0)
			and is_equal_approx(tray.end.x - last.end.x, 26.0), "centered tray with %d unlocked tabs" % count)
	h.reveal_features()

func test_reset(temp_save: String) -> void:
	# Reuse the real persistence path with a disposable file, never the player's save.
	game.data.path = temp_save
	game.data.persist = true
	game.data.save()
	var temp := FileAccess.open(temp_save + ".tmp", FileAccess.WRITE)
	expect(temp != null, "can seed a stale temporary save")
	if temp != null:
		temp.store_string("{}")
		temp.close()
	var old_coins: int = game.data.coins
	game.visit(3)
	game.zoom_at(Vector2(540, 960), 1.45)
	game.drop_tip(Vector2(420, 850))
	click(game.hud.story_button.get_global_rect().get_center())
	press(game.hud.sub_card, "Reset Save (Dev)")
	if not is_instance_valid(game.hud.sub_card):
		expect(false, "the Story reset confirmation opens")
		return
	expect(game.hud.sub_card.get_children().filter(func(n): return n is Button).size() == 2,
		"reset confirmation has only two buttons")
	var focused := root.gui_get_focus_owner() as Button
	expect(focused != null and focused.text == "Cancel", "confirmation initially focuses Cancel")
	press(game.hud.sub_card, "Cancel")
	expect(game.data.story_step == 10 and game.data.coins == old_coins and FileAccess.file_exists(temp_save)
		and is_instance_valid(game.hud.sub_card) and game.hud.sub_card.get_children().any(func(n): return n is Button and n.text == "Replay epilogue"),
		"Cancel preserves disk and progress and returns to the Story Journal")
	press(game.hud.sub_card, "Reset Save (Dev)")
	press(game.hud.sub_card, "Restart from Day 1")
	for suffix in ["", ".tmp", ".bak"]:
		expect(not FileAccess.file_exists(temp_save + suffix), "reset deletes old save copy " + suffix)
	var defaults := Save.new(false)
	expect(game.data.story_step == 0 and game.data.story_xp == 0 and game.data.story_pending == 0
		and game.data.customers_served == 0 and not game.data.mochi_petted, "reset restores unseen Prologue and clears story progress")
	expect(game.data.coins == defaults.coins and game.data.decor == defaults.decor
		and game.data.staff == defaults.staff and game.data.stock == defaults.stock, "reset restores wallet, decor, crew and stock")
	expect(game.data.board == defaults.board and game.data.crates == defaults.crates and game.data.bag.is_empty()
		and game.data.parts.is_empty() and game.data.recipes.is_empty() and game.data.crate_ready.is_empty()
		and game.data.cafe_rating == 0, "reset clears research and delivery progress")
	expect(game.data.expenses == defaults.expenses and game.data.tabs_ever_settled == 0
		and game.data.offline_coins == 0 and game.data.offline_seconds == 0, "reset restores default tabs and clears idle earnings")
	expect(game.current_room == 1 and game.rooms[1].props.size() == 3 and not game.room_open(2) and not game.room_open(3)
		and game.rooms[1].actors.get_child_count() == 0 and game.tip_coins.is_empty()
		and game.zoom_target == 1.0 and game.saved_views.is_empty(), "reset rebuilds Day 1 rooms and removes old actors, tips and camera views")
	expect(game.hud.sub_card == null and is_instance_valid(game.hud.dialogue_card)
		and game.hud.dialogue_speaker.text == "Mina" and game.hud.dialogue_index == 0 and game.hud.dialogue_lines == game.story.SCENES[0],
		"Story reset closes the journal and immediately plays the first Prologue line")
	press(game.hud.dialogue_card, "Skip")
	var read_back := Save.new(true, temp_save)
	expect(read_back.coins == defaults.coins and read_back.decor == defaults.decor and read_back.story_pending == -1,
		"completing the new Prologue persists only fresh progress")

	click(game.hud.interactions[1].get_global_rect().get_center())
	press(game.hud.pane, "Reset Save (Dev)")
	press(game.hud.sub_card, "Cancel")
	expect(game.hud.page == 4 and game.hud.sub_card == null and FileAccess.file_exists(temp_save),
		"Cancel from Theme returns to the picker without deleting the save")
	press(game.hud.pane, "Reset Save (Dev)")
	press(game.hud.sub_card, "Restart from Day 1")
	expect(game.hud.page == -1 and game.hud.sub_card == null and game.data.story_pending == 0
		and game.hud.dialogue_lines == game.story.SCENES[0] and game.theme_pack.active_id == Themes.DEFAULT
		and not FileAccess.file_exists(temp_save), "Theme reset closes both layers, keeps the theme and replays the Prologue")
	game.data.persist = false
	for suffix in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(temp_save + suffix): DirAccess.remove_absolute(temp_save + suffix)

func run() -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(450, 800)
	root.content_scale_size = Vector2i(1080, 1920)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	if FileAccess.file_exists(PREFS_QA): DirAccess.remove_absolute(PREFS_QA)
	game = Main.instantiate()
	game.data = Save.new(false)
	game.theme_pack.prefs_path = PREFS_QA
	game.tutorial_mode = game.TutorialMode.BYPASS
	root.add_child(game)
	await process_frame
	expect(game.hud.is_overlay_open() and game.hud.dialogue_speaker.text == "Mina", "fresh save opens the prologue automatically")
	game.sfx.awaiting_gesture = true
	game.sfx.update_music()
	touch(0, Vector2(25, 400), true)
	expect(game.sfx.awaiting_gesture, "the touch down does not wake WebAudio before Safari activation")
	touch(0, Vector2(25, 400), false)
	expect(not game.sfx.awaiting_gesture and game.hud.dialogue_index == 0, "the first touch release reaches audio even with the Prologue open")
	if DisplayServer.get_name() != "headless":
		expect(game.sfx.music.playing and game.sfx.music.stream is AudioStreamWAV, "the first release starts the pre-rendered looping music stream")
	await capture("prologue")
	press(game.hud.dialogue_card, "Next  ›")
	expect(game.hud.dialogue_speaker.text == "Mochi", "Next advances to the tabby portrait")
	press(game.hud.dialogue_card, "Next  ›")
	press(game.hud.dialogue_card, "Continue")
	expect(game.data.story_pending == -1 and not game.hud.is_overlay_open(), "Continue records prologue completion")
	click(game.hud.story_button.get_global_rect().get_center())
	var journal_rows: Array = game.hud.sub_card.get_children().filter(func(n): return n is Panel)
	expect(journal_rows.size() == 4 and journal_rows[1].get_children().any(func(n): return n is Button and n.disabled), "journal opens with later chapters locked")
	await capture("journal")
	press(journal_rows[0], "Replay")
	expect(game.hud.dialogue_speaker.text == "Mina", "chapter one is replayable")
	press(game.hud.dialogue_card, "Skip")
	expect(game.data.story_step == 0 and game.data.story_pending == -1, "replay and skip do not reset story progress")
	expect(game.rooms[0].props.has("sleeping_tabby"), "Mochi is present without buying the bench")
	if DisplayServer.get_name() != "headless":
		expect(game.sfx.music.playing, "pre-rendered café loop runs on its own player")
		game.toggle_sound()
		expect(not game.sfx.music.playing, "mute stops the background stream")
		game.toggle_sound()
		expect(game.sfx.music.playing, "unmute resumes music")
	expect(game.current_room == 1 and game.rooms[1].props.size() == 3, "the Main Mart begins with only the snack shelf, checkout and manager")
	expect(not game.hud.is_overlay_open(), "no permanent bottom panel")
	expect(game.data.expenses.size() == 9, "nine fictional clipboard tabs")
	expect(game.theme_pack.active_id == Themes.DEFAULT and game.theme_pack.color("surface") == Color("#FFF8EE"), "the approved theme supplies its palette")
	check_hud_spacing()
	await capture("starter")
	if OS.get_cmdline_user_args().has("--capture") and DisplayServer.get_name() != "headless":
		var f11 := InputEventKey.new()
		f11.keycode = KEY_F11
		f11.pressed = true
		root.push_input(f11, true)
		await create_timer(0.32).timeout
		expect(root.mode == Window.MODE_FULLSCREEN, "F11 switches the preview to fullscreen")
		root.push_input(f11, true)
		await create_timer(0.32).timeout
		expect(root.mode == Window.MODE_WINDOWED and root.size == Vector2i(450, 800), "F11 restores the 450×800 preview")

	var theme_button: Button = game.hud.interactions[1]
	click(theme_button.get_global_rect().get_center())
	expect(game.hud.page == 4 and game.hud.list.get_child_count() == 7, "Settings & Themes opens sound, lighting, 4 theme cards, and note")
	var coins: int = game.data.coins
	expect(not game.theme_pack.activate("norse_tavern"), "unshipped themes cannot be activated")
	expect(game.theme_pack.activate("sunset_neighborhood") and game.theme_pack.active_id == "sunset_neighborhood", "Golden Sunset theme activates live")
	expect(game.theme_pack.activate("cyberpunk_night_shift") and game.theme_pack.active_id == "cyberpunk_night_shift", "Cyberpunk Night Shift theme activates live")
	expect(game.theme_pack.activate(Themes.DEFAULT), "Cozy Mart default theme restores cleanly")
	expect(game.data.coins == coins and game.current_room == 1, "themes do not change money or room")
	await capture("themes")
	game.hud.close_page()

	click_world(game.rooms[1].doorway("staff_passage").get_center())
	expect(game.hud.page == 0 and game.current_room == 1, "locked staff passage opens Decor")
	game.hud.close_page()
	click(game.hud.room_buttons[1].get_global_rect().get_center())
	expect(game.hud.page == 0 and game.current_room == 1, "cycling to a locked room opens Decor")
	game.hud.close_page()

	for i in 8: mouse(Vector2(540, 960), true, MOUSE_BUTTON_WHEEL_UP)
	expect(is_equal_approx(game.zoom_target, 1.45), "wheel zoom clamps at 1.45×")
	var before: Vector2 = game.camera_target
	mouse(Vector2(540, 965), true)
	move_mouse(Vector2(720, 995), Vector2(180, 30))
	mouse(Vector2(720, 995), false)
	expect(game.camera_target.x < before.x, "mouse drag pans the room")
	for i in 8: mouse(Vector2(540, 960), true, MOUSE_BUTTON_WHEEL_DOWN)
	expect(is_equal_approx(game.zoom_target, 1.0), "wheel zoom clamps at 1×")
	touch(0, Vector2(425, 960), true)
	touch(1, Vector2(640, 960), true)
	drag(1, Vector2(704, 960))
	touch(1, Vector2(704, 960), false)
	touch(0, Vector2(425, 960), false)
	expect(game.zoom_target > 1.25 and not game.pinching, "two-finger pinch zooms without a tap")
	before = game.camera_target
	touch(0, Vector2(640, 960), true)
	drag(0, Vector2(670, 960))
	touch(0, Vector2(670, 960), false)
	expect(game.camera_target.x < before.x, "one-finger drag pans independently of mouse emulation")
	game.zoom_at(Vector2(540, 960), 1.0)
	await create_timer(0.4).timeout

	root.size = Vector2i(450, 975)
	await process_frame
	var tall: Vector2 = root.get_visible_rect().size
	if DisplayServer.get_name() != "headless":
		expect(tall.y > 2300 and is_equal_approx(tall.x, 1080.0), "19.5:9 extends vertical space without narrowing the scene")
	expect(game.hud.quest.get_global_rect().end.y <= game.hud.dock.global_position.y, "the thumb-zone quest strip sits cleanly above the bottom dock")
	check_hud_spacing()
	await capture("tall")
	root.size = Vector2i(450, 800)
	await process_frame

	connected_door(1, "automatic_entrance", 0)
	connected_door(0, "automatic_entrance", 1)
	Engine.time_scale = 5.0
	var timeout := Time.get_ticks_msec() + 7000
	while (game.line.is_empty() or not game.line[0].at_register) and Time.get_ticks_msec() < timeout:
		await process_frame
	expect(not game.line.is_empty() and game.line[0].at_register, "a shopper browses, then walks to checkout")
	if not game.line.is_empty():
		var guest: Node = game.line[0]
		var children := guest.get_child_count()
		guest.say("hot_food")
		expect(guest.get_child_count() == children + 1 and guest.get_child(-1) is Panel,
			"customer chatter adds a nonblocking world bubble")
		var at: Vector2 = game.line[0].bubble.get_global_rect().get_center()
		click_world(at)
		expect(game.data.customers_served == 1 and game.combo == 1, "the in-world coin bubble scans checkout")
	var tip_at := Vector2(545, 1100)
	var pocket: int = game.data.coins
	game.drop_tip(tip_at)
	click_world(tip_at)
	click_world(tip_at)
	expect(game.data.coins == pocket + 25, "a tappable tip pays 25 coins only once")
	game.data.customers_served = 3
	game.hud.update_live()
	await capture("claim")
	claim_story()
	click(game.hud.quest.get_global_rect().get_center())
	expect(game.hud.page == 0 and game.data.story_step == 1, "an unready quest guides without paying")
	game.hud.close_page()
	game.data.stock[0] = 0
	game.update_stock()
	var badge: Control = game.rooms[1].shelves[0].badge
	click_world(badge.get_global_rect().get_center())
	expect(game.data.stock[0] == game.capacity(), "the low-stock badge restocks the shelf")

	game.data.coins = 10000
	for i in game.DECOR.size(): game.buy_decor(i)
	claim_story()
	for i in game.STAFF.size():
		game.buy_staff(i)
		game.buy_staff(i)
	expect(game.rooms[1].shelves.size() == 8 and game.data.decor.count(true) == 13, "all fixture purchases populate the stages")
	expect(game.data.staff == [2, 2, 2, 2], "all staff hire and train")
	var helper: Sprite2D = game.rooms[1].props.helper
	expect(helper.position.x == 0.0 and helper.global_position.x == 895.0, "helper moves left of the jar")
	var manager: Sprite2D = game.rooms[1].props.manager
	expect(is_equal_approx(manager.texture.get_height() * manager.scale.y, 131.0 * 1.18), "chibi height is boosted without moving the feet")
	await create_timer(0.65).timeout
	await capture("upgraded")
	var served: int = game.data.customers_served
	timeout = Time.get_ticks_msec() + 7000
	while game.data.customers_served == served and Time.get_ticks_msec() < timeout:
		await process_frame
	expect(game.data.customers_served > served, "helper auto-scans")

	connected_door(1, "automatic_entrance", 0)
	coins = game.data.coins
	expect(hit_art(0, "sleeping_tabby") and game.data.coins == coins + 25, "tapping the cat pays a bonus")
	claim_story()
	expect(game.hud.dialogue_speaker.text == "Night-Shift Nurse" and game.story.chapter() == 1, "finishing chapter one unlocks the Nurse scene")
	press(game.hud.dialogue_card, "Skip")
	await capture("street")
	connected_door(0, "automatic_entrance", 1)
	connected_door(1, "ramen_passage", 2)
	expect(game.rooms[2].cafe_seats.size() == 4, "all four tables are occupied")
	for i in range(1, 5):
		var table_sprite: Sprite2D = game.rooms[2].props["ramen_table_%d" % i]
		var seat: Sprite2D = game.rooms[2].props["seated_customer_%d" % i]
		expect(seat.global_position.y == table_sprite.global_position.y + 18 and seat.get_parent().get_index() > table_sprite.get_parent().get_index(),
			"a diner anchors 18 pixels in front of each table")
	coins = game.data.coins
	game.cafe_tips()
	expect(game.data.coins > coins and game.data.cafe_rating > 0, "cafe guests generate tips and rating")
	await capture("cafe")
	connected_door(2, "ramen_passage", 1)
	connected_door(1, "staff_passage", 3)
	var crates: int = game.data.crates
	expect(hit_art(3, "token_crate_1") and game.data.crates == crates + 1, "golden crates grant free R&D crates")
	game.claim_delivery("token_crate_1")
	expect(game.data.crates == crates + 1, "crates have an independent cooldown")
	await capture("dock")
	connected_door(3, "staff_passage", 1)

	game.hud.open_page(2)
	game.open_crate()
	expect(not game.data.board[0].is_empty() and game.data.board.size() == 12, "4×3 research board accepts free crates")
	for key in game.INGREDIENTS:
		game.data.board[0] = key
		game.data.board[1] = key
		game.pick_ingredient(0)
		game.pick_ingredient(1)
	expect(game.data.recipes.size() == 4, "matching pairs unlock all four recipes")
	game.hud.close_page()
	claim_story()
	claim_story()
	claim_story()
	expect(game.story.chapter() == 2 and game.hud.dialogue_speaker.text == "Leo", "chapter three opens with Leo")
	press(game.hud.dialogue_card, "Skip")
	claim_story()
	game.data.customers_served = maxi(game.data.customers_served, 15)
	game.hud.update_live()
	claim_story()
	expect(game.story.chapter() == 3 and game.hud.dialogue_speaker.text == "Food Blogger Claire", "chapter four opens with Claire")
	press(game.hud.dialogue_card, "Skip")
	expect(not game.story.ready(), "the last chapter needs a settled tab")
	await process_frame
	await capture("research")
	game.hud.open_page(3)
	var lease: Dictionary = game.data.expenses.back()
	expect(lease.notice == 26 and lease.day == 31, "lease notice and due date remain distinct")
	game.hud.detail(lease)
	var panel: Panel = game.hud.sub_card
	for child in panel.get_children():
		if child is Button and child.text == "Hold to peek":
			child.button_down.emit()
			expect(panel.get_children().any(func(n): return n is Label and n.text == lease.note), "holding reveals the private note")
			child.button_up.emit()
			expect(not panel.get_children().any(func(n): return n is Label and n.text == lease.note), "releasing hides the private note")
	game.hud.preview(lease)
	await capture("alert")
	game.hud.close_sub()
	game.hud.add_tab()
	var fields: Array = game.hud.sub_card.get_children().filter(func(n): return n is LineEdit)
	fields[0].text = "Window Display Supplies"
	fields[1].text = "130"
	fields[2].text = "24"
	fields[3].text = "Spare price tags"
	for child in game.hud.sub_card.get_children():
		if child is Button and child.text == "Save tab":
			child.pressed.emit()
			break
	expect(game.data.expenses.size() == 10, "a fictional custom tab can be saved")
	crates = game.data.crates
	coins = game.data.coins
	game.settle(lease)
	game.settle(lease)
	expect(lease.settled and game.fever >= 15.0 and game.data.coins == coins + 200 and game.data.crates == crates + 2, "settling an authored tab starts 15s Fever and grants balanced rewards")
	expect(game.hud.dialogue_speaker.text == "Mina" and game.hud.dialogue_lines.size() == 1, "settling triggers Mina's one-bubble cheer")
	press(game.hud.dialogue_card, "Continue")
	var added: Dictionary = game.data.expenses.back()
	game.hud.detail(added)
	press(game.hud.sub_card, "Edit")
	fields = game.hud.sub_card.get_children().filter(func(n): return n is LineEdit)
	expect(fields[0].text == added.title and fields[3].secret and fields[3].text == added.note, "Edit prefills all fields and masks the private note")
	fields[0].text = "Shelf Labels"
	fields[1].text = "225"
	fields[2].text = "32"
	fields[3].text = "Check the drawer"
	press(game.hud.sub_card, "Save tab")
	expect(added.amount == 130 and game.hud.sub_card.get_children().any(func(n): return n is Label and n.text.begins_with("Enter a name")), "invalid monthly days do not change the tab")
	fields[2].text = "31"
	press(game.hud.sub_card, "Save tab")
	expect(added.title == "Shelf Labels" and added.amount == 225 and added.day == 31 and added.notice == 31 and added.note == "Check the drawer", "editing updates all four Clipboard fields")
	press(game.hud.sub_card, "Edit")
	await capture("clipboard-edit")
	press(game.hud.sub_card, "Close")
	game.hud.detail(added)
	press(game.hud.sub_card, "Delete")
	press(game.hud.sub_card, "Keep tab")
	expect(game.data.expenses.size() == 10, "deletion can be canceled")
	press(game.hud.sub_card, "Delete")
	press(game.hud.sub_card, "Delete tab")
	expect(game.data.expenses.size() == 9 and not game.data.expenses.has(added), "confirmed deletion removes only the chosen tab")
	game.hud.close_page()
	claim_story()
	claim_story()
	expect(game.story.complete() and game.hud.dialogue_speaker.text == "Mina", "Gold Rank awards the final quest and epilogue")
	press(game.hud.dialogue_card, "Skip")
	var now := int(Time.get_unix_time_from_system())
	coins = game.data.coins
	game.accrue_offline(now - 59, now)
	expect(game.data.coins == coins, "offline income starts at 60 seconds")
	var ratings: Vector3i = game.pillars()
	game.accrue_offline(now - 60, now)
	expect(game.data.coins == coins + floori((ratings.x + ratings.y) / 5.0), "one minute scales with Facility and Service")
	game.acknowledge_offline()
	coins = game.data.coins
	game.accrue_offline(now - 40000, now)
	var idle_pay := floori(480.0 * (ratings.x + ratings.y) / 5.0)
	expect(game.data.offline_seconds == 28800 and game.data.coins == coins + idle_pay, "offline earnings are capped at eight hours")
	game.offer_offline()
	expect(game.hud.resume_modal, "the credited earnings are summarized in Welcome Back")
	await capture("welcome-back")
	press(game.hud.sub_card, "Back to the mart")
	expect(game.data.coins == coins + idle_pay and game.data.offline_coins == 0, "dismissing the receipt does not re-award earnings")
	var restored := Save.new(false)
	restored.restore({"coins": game.data.coins, "decor": game.data.decor, "staff": game.data.staff,
		"stock": game.data.stock, "board": game.data.board, "crates": game.data.crates,
		"recipes": game.data.recipes, "expenses": game.data.expenses, "crate_ready": game.data.crate_ready})
	expect(restored.expenses.size() == 9 and restored.expenses[8].settled and restored.recipes.size() == 4 and
		restored.decor.count(true) == 13 and restored.crate_ready.has("token_crate_1"), "clipboard, fixtures, R&D and crate cooldown round-trip")
	var temp_save := "user://cozy_qa_%s.json" % Time.get_ticks_usec()
	var written := Save.new(true, temp_save)
	written.coins = game.data.coins
	written.expenses = []
	written.story_step = game.data.story_step
	written.story_xp = game.data.story_xp
	written.story_pending = -1
	written.mochi_petted = true
	written.tabs_ever_settled = 1
	written.save()
	written.coins += 17
	written.save()
	written.coins += 21
	written.save()
	var read_back := Save.new(true, temp_save)
	expect(read_back.coins == game.data.coins + 38, "three filesystem saves rotate and reload correctly")
	expect(read_back.expenses.is_empty(), "deleting even the last default tab survives reload")
	expect(read_back.story_step == 10 and read_back.story_xp == game.data.story_xp and read_back.story_pending == -1
		and read_back.mochi_petted and read_back.tabs_ever_settled == 1 and read_back.last_played_unix > 0, "story, timestamps and progress milestones persist")
	var resumed: Node = Main.instantiate()
	resumed.data = Save.new(false)
	resumed.theme_pack.prefs_path = PREFS_QA
	resumed.data.restore({"last_played_unix": int(Time.get_unix_time_from_system()) - 60, "story_pending": -1})
	root.add_child(resumed)
	expect(resumed.data.coins >= 152 and resumed.hud.resume_modal, "booting a returning save credits idle earnings and opens Welcome Back")
	resumed.sfx.set_enabled(false)
	root.remove_child(resumed)
	resumed.queue_free()
	var payload: Variant = JSON.parse_string(FileAccess.get_file_as_string(temp_save))
	expect(payload is Dictionary and not payload.has("theme"), "gameplay save never stores theme selection")
	test_v9_megahook()
	test_reset(temp_save)
	expect(game.data.tickets == 2 and game.data.gacha_pulls == 0 and game.data.store_stars == 1.0, "reset clears all v9 Mega-Hook fields")
	await test_v11_1()
	game.sfx.set_enabled(false)
	root.remove_child(game)
	game.queue_free()
	await process_frame
	expect(await test_guided_ftue(), "the guided test suite reaches its final checkpoint")
	game.hud.close_page()
	game.set_process(false)
	game.sfx.set_enabled(false)
	if DisplayServer.get_name() != "headless":
		# Let the audio mix thread release the last short cue before teardown.
		await create_timer(0.30, true, false, true).timeout
	await process_frame
	print("Rush Mart cozy playtest: ", "PASS" if failures == 0 else "%d failures" % failures)
	quit(0 if failures == 0 else 1)

func test_v9_megahook() -> void:
	# 1. Daily check-in + Golden Tickets
	var before_tickets: int = game.data.tickets
	expect(game.events.daily_ready(), "daily check-in starts ready")
	var daily: Dictionary = game.events.claim_daily()
	expect(not daily.is_empty() and game.data.tickets == before_tickets + int(daily.tickets) and not game.events.daily_ready(),
		"claiming daily check-in awards tickets and marks today claimed")
	# 2. Menu Mastery 5-star upgrade
	var coffee_before: int = game.menu.stars("hot_coffee")
	game.data.coins += 500
	expect(game.menu.upgrade("hot_coffee"), "can upgrade Midnight Brew Coffee star level")
	expect(game.menu.stars("hot_coffee") == coffee_before + 1, "menu star increments after upgrade")
	# 3. Codex discovery & memento
	var rec1: Dictionary = game.codex.record_visit("night_nurse")
	expect(rec1.new_discovery and game.codex.is_discovered("night_nurse"), "first visit discovers regular in Codex")
	game.codex.record_visit("night_nurse")
	var rec3: Dictionary = game.codex.record_visit("night_nurse")
	expect(rec3.new_memento and game.codex.has_memento("night_nurse"), "3rd visit unlocks collectible Memento")
	# 4. Gachapon 5x pull + pity + Mochi outfit equip
	game.data.tickets += 5
	var pulled: Array = game.gacha.pull(5, false)
	expect(pulled.size() == 5 and game.data.gacha_pulls >= 5, "5x Gachapon pull returns 5 prizes and updates count")
	expect(game.data.mochi_outfits.size() + game.data.charms.size() >= 1, "5-pull pity guarantees at least one Rare+ outfit or charm")
	if not game.data.mochi_outfits.is_empty():
		game.gacha.equip_outfit(game.data.mochi_outfits[0])
		expect(game.data.equipped_outfit == game.data.mochi_outfits[0], "equipping Mochi outfit persists")
	# 5. Scooter Delivery Order pack completion
	game.events.spawn_delivery()
	expect(game.events.delivery_active and game.events.delivery_items.size() == 3, "delivery spawns 3 requested items")
	var deliv_tickets: int = game.data.tickets
	var req_items: Array = game.events.delivery_items.duplicate()
	for item_id: String in req_items:
		expect(game.events.pack_delivery_item(item_id), "packing requested delivery item succeeds")
	expect(not game.events.delivery_active and game.data.deliveries_done >= 1 and game.data.tickets == deliv_tickets + 1,
		"completing delivery pays reward and awards 1 Golden Ticket")
	# 6. Mystery Food Critic review
	var review: Dictionary = game.events.evaluate_critic_review()
	expect(float(review.stars) >= 1.0 and game.data.store_stars >= float(review.stars), "Food Critic evaluates and saves store star rating")
	# 7. Mochi Lucky Fever
	game.events.mochi_fever_ready = true
	expect(game.events.trigger_mochi_fever() and game.fever >= 19.5 and game.data.fevers_triggered >= 1,
		"Mochi Lucky Fever activates 20s Rush Hour")
	# 8. Open Book (all 4 tabs) & Gacha + verify v10/v11 guarantees
	for ing: String in game.INGREDIENTS:
		expect(game.theme_pack.texture("ui/tokens/token_" + ing + ".png") != null, "R&D token %s is bundled inside shipped theme" % ing)
	expect(not game.hud.blocks_world(root.get_canvas_transform() * Vector2(590, 1370)), "real floor tip drop zone is clear of the bottom Quest Strip")
	expect(game.idle_rate_per_min() == maxi(1, roundi(game.base_idle_rate_per_min())), "HUD C/min ticker matches offline idle rate formula")
	# v11: Street Promote, 24/7 Lighting Cycle, Regular Side-Quests, Stealth .ics Calendar Export
	game.promo_wait = 0.0
	expect(game.street_promote() and game.data.promos_used >= 1 and game.promo_wait > 0.0, "Street Promote calls shoppers and starts cooldown")
	game.data.lighting_mode = 3
	game.snap_lighting()
	expect(game.visual_atmosphere().label == "Night" and game.visual_atmosphere().wash.a > 0.05, "Midnight lighting mode paints the Night atmosphere")
	game.data.lighting_mode = 0
	game.snap_lighting()
	game.data.coffees_2star_served = 3
	expect(game.side_quests.claim("nurse_brew") and game.side_quests.is_claimed("nurse_brew"), "Regular Side-Quest can be claimed for permanent perk")
	var ics_text: String = game.Calendar.build_ics(game.data.expenses)
	expect(ics_text.contains("BEGIN:VCALENDAR") and ics_text.contains("RRULE:FREQ=MONTHLY") and ics_text.contains("Store Check-In #01")
		and not ics_text.contains("Store Power & Coolers"), "stealth .ics export builds anonymous monthly reminders by default")
	expect(not ics_text.contains("Keep the cold aisle running."), "stealth .ics export never leaks private manager notes")
	game.hud.open_page(5)
	expect(game.hud.page == 5, "Collection Book opens cleanly")
	game.hud.book_tab = 1
	game.hud.rebuild()
	game.hud.book_tab = 2
	game.hud.rebuild()
	game.hud.book_tab = 3
	game.hud.rebuild()
	game.hud.open_page(6)
	expect(game.hud.page == 6, "Gachapon page opens cleanly")
	game.hud.close_page()

func wait_for(condition: Callable, seconds := 8.0) -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000.0)
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await process_frame
	return condition.call()

func shoppers() -> int:
	return game.line.size() + game.browsing.size()

func uid_lines(ics: String) -> Array[String]:
	var found: Array[String] = []
	for line: String in ics.split("\r\n"):
		if line.begins_with("UID:"): found.append(line)
	return found

## v11.1 hardening regressions. Starts from the fresh Day-1 game left by test_reset().
func test_v11_1() -> void:
	if is_instance_valid(game.hud.dialogue_card): press(game.hud.dialogue_card, "Skip")
	expect(str(ProjectSettings.get_setting("application/config/version")) == "12.1.0", "project version is 12.1.0")
	expect(game.sfx.channels.size() == 3 and game.sfx.SFX_CHANNELS == 3, "sound cues use a pool of three channels")

	# 1. Queue capacity: extra spawns and promos never create a 4th shopper.
	expect(game.QUEUE_SLOTS.size() == 3 and shoppers() == 0, "the queue has three slots and starts empty")
	var spawned := 0
	for i in 6:
		if game.spawn_shopper() != null: spawned += 1
	expect(spawned == 3 and shoppers() == 3, "six unattended spawns produce only three shoppers")
	var pocket: int = game.data.coins
	var promos: int = game.data.promos_used
	game.promo_wait = 0.0
	expect(game.street_promote() and shoppers() == 3 and game.data.coins == pocket + 20
		and game.data.promos_used == promos + 1 and is_equal_approx(game.promo_wait, 6.0), "a promo on a full queue pays the +20 C Promo Tip and spawns nobody")
	var peak := 0
	var deadline := Time.get_ticks_msec() + 12000
	while not (game.line.size() == 3 and game.line[0].at_register) and Time.get_ticks_msec() < deadline:
		peak = maxi(peak, shoppers())
		await process_frame
	expect(game.line.size() == 3 and game.line[0].at_register and peak <= 3, "all three shoppers reach the queue and it never exceeds three")
	game.spawn_wait = 9999.0
	expect(game.spawn_shopper() == null, "a full queue refuses another shopper")
	var extra: Node = Customer.new()
	game.rooms[1].actors.add_child(extra)
	extra.setup(game.theme_pack, "customer_1", "icon_ramen", false, false)
	extra.position = game.entrance()
	game.line.append(extra)
	game.align_line()
	expect(extra.position == game.entrance() and not extra.at_register, "align_line ignores a 4th entry instead of indexing past the queue slots")
	game.line.erase(extra)
	extra.queue_free()
	expect(await wait_for(func(): return game.line[0].at_register), "the first shopper is back at the register")

	# 2. Fifth promo on empty stock spends nothing and leaves existing shoppers alone.
	game.scan()
	expect(await wait_for(func(): return game.line.size() == 2 and game.line[0].at_register), "the queue closes up after a checkout")
	game.spawn_wait = 9999.0
	for i in game.data.stock.size(): game.data.stock[i] = 0
	game.data.promos_used = 4
	game.promo_wait = 0.0
	pocket = game.data.coins
	var vip_before: Array = game.line.map(func(c): return c.vip)
	expect(not game.street_promote() and game.data.promos_used == 4 and game.promo_wait == 0.0
		and game.data.coins == pocket and shoppers() == 2, "a promo with empty shelves spends no cooldown, promo count or VIP wave")
	expect(game.line.map(func(c): return c.vip) == vip_before, "a failed VIP-wave promo never turns a waiting shopper VIP")
	# Checkout guard: nothing on the shelf means no sale.
	var served: int = game.data.customers_served
	game.scan()
	expect(game.data.customers_served == served and game.data.coins == pocket and game.data.stock[0] == 0
		and game.reserved_stock[0] == 0 and game.line.size() == 1, "checkout with an empty shelf neither pays nor drives stock negative")
	game.data.stock[0] = game.capacity()
	vip_before = game.line.map(func(c): return c.vip)
	expect(game.street_promote() and game.data.promos_used == 5 and is_equal_approx(game.promo_wait, 6.0), "the 5th promo works once shelves are restocked")
	var invited: Node = game.shopper
	expect(invited != null and invited.vip and game.browsing.has(invited) and game.line.map(func(c): return c.vip) == vip_before,
		"the VIP wave makes only the newly spawned shopper VIP")
	if invited != null:
		expect(is_equal_approx(invited.avatar.texture.get_height() * invited.avatar.scale.y, 131.0 * 1.18), "the VIP is sized as a VIP when created")
	for i in game.data.stock.size():
		expect(game.reserved_stock[i] >= 0 and game.reserved_stock[i] <= game.data.stock[i] and game.data.stock[i] <= game.capacity(),
			"reserved <= stock <= capacity holds for shelf %d" % i)

	# 3. Reset while a shopper is mid-browse: the old coroutine must not touch the new game.
	expect(await wait_for(func(): return is_instance_valid(invited) and invited.bubble.visible), "the invited shopper starts browsing")
	game.events.mochi_fever_ready = true
	game.rooms[0].refresh_mochi_visuals()
	expect(is_instance_valid(game.rooms[0].mochi_fever_tag) and game.rooms[0].mochi_fever_tag.visible, "Mochi shows FEVER READY! before the reset")
	var generation: int = game.session_generation
	expect(game.reset_save() and game.session_generation == generation + 1, "reset starts a new session generation")
	expect(not (is_instance_valid(game.rooms[0].mochi_fever_tag) and game.rooms[0].mochi_fever_tag.visible) and not game.events.mochi_fever_ready,
		"reset clears Mochi's FEVER READY! tag")
	expect(game.reserved_stock == [0, 0, 0, 0, 0, 0, 0, 0] and shoppers() == 0, "reset clears reservations and shoppers")
	if is_instance_valid(game.hud.dialogue_card): press(game.hud.dialogue_card, "Skip")
	var fresh: Node = game.spawn_shopper()
	expect(fresh != null and game.reserved_stock[0] == 1, "the fresh game reserves stock for its own shopper")
	game.drop_tip(Vector2(600, 1350))
	await create_timer(1.4).timeout
	expect(game.reserved_stock[0] == 1 and game.reserved_stock.count(0) == 7 and game.browsing == [fresh] and game.shopper == fresh
		and game.tip_coins.size() == 1, "the pre-reset browse coroutine leaves the fresh reservation, shopper and tips untouched")

	# 5. Starter shop serves 2-star coffee from the counter without the Grocery Cabinet.
	expect(not game.data.decor[3] and not game.rooms[1].shelves.has(1), "the Grocery Cabinet is not installed")
	expect(game.menu.serving_station("hot_coffee", [0]) == 0 and game.menu.serving_station("iced_drink", [0]) == -1
		and game.menu.available_items().any(func(item): return item.id == "hot_coffee"), "coffee is a Day-1 counter item for shoppers and deliveries")
	game.data.menu_stars["hot_coffee"] = 2
	expect(game.codex.is_unlocked(game.codex.by_id("night_nurse")), "2-star coffee unlocks the Night-Shift Nurse")
	var nurse_request: Dictionary = game.side_quests.REQUESTS[0]
	var coffee_served := false
	for attempt in 80:
		var guest: Node = game.spawn_shopper()
		if guest == null: break
		guest.motion.kill()
		guest.steps.kill()
		game.browsing.erase(guest)
		if guest.menu_item_id != "hot_coffee":
			game.reserved_stock[guest.station] -= 1
			guest.queue_free()
			continue
		var shelf_before: int = game.data.stock[0]
		game.line.push_front(guest)
		guest.at_register = true
		game.scan()
		coffee_served = guest.station == 0 and guest.is_fav_order and game.data.stock[0] == shelf_before - 1
		break
	expect(coffee_served and game.data.coffees_2star_served == 1 and game.side_quests.progress(nurse_request) == 1,
		"a starter-shelf coffee order advances the Nurse request")

	# 4. Midnight rules follow the simulated clock, never the lighting look.
	game.data.coffees_2star_served = 3
	expect(game.side_quests.claim("nurse_brew"), "the Nurse request can be claimed")
	var probe: Node = Customer.new()
	probe.setup(game.theme_pack, "customer_3", "icon_coffee", false, false, game.codex.by_id("night_nurse"))
	probe.menu_item_id = "hot_coffee"
	game.fever = 0.0
	game.combo = 0
	game.simulation_phase = 0.15
	game.data.lighting_mode = 3
	game.snap_lighting()
	var day_pay: int = game.checkout_pay(probe)
	expect(game.visual_atmosphere().label == "Night" and not game.is_sim_midnight() and not game.night_owl_bonus("night_nurse")
		and is_equal_approx(game.side_quests.checkout_multiplier(), 1.0) and day_pay == game.menu.sale_price("hot_coffee"),
		"forced Midnight lighting in simulated daylight grants neither the Night Owl bonus nor the Nurse perk")
	game.hud.update_live()
	expect(not game.hud.income_rate_label.text.begins_with("☽"), "no moon tag in simulated daylight")
	game.simulation_phase = 0.80
	game.data.lighting_mode = 1
	game.snap_lighting()
	var night_pay: int = game.checkout_pay(probe)
	expect(game.visual_atmosphere().label == "Day" and game.is_sim_midnight() and game.night_owl_bonus("night_nurse")
		and not game.night_owl_bonus("skateboard_kid") and is_equal_approx(game.side_quests.checkout_multiplier(), 1.05)
		and night_pay == roundi(float(roundi(float(day_pay) * 1.05)) * 1.15) and night_pay > day_pay,
		"simulated midnight grants both bonuses even under Daylight lighting")
	game.hud.update_live()
	expect(game.hud.income_rate_label.text.begins_with("☽"), "the HUD shows a moon tag at simulated midnight")
	expect(game.side_quests.summary_text() == "Day +0% · Midnight +5%", "the Requests header separates Day and Midnight bonuses")
	var owls_night := 0
	var owls_day := 0
	# Pair the random streams so the 65% discovery roll is identical for
	# day and night. Only the simulated clock changes between paired draws.
	for i in 6000:
		seed(120000 + i)
		game.simulation_phase = 0.80
		if game.codex.pick_visitor().id in game.NIGHT_OWLS: owls_night += 1
		seed(120000 + i)
		game.simulation_phase = 0.15
		if game.codex.pick_visitor().id in game.NIGHT_OWLS: owls_day += 1
	randomize()
	expect(owls_night > owls_day, "simulated midnight brings more Night Owls")
	probe.free()
	game.simulation_phase = 0.30
	await process_frame
	await process_frame
	expect(game.simulation_phase > 0.30 and is_equal_approx(game.data.sim_phase, game.simulation_phase), "the store clock keeps advancing under a fixed lighting mode and is saved")
	var clock := Save.new(false)
	clock.restore({"sim_phase": 0.7, "lighting_mode": 2})
	expect(is_equal_approx(clock.sim_phase, 0.7) and clock.lighting_mode == 2, "sim_phase round-trips separately from lighting_mode")
	for theme_id: String in ["sunset_neighborhood", "cyberpunk_night_shift"]:
		expect(game.theme_pack.activate(theme_id), theme_id + " activates")
		for mode in 4:
			game.data.lighting_mode = mode
			game.simulation_phase = 0.77
			game.snap_lighting()
			var wash_alpha: float = game.visual_atmosphere().wash.a
			var combined: float = 1.0 - (1.0 - game.theme_pack.ambient_tint().a) * (1.0 - wash_alpha)
			expect(combined <= 0.401, "%s keeps tint + wash within the cap in lighting mode %d" % [theme_id, mode])
	game.theme_pack.activate(Themes.DEFAULT)
	game.data.lighting_mode = 2
	game.snap_lighting()
	game.data.lighting_mode = 3
	var crossfade: Dictionary = game.visual_atmosphere()
	expect(crossfade.label == "Night" and crossfade.sunset > 0.9 and crossfade.night < 0.1, "switching lighting mode cross-fades instead of snapping")
	game.data.lighting_mode = 0
	game.snap_lighting()
	# Theme choice is stored in its own preferences file.
	expect(game.select_theme("sunset_neighborhood") and FileAccess.file_exists(PREFS_QA) and game.theme_pack.load_pref() == "sunset_neighborhood",
		"choosing a theme writes it to the preferences file")
	var reborn: Node = Main.instantiate()
	reborn.data = Save.new(false)
	reborn.data.story_pending = -1
	reborn.theme_pack.prefs_path = PREFS_QA
	root.add_child(reborn)
	expect(reborn.theme_pack.active_id == "sunset_neighborhood", "the saved theme is restored on boot")
	reborn.sfx.set_enabled(false)
	root.remove_child(reborn)
	reborn.queue_free()
	expect(game.select_theme(Themes.DEFAULT), "the default theme can be selected again")
	DirAccess.remove_absolute(PREFS_QA)

	# 6. Calendar export.
	var long_title := "Café Ünïcode 深夜のラーメン店 — Extra Long Window Display Supplies Tab ✦✦✦ For Folding"
	var month_end := [
		{"uid": "tab_20_29", "title": long_title, "amount": 130, "day": 29, "notice": 29, "note": "SECRET-NOTE"},
		{"uid": "tab_21_30", "title": "Thirty", "amount": 5, "day": 30, "notice": 30, "note": "SECRET-NOTE"},
		{"uid": "tab_22_31", "title": "Thirty-One", "amount": 5, "day": 31, "notice": 31, "note": "SECRET-NOTE"}
	]
	var feb := {"year": 2027, "month": 2, "day": 10, "hour": 9, "minute": 0, "second": 0}
	var utc := {"year": 2027, "month": 2, "day": 9, "hour": 23, "minute": 59, "second": 58}
	var discreet: String = Calendar.build_ics(month_end, false, feb, utc)
	expect(discreet.contains("RRULE:FREQ=MONTHLY;BYMONTHDAY=28,29;BYSETPOS=-1\r\n") and discreet.contains("RRULE:FREQ=MONTHLY;BYMONTHDAY=28,29,30;BYSETPOS=-1\r\n")
		and discreet.contains("RRULE:FREQ=MONTHLY;BYMONTHDAY=-1\r\n"), "days 29, 30 and 31 recur on the last valid day of short months")
	expect(discreet.count("DTSTART:20270228T090000") == 3 and discreet.contains("DTSTAMP:20270209T235958Z"), "DTSTART is clamped to a real date and DTSTAMP is real UTC")
	expect(Calendar.rrule_for(23) == "RRULE:FREQ=MONTHLY;BYMONTHDAY=23" and Calendar.rrule_for(28) == "RRULE:FREQ=MONTHLY;BYMONTHDAY=28", "days 1-28 use a plain BYMONTHDAY rule")
	expect(discreet.contains("SUMMARY:Rush Mart 24/7 · Store Check-In #21") and discreet.contains("DESCRIPTION:Your shop has a scheduled monthly task.")
		and not discreet.contains("Café") and not discreet.contains("Thirty") and not discreet.contains("130") and not discreet.contains("SECRET"),
		"the default export is anonymous: no tab names, amounts or notes")
	var named: String = Calendar.build_ics(month_end, true, feb, utc)
	var folded := false
	var within_limit := true
	for physical: String in named.split("\r\n"):
		if physical.to_utf8_buffer().size() > 75: within_limit = false
		if physical.begins_with(" "): folded = true
	expect(within_limit and folded and named.replace("\r\n ", "").contains("SUMMARY:Rush Mart 24/7 · " + long_title),
		"opt-in export folds long UTF-8 lines at 75 octets without breaking characters")
	expect(named.contains("Thirty-One") and not named.contains("SECRET"), "opt-in export includes tab names but never private notes")
	var uids := uid_lines(Calendar.build_ics(game.data.expenses))
	var unique := {}
	for uid_line: String in uids: unique[uid_line] = true
	var restock_a: Dictionary = game.data.expenses[3]
	var restock_b: Dictionary = game.data.expenses[4]
	expect(uids.size() == 9 and unique.size() == 9 and restock_a.day == 23 and restock_b.day == 23 and restock_a.uid != restock_b.uid
		and uids[3] == "UID:%s@rushmart247.local" % restock_a.uid, "every tab exports a unique stable UID, including both day-23 tabs")
	var shuffled := Save.new(false)
	var kept_uid: String = shuffled.expenses[4].uid
	shuffled.expenses.remove_at(3)
	shuffled.expenses.reverse()
	var added_tab: Dictionary = shuffled.make_tab("Extra", 5, 23, "")
	shuffled.expenses.append(added_tab)
	expect(uid_lines(Calendar.build_ics(shuffled.expenses)).has("UID:%s@rushmart247.local" % kept_uid)
		and shuffled.expenses.filter(func(t): return t.uid == added_tab.uid).size() == 1 and added_tab.uid != restock_a.uid,
		"UIDs survive reordering and deletion, and a deleted tab's uid is not reused")
	var legacy_rows := [
		{"title": "Old A", "amount": 100, "day": 23}, {"title": "Old B", "amount": 40, "day": 23},
		{"title": "Old C", "amount": 9, "day": 5, "uid": "tab_0_23"}, {"title": "Old D", "amount": 9, "day": 6, "uid": "tab_0_23"}
	]
	var migrated := Save.new(false)
	migrated.restore({"expenses": legacy_rows})
	var again := Save.new(false)
	again.restore({"expenses": legacy_rows})
	var migrated_uids := {}
	for tab: Dictionary in migrated.expenses: migrated_uids[tab.uid] = true
	expect(migrated_uids.size() == 4 and migrated.expenses.map(func(t): return t.uid) == again.expenses.map(func(t): return t.uid)
		and migrated.expenses[2].uid == "tab_0_23", "older saves migrate to unique uids deterministically and keep valid ones")
	expect(not game.data.ics_include_details and not Save.new(false).ics_include_details, "tab names in .ics are off by default and after a reset")
	game.hud.open_page(3)
	for card in game.hud.list.get_children():
		for node in card.get_children():
			if node is Button and node.text == "OFF": node.pressed.emit()
	expect(game.data.ics_include_details, "the Clipboard toggle opts in to tab names")
	game.data.ics_include_details = false
	game.hud.close_page()

	# 7. Claiming all six core requests unlocks renewable Neighborhood Requests.
	game.data.recipes.append("Spicy Ramen")
	game.data.menu_stars["cup_ramen"] = 3
	game.data.mochi_pets = 3
	game.data.equipped_outfit = "chef_hat"
	game.data.deliveries_done = 3
	game.data.promos_used = 5
	game.data.fevers_triggered = 2
	game.data.store_stars = 3.5
	expect(not game.side_quests.post_gold_unlocked() and game.side_quests.post_gold_order().is_empty(), "Neighborhood Requests stay locked until all six are claimed")
	for request: Dictionary in game.side_quests.REQUESTS:
		if not game.side_quests.is_claimed(request.id):
			expect(game.side_quests.claim(request.id), "core request %s can be claimed" % request.id)
	expect(game.side_quests.claimed_count() == 6 and game.side_quests.post_gold_unlocked(), "all six core requests unlock Neighborhood Requests")
	var kinds: Array = []
	for round_index in 4:
		var order: Dictionary = game.side_quests.post_gold_order()
		kinds.append(order.kind)
		game.side_quests.note_event("delivery" if order.kind != "delivery" else "serve")
		expect(game.side_quests.post_gold_progress() == 0 and not game.side_quests.post_gold_ready(), "only the active order's event counts")
		for i in int(order.goal) + 2: game.side_quests.note_event(order.kind)
		pocket = game.data.coins
		var tickets: int = game.data.tickets
		expect(game.side_quests.post_gold_ready() and game.side_quests.any_ready() and game.side_quests.claim_post_gold()
			and game.data.coins == pocket + int(order.coins) and game.data.tickets == tickets + int(order.tickets)
			and game.data.post_gold_count == round_index + 1 and game.data.post_gold_progress == 0,
			"Neighborhood Request %d pays coins and tickets, then renews" % (round_index + 1))
	expect(kinds == ["serve", "favorite", "delivery", "serve"], "Neighborhood Requests rotate forever")
	game.hud.book_tab = 2
	game.hud.open_page(5)
	expect(game.hud.list.get_child_count() == 9, "the Requests tab shows tabs, summary, six core cards and the Neighborhood Request")
	game.hud.refresh_pending = false
	game.side_quests.note_event("serve")
	game.commit()
	expect(game.hud.refresh_pending, "an open Requests tab refreshes on every commit")
	await process_frame
	game.hud.close_page()
	game.hud.book_tab = 0
	var carried := Save.new(false)
	carried.restore({"post_gold_count": 4, "post_gold_progress": 1, "last_custom_bonus_date": "2026-01-02"})
	expect(carried.post_gold_count == 4 and carried.post_gold_progress == 1 and carried.last_custom_bonus_date == "2026-01-02", "post-Gold progress persists")

	# 8. Economy and feel.
	game.fever = 20.0
	var authored: Dictionary = game.data.expenses[0]
	game.settle(authored)
	expect(authored.settled and game.fever >= 20.0, "settling a tab never shortens an active 20s Cozy Rush")
	game.hud.dismiss()
	var custom_a: Dictionary = game.data.make_tab("Shelf Labels", 10, 5, "")
	game.data.expenses.append(custom_a)
	var custom_b: Dictionary = game.data.make_tab("Price Tags", 10, 6, "")
	game.data.expenses.append(custom_b)
	pocket = game.data.coins
	game.settle(custom_a)
	game.hud.dismiss()
	expect(custom_a.settled and game.data.coins == pocket + 25, "the first custom tab of the day pays the +25 C tidy-up bonus")
	game.settle(custom_b)
	expect(custom_b.settled and game.data.coins == pocket + 25 and is_instance_valid(game.hud.dialogue_card), "a second custom tab the same day settles and cheers without more coins")
	game.hud.dismiss()
	game.data.expenses.erase(custom_a)
	game.data.expenses.erase(custom_b)
	expect(game.events.yesterday_key({"year": 2027, "month": 3, "day": 1}) == "2027-02-28" and game.events.yesterday_key({"year": 2028, "month": 3, "day": 1}) == "2028-02-29"
		and game.events.yesterday_key({"year": 2027, "month": 1, "day": 1}) == "2026-12-31" and game.events.yesterday_key({"year": 2027, "month": 7, "day": 15}) == "2027-07-14",
		"yesterday is computed on the local calendar across month and year ends")
	game.data.last_daily_date = game.events.yesterday_key()
	game.data.daily_streak = 3
	expect(game.events.claim_daily().day == 4, "a check-in the day after yesterday's extends the streak")
	game.data.last_daily_date = "2000-01-01"
	expect(game.events.claim_daily().day == 1, "a missed day restarts the streak")
	game.data.recipes.append("Iced Latte")
	game.data.menu_stars["hot_coffee"] = 2
	var preview_price: int = game.menu.sale_price_at("hot_coffee", 3)
	game.data.coins += 1000
	expect(game.menu.upgrade("hot_coffee") and game.menu.sale_price("hot_coffee") == preview_price and preview_price == roundi(48.0 * 1.56 * 1.20),
		"the Menu card's next-price preview equals the real post-upgrade price, recipe bonus included")

const SHIFT_QA := "user://rush_mart_shift_qa.json"

func load_shift(save: RefCounted) -> void:
	if is_instance_valid(game):
		game.sfx.set_enabled(false)
		root.remove_child(game)
		game.queue_free()
	game = Main.instantiate()
	game.data = save
	game.theme_pack.prefs_path = PREFS_QA
	game.tutorial_mode = game.TutorialMode.TEST_GUIDED
	root.add_child(game)
	await process_frame

func wait_checkout() -> bool:
	var arrived := await wait_for(func(): return game.tutorial.ready())
	expect(arrived and shoppers() == 1, "exactly one guided customer reaches checkout")
	return arrived

func test_guided_ftue() -> bool:
	var initial_failures := failures
	Engine.time_scale = 12.0
	root.size = Vector2i(450, 800)
	await load_shift(Save.new(false, SHIFT_QA))
	await create_timer(3.0).timeout
	expect(shoppers() == 0 and game.events.delivery_cooldown == 18 and game.spawn_wait == 0.35, "Prologue freezes simulation")
	press(game.hud.dialogue_card, "Skip")
	expect(shoppers() == 1 and game.shopper.station == 0 and game.shopper.menu_item_id == "cup_ramen", "one ramen shopper after Prologue")
	for key in ["dock", "room_sign", "left_rail", "right_rail", "ticket_panel", "rate_tag", "story_button", "quest"]:
		expect(not game.hud.get(key).visible, "opening hides " + key)
	for door in game.rooms[1].doors: expect(not door.tag.visible, "opening hides doors")
	click_world(Vector2(160, 1540))
	mouse(Vector2(600, 930), true, MOUSE_BUTTON_WHEEL_UP)
	expect(game.current_room == 1 and game.zoom_target == 1 and shoppers() == 1, "wrong tap and zoom stay gated")
	if not await wait_checkout(): return false
	await process_frame
	var skip: Rect2 = game.hud.tutorial_overlay.skip.get_global_rect()
	var wallet: Rect2 = game.hud.wallet_panel.get_global_rect()
	expect(skip.position.x - wallet.end.x >= 24 and game.hud.mute.global_position.x - skip.end.x >= 24
		and is_equal_approx(skip.get_center().y, wallet.get_center().y), "Skip Tutorial aligns with the wallet and clears both controls")
	await capture("ftue-step1")
	expect(hit_art(1, "checkout"), "physical register has a hit area")
	expect(game.hud.quest.is_visible_in_tree() and "1/3" in game.hud.quest_text.text and game.data.ftue_tip_pending, "register reveals memo and pending tip")
	await create_timer(29.5).timeout
	expect(shoppers() == 0 and game.tip_coins.size() == 1 and game.events.delivery_cooldown == 18, "tutorial tip never expires and spawns stay paused")
	var balance: int = game.data.coins
	game.data.persist = true
	game.data.save()
	await load_shift(Save.new(true, SHIFT_QA))
	game.tutorial.reconcile_progress()
	expect(game.tip_coins.size() == 1 and game.data.coins == balance and game.data.ftue_step == "collect_tip", "checkpoint restores one tip without paying twice")
	var tip: Vector2 = root.get_canvas_transform() * Vector2(590, 1370)
	touch(0, tip, true)
	touch(0, tip, false)
	click(tip)
	expect(game.data.coins == balance + 25 and not game.data.ftue_tip_pending and game.tip_coins.is_empty(), "touch collects exactly 25 once")
	for i in 2:
		if not await wait_checkout(): return false
		click_world(game.line[0].bubble.get_global_rect().get_center())
	expect(game.data.customers_served == 3 and shoppers() == 0 and game.hud.quest_badge.text == "CLAIM +100 C", "third sale opens claim")
	claim_story()
	await create_timer(3.0).timeout
	await capture("ftue-decor")
	expect(game.data.story_step == 1 and game.hud.dock_buttons.filter(func(b): return b.visible).size() == 1, "only Decor revealed")
	click(game.hud.dock_buttons[0].get_global_rect().get_center())
	await process_frame
	await process_frame
	expect(game.hud.page == 0 and game.hud.list.get_child_count() == 1 and game.hud.chiller_buy.text == "145 C", "only Chiller card")
	if not is_instance_valid(game.hud.chiller_buy): return false
	balance = game.data.coins
	click(game.hud.chiller_buy.get_global_rect().get_center())
	expect(game.data.coins == balance - 145 and game.data.decor[0] and game.hud.page == -1, "buy and install Chiller")
	await create_timer(2.4).timeout
	claim_story()
	for door in game.rooms[1].doors: expect(door.tag.visible == (door.to == 0), "only Street door revealed")
	connected_door(1, "automatic_entrance", 0)
	await create_timer(0.6).timeout
	balance = game.data.coins
	hit_art(0, "sleeping_tabby")
	expect(game.data.mochi_petted and game.fever == 0 and game.data.coins == balance + 25, "intro pet pays without Fever")
	claim_story()
	expect(game.data.story_step == 3 and game.hud.dialogue_lines == game.story.SCENES[1], "chapter two dialogue")
	press(game.hud.dialogue_card, "Skip")
	await create_timer(0.8).timeout
	expect(game.current_room == 1 and game.hud.room_sign.visible and game.shopper != null and game.shopper.station == 2 and game.shopper.menu_item_id == "iced_drink", "first soda customer")
	if not await wait_checkout(): return false
	click_world(game.line[0].bubble.get_global_rect().get_center())
	expect(game.data.ftue_completed and game.data.ftue_step == "free_play", "serving soda ends the guide")
	game.open_crate()
	game.open_crate()
	expect(game.data.board.slice(0, 2) == ["bun", "bun"], "first two crates match")
	game.pick_ingredient(0)
	game.pick_ingredient(1)
	expect("Cheese Siopao" in game.data.recipes, "first merge discovers Cheese Siopao")
	# Run the intro scheduler in isolation to verify spacing and eligibility.
	game.set_process(false)
	var t: RefCounted = game.tutorial
	t.tick(2.5)
	expect(t.introducing == "promo" and game.hud.promo_rail_btn.visible and not game.hud.dock_buttons[1].visible, "one introduction at a time")
	t.tick(4.1)
	t.tick(3.0)
	expect(t.introducing == "staff" and game.hud.dock_buttons[1].visible and not game.hud.rate_tag.visible, "Staff before idle earnings")
	game.buy_staff(0)
	t.tick(4.1)
	t.tick(3.0)
	expect(t.introducing == "idle" and game.hud.rate_tag.visible, "cashier unlocks idle income")
	game.data.independent_sales = 9
	t.on_game_event("sale", {"manual": true, "regular": true})
	t.request_intro("delivery")
	t.tick(4.1)
	t.tick(3.0)
	game.events.tick(2.0)
	expect(t.introducing == "delivery" and game.events.delivery_active and game.events.delivery_timer == 30, "delivery intro pauses countdown")
	t.tick(4.1)
	game.events.tick(1.0)
	expect(game.events.delivery_timer == 29, "delivery resumes")
	game.data.stock[0] = 2
	game.update_stock()
	t.tick(0.1)
	expect(game.data.low_stock_tipped and "Running low!" in t.message, "one-time refill hint")
	game.restock(0)
	expect(game.data.stock[0] == game.capacity(), "refill restores stock")
	balance = game.data.coins
	game.hud.open_critic_modal()
	expect(game.hud.sub_card.get_children().any(func(n): return n is Label and "STORE RATING UP" in n.text), "star ceremony")
	var paid: int = game.data.coins
	press(game.hud.sub_card, "Read the review")
	expect(paid > balance and paid == game.data.coins, "returning to review never repays")
	press(game.hud.sub_card, "Awesome!")
	game.set_process(true)
	expect(game.reset_save(), "reset guided save")
	game.hud.finish_dialogue()
	await process_frame
	click(game.hud.tutorial_overlay.skip.get_global_rect().get_center())
	expect(game.data.ftue_skipped and game.data.ftue_completed and game.hud.ticket_panel.visible, "skip from arrival restores unrestricted play")
	game.reset_save()
	game.hud.finish_dialogue()
	await process_frame
	click(game.hud.mute.get_global_rect().get_center())
	press(game.hud.pane, "Reset Save (Dev)")
	press(game.hud.sub_card, "Restart from Day 1")
	await create_timer(2.0).timeout
	expect(game.data.ftue_step == "prologue" and shoppers() == 0 and game.hud.is_overlay_open(), "Settings reset during arrival invalidates old callbacks")
	game.data.erase()
	var legacy := Save.new(false)
	legacy.restore({"story_pending": -1, "customers_served": 18})
	await load_shift(legacy)
	expect(game.data.ftue_completed and game.hud.story_button.visible and game.hud.ticket_panel.visible and game.hud.dock_buttons.all(func(b): return b.visible), "legacy save grandfathered")
	game.hud.open_page(4)
	await process_frame
	game.hud.scroll.scroll_vertical = 9999
	await process_frame
	press(game.hud.list.get_child(-1), "How to Play / Replay Guide")
	expect(is_instance_valid(game.hud.dialogue_card) and game.data.customers_served == 18, "walkthrough preserves the shop")
	game.hud.finish_dialogue()
	Engine.time_scale = 1.0
	print("Guided first shift: ", "PASS" if initial_failures == failures else "FAIL")
	return initial_failures == failures
