extends SceneTree
## Run with Godot --headless --path godot-rush-mart --script res://tools/playtest.gd.
## This uses a throwaway gameplay model and never touches the player's save.

const Main := preload("res://scenes/MainStore.tscn")
const Save := preload("res://scripts/SaveManager.gd")
var game: Node
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("PLAYTEST: " + message)

func mouse(at: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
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

func capture(key: String) -> void:
	if not OS.get_cmdline_user_args().has("--capture"): return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image != null: image.save_png(OS.get_environment("TEMP").path_join("rush-mart-" + key + ".png"))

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
	expect(game.current_room == 1 and game.rooms[1].skin == 1, "starts in the starter Main Mart")
	expect(not game.hud.is_overlay_open(), "no permanent panel")
	expect(game.data.expenses.size() == 9, "nine disguised tabs")
	var before: Vector2 = game.camera_target
	mouse(Vector2(540, 965), true)
	move_mouse(Vector2(720, 995), Vector2(180, 30))
	mouse(Vector2(720, 995), false)
	expect(game.camera_target.x < before.x, "mouse drag pans the world")
	game.camera_target = before
	game.camera.position = before
	await capture("starter")
	if OS.get_cmdline_user_args().has("--capture"):
		game.toggle_fullscreen()
		await create_timer(0.40).timeout
		expect(root.mode == Window.MODE_FULLSCREEN, "desktop fullscreen mode is borderless")
		expect(root.size == DisplayServer.screen_get_size(root.current_screen), "fullscreen covers the monitor")
		await capture("fullscreen")
		game.toggle_fullscreen()
		await create_timer(0.35).timeout
		expect(root.mode == Window.MODE_WINDOWED and root.size == Vector2i(450, 800), "fullscreen toggle restores portrait preview")
	click(game.hud.room_buttons[2].get_global_rect().get_center())
	expect(game.hud.page == 0 and game.current_room == 1, "locked pill opens Decor without changing rooms")
	game.hud.close_page()
	click(game.hud.room_buttons[0].get_global_rect().get_center())
	expect(game.current_room == 0, "room switch is clickable")
	var cat: Sprite2D = game.rooms[0].cat
	var coins: int = game.data.coins
	var hit := false
	for y in range(-60, 15, 4):
		var pt := cat.global_position + Vector2(0, y)
		if cat.is_pixel_opaque(cat.to_local(pt)):
			click(root.get_canvas_transform() * pt)
			hit = true
			break
	expect(hit and game.data.coins == coins + 25, "visible cat sprite pays when tapped")
	await capture("street")
	game.visit(1)
	Engine.time_scale = 4.0
	var timeout := Time.get_ticks_msec() + 8000
	while (game.line.is_empty() or not game.line[0].at_register) and Time.get_ticks_msec() < timeout:
		await process_frame
	expect(not game.line.is_empty() and game.line[0].at_register, "a shopper walks, browses, and queues")
	if not game.line.is_empty():
		var at: Vector2 = game.line[0].bubble.get_global_rect().get_center()
		click(root.get_canvas_transform() * at)
		expect(game.data.customers_served == 1, "in-world coin bubble scans checkout")
	game.data.stock[0] = 0
	game.update_stock()
	var badge: Control = game.rooms[1].shelves[0].badge
	click(root.get_canvas_transform() * badge.get_global_rect().get_center())
	expect(game.data.stock[0] == game.capacity(), "tapping a low shelf restocks")
	game.data.coins = 5000
	for i in game.DECOR.size(): game.buy_decor(i)
	for i in game.STAFF.size():
		game.buy_staff(i)
		game.buy_staff(i)
	expect(game.rooms[1].skin == 2 and game.rooms[1].shelves.size() == 5, "fit-out and fixtures appear")
	expect(game.data.staff == [2, 2, 2, 2], "all staff hired and trained")
	await capture("upgraded")
	var served: int = game.data.customers_served
	timeout = Time.get_ticks_msec() + 8000
	while game.data.customers_served == served and Time.get_ticks_msec() < timeout:
		await process_frame
	expect(game.data.customers_served > served, "helper automatically rings up shoppers")
	game.visit(2)
	coins = game.data.coins
	game.cafe_tips()
	expect(game.data.coins > coins and game.data.cafe_rating > 0 and game.rooms[2].cafe_seats.size() == 2, "cafe guests generate tips and rating")
	await capture("cafe")
	game.visit(3)
	var crates: int = game.data.crates
	game.claim_delivery()
	expect(game.data.crates == crates + 1, "dock deliveries reward crates")
	await capture("dock")
	game.hud.open_page(2)
	game.open_crate()
	expect(not game.data.board[0].is_empty(), "crate puts an ingredient on the board")
	for key in game.INGREDIENTS:
		game.data.board[0] = key
		game.data.board[1] = key
		game.pick_ingredient(0)
		game.pick_ingredient(1)
	expect(game.data.recipes.size() == 4 and game.rank_name() == "GOLD", "all recipes merge and increase Product rating")
	for i in 8: game.open_crate()
	await process_frame
	await capture("research")
	game.hud.open_page(3)
	var lease: Dictionary = game.data.expenses.back()
	expect(lease.notice == 26 and lease.day == 31, "lease notice and due date remain distinct")
	game.hud.detail(lease)
	var panel: Panel = game.hud.sub_card
	var hold: Button
	for child in panel.get_children():
		if child is Button and child.text == "Hold to peek": hold = child
	hold.button_down.emit()
	expect(panel.get_children().any(func(n): return n is Label and n.text == lease.note), "hold reveals the private note")
	hold.button_up.emit()
	expect(not panel.get_children().any(func(n): return n is Label and n.text == lease.note), "releasing hides the note")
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
	expect(game.data.expenses.size() == 10, "custom disguised tab saves")
	crates = game.data.crates
	coins = game.data.coins
	game.settle(lease)
	game.settle(lease)
	expect(lease.settled and game.fever == 15 and game.data.coins == coins + 500 and game.data.crates == crates + 3, "settle is one-shot and starts Fever")
	var restored := Save.new(false)
	restored.restore({"coins": game.data.coins, "decor": game.data.decor, "staff": game.data.staff,
		"stock": game.data.stock, "board": game.data.board, "crates": game.data.crates,
		"recipes": game.data.recipes, "expenses": game.data.expenses})
	expect(restored.expenses.size() == 10 and restored.expenses[8].settled and restored.recipes.size() == 4, "progress and clipboard round-trip")
	game.hud.close_page()
	await process_frame
	print("Rush Mart playtest: ", "PASS" if failures == 0 else "%d failures" % failures)
	quit(0 if failures == 0 else 1)
