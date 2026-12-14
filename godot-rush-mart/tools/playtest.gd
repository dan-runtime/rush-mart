extends SceneTree
## Run with --headless --path godot-rush-mart --script res://tools/playtest.gd.
## Add -- --capture to a windowed run to save visual checks in TEMP.
const Main := preload("res://scenes/MainStore.tscn")
const Save := preload("res://scripts/SaveManager.gd")
const Themes := preload("res://scripts/ThemeManager.gd")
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
	expect(game.data.story_step == step + 1 and game.data.coins == coins + reward[1] and game.data.story_xp == xp + reward[2], "claim advances and pays Coins and XP")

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
	game = Main.instantiate()
	game.data = Save.new(false)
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
	expect(lease.settled and game.fever == 15.0 and game.data.coins == coins + 200 and game.data.crates == crates + 2, "settling an authored tab starts 15s Fever and grants balanced rewards")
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
	expect(game.time_atmosphere().is_midnight and game.time_atmosphere().label == "Night", "Midnight lighting mode activates Night atmosphere")
	game.data.lighting_mode = 0
	game.data.coffees_2star_served = 3
	expect(game.side_quests.claim("nurse_brew") and game.side_quests.is_claimed("nurse_brew"), "Regular Side-Quest can be claimed for permanent perk")
	var ics_text: String = game.Calendar.build_ics(game.data.expenses)
	expect(ics_text.contains("BEGIN:VCALENDAR") and ics_text.contains("RRULE:FREQ=MONTHLY") and ics_text.contains("Store Power & Coolers"), "stealth .ics export builds valid monthly reminders")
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
