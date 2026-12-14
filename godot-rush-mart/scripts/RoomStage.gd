extends Node2D

const Style := preload("res://scripts/MartStyle.gd")
const Themes := preload("res://scripts/ThemeManager.gd")
const STOCK_SLOTS := {
	"snack_aisle": 0, "grocery": 1, "chiller": 2, "hot_food": 3,
	"slush": 4, "noodle_aisle": 5, "freezer_aisle": 6, "candy_aisle": 7
}

var game: Node
var theme_pack: Themes
var room_id: String
var back: Texture2D
var canvas: Vector2
var furniture := Node2D.new()
var actors := Node2D.new()
var atmosphere := Node2D.new()
var effects := Node2D.new()
var hints := Node2D.new()
var props := {}
var slots := {}
var doors: Array[Dictionary] = []
var shelves := {}
var cafe_seats: Array[Sprite2D] = []
var mochi_outfit_layer: Node2D
var mochi_fever_tag: Panel
var anim_time := 0.0

func setup(host: Node, id: String) -> void:
	game = host
	room_id = id
	add_child(furniture)
	actors.z_index = 1
	add_child(actors)
	atmosphere.z_index = 2
	add_child(atmosphere)
	atmosphere.draw.connect(_draw_atmosphere)
	effects.z_index = 4
	add_child(effects)
	hints.z_index = 3
	add_child(hints)
	apply_theme()

func clear(layer: Node) -> void:
	for child in layer.get_children():
		layer.remove_child(child)
		child.queue_free()

func apply_theme() -> void:
	theme_pack = game.theme_pack
	var room: Dictionary = theme_pack.room(room_id)
	back = theme_pack.texture(room.background, false)
	canvas = theme_pack.canvas
	clear(furniture)
	clear(hints)
	clear(effects)
	props.clear()
	slots.clear()
	doors.clear()
	shelves.clear()
	cafe_seats.clear()
	mochi_outfit_layer = null
	mochi_fever_tag = null
	for slot: Dictionary in theme_pack.tuned_slots(room_id):
		slots[slot.id] = slot
	for connection: Dictionary in room.connections:
		add_door(connection)
	furnish()
	refresh_mochi_visuals()
	queue_redraw()

func _draw() -> void:
	if back == null: return
	# Continue the perimeter of the painting outside the authored canvas on tall
	# handsets (or wide desktop fullscreen) without scaling the doorway coordinates.
	var ext := maxf(4096.0, get_viewport_rect().size.length())
	var w := canvas.x
	var h := canvas.y
	draw_rect(Rect2(-ext, -ext, w + 2 * ext, h + 2 * ext), theme_pack.color("surface"))
	draw_texture_rect_region(back, Rect2(0, -ext, w, ext), Rect2(0, 0, w, 1))
	draw_texture_rect_region(back, Rect2(0, h, w, ext), Rect2(0, h - 1, w, 1))
	draw_texture_rect_region(back, Rect2(-ext, 0, ext, h), Rect2(0, 0, 1, h))
	draw_texture_rect_region(back, Rect2(w, 0, ext, h), Rect2(w - 1, 0, 1, h))
	for ix in 2:
		for iy in 2:
			draw_texture_rect_region(back, Rect2(-ext if ix == 0 else w, -ext if iy == 0 else h, ext, ext),
				Rect2(0 if ix == 0 else w - 1, 0 if iy == 0 else h - 1, 1, 1))
	# Reflect a little painted texture into portrait overscan. It keeps the
	# floor and the paper grain from stretching into one-pixel vertical bands.
	var upper := minf(176.0, h * 0.1)
	var lower := minf(320.0, h * 0.17)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, -1))
	draw_texture_rect_region(back, Rect2(0, 0, w, 270), Rect2(0, 0, w, upper))
	draw_set_transform(Vector2(0, h), 0.0, Vector2(1, -1))
	draw_texture_rect_region(back, Rect2(0, -lower, w, lower), Rect2(0, h - lower, w, lower))
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(back, Rect2(Vector2.ZERO, canvas), false)

func anchor(id: String, fallback := Vector2.ZERO) -> Vector2:
	if not slots.has(id): return fallback
	var at: Array = slots[id].at
	return Vector2(at[0], at[1])

func furnish(animate := false) -> void:
	for key: String in slots:
		if props.has(key) or not game.slot_visible(room_id, key): continue
		var slot: Dictionary = slots[key]
		var sprite := stamp(slot)
		props[key] = sprite
		if key.begins_with("seated_customer_"): cafe_seats.append(sprite)
		if room_id == Themes.IDS[1] and STOCK_SLOTS.has(key):
			var badge := make_tag(effects, "Restock", sprite.global_position + Vector2(0, 25), Vector2(184, 57), 25)
			shelves[STOCK_SLOTS[key]] = {"sprite": sprite, "badge": badge}
		if animate: bounce(sprite, true)
	# Re-establish JSON layering even when a new purchase inserts an earlier slot.
	var insertion := 0
	for key: String in slots:
		if props.has(key):
			furniture.move_child(props[key].get_parent(), insertion)
			insertion += 1
	update_doors()
	refresh_mochi_visuals()

func refresh_mochi_visuals() -> void:
	if room_id != Themes.IDS[0] or not props.has("sleeping_tabby"): return
	var cat: Sprite2D = props.sleeping_tabby
	if not is_instance_valid(mochi_outfit_layer):
		mochi_outfit_layer = Node2D.new()
		mochi_outfit_layer.z_index = 2
		cat.get_parent().add_child(mochi_outfit_layer)
		mochi_outfit_layer.draw.connect(_draw_mochi_outfit)
	mochi_outfit_layer.queue_redraw()
	var fever_ready: bool = game.tutorial.feature_visible("fever") and game.events != null and game.events.mochi_fever_ready
	if fever_ready:
		if not is_instance_valid(mochi_fever_tag):
			mochi_fever_tag = make_tag(hints, "FEVER READY!", cat.global_position + Vector2(0, -110), Vector2(220, 52), 23)
			mochi_fever_tag.add_theme_stylebox_override("panel", Style.box(theme_pack.color("surface").lerp(theme_pack.color("accent_gold"), 0.55), 24, theme_pack.color("ink")))
		mochi_fever_tag.visible = true
	elif is_instance_valid(mochi_fever_tag):
		mochi_fever_tag.visible = false

func _draw_mochi_outfit() -> void:
	if not is_instance_valid(mochi_outfit_layer): return
	var outfit: String = game.data.equipped_outfit
	var fever_ready: bool = game.tutorial.feature_visible("fever") and game.events != null and game.events.mochi_fever_ready
	if fever_ready:
		mochi_outfit_layer.draw_circle(Vector2(0, -45), 56, Color(1.0, 0.85, 0.25, 0.26))
	match outfit:
		"chef_hat":
			mochi_outfit_layer.draw_rect(Rect2(-18, -96, 36, 16), Color("#FFFFFF"))
			mochi_outfit_layer.draw_circle(Vector2(-12, -100), 12, Color("#FFFFFF"))
			mochi_outfit_layer.draw_circle(Vector2(0, -104), 14, Color("#FFFFFF"))
			mochi_outfit_layer.draw_circle(Vector2(12, -100), 12, Color("#FFFFFF"))
			mochi_outfit_layer.draw_line(Vector2(-18, -80), Vector2(18, -80), Color("#5C3D2E"), 3.0)
		"red_scarf":
			mochi_outfit_layer.draw_rect(Rect2(-24, -46, 48, 12), Color("#E54B4B"))
			mochi_outfit_layer.draw_rect(Rect2(10, -36, 11, 22), Color("#C93838"))
		"gold_bell":
			mochi_outfit_layer.draw_line(Vector2(-20, -44), Vector2(20, -44), Color("#D64545"), 5.0)
			mochi_outfit_layer.draw_circle(Vector2(0, -37), 8, Color("#F5C542"))
			mochi_outfit_layer.draw_circle(Vector2(0, -37), 2.5, Color("#5C3D2E"))
		"cool_shades":
			mochi_outfit_layer.draw_rect(Rect2(-22, -68, 18, 11), Color("#1E1E24"))
			mochi_outfit_layer.draw_rect(Rect2(4, -68, 18, 11), Color("#1E1E24"))
			mochi_outfit_layer.draw_line(Vector2(-4, -63), Vector2(4, -63), Color("#1E1E24"), 3.0)
			mochi_outfit_layer.draw_line(Vector2(-19, -65), Vector2(-10, -65), Color("#FFFFFF"), 2.0)

func stamp(slot: Dictionary) -> Sprite2D:
	var texture := theme_pack.texture(slot.asset)
	var dimensions := texture.get_size()
	var factor := float(slot.width) / dimensions.x if slot.has("width") else float(slot.height) / dimensions.y
	var root := Node2D.new()
	root.position = anchor(slot.id)
	furniture.add_child(root)
	var opacity := int(slot.get("shadow", 0))
	if opacity > 0:
		var width := dimensions.x * factor
		root.draw.connect(func():
			var radius := width * (0.25 if str(slot.asset).begins_with("characters/") else 0.43)
			for i in range(4, 0, -1):
				var shade := theme_pack.color("ink")
				shade.a = opacity / 255.0 * 0.16
				var ring := PackedVector2Array()
				for n in 32:
					var a := TAU * n / 32.0
					ring.append(Vector2(cos(a), sin(a) * 0.15) * (radius + i * 3))
				root.draw_colored_polygon(ring, shade)
		)
	var sprite := Sprite2D.new()
	root.add_child(sprite)
	sprite.texture = texture
	sprite.centered = false
	sprite.offset = -Vector2(dimensions.x * 0.5, dimensions.y)
	sprite.flip_h = bool(slot.get("mirror", false))
	sprite.scale = Vector2.ONE * factor
	sprite.set_meta("fit", sprite.scale)
	return sprite

func make_tag(parent: Node, caption: String, at: Vector2, size: Vector2, font: int) -> Panel:
	var tag := Style.panel(parent, Rect2(at - size / 2.0, size), theme_pack.color("surface"), 24)
	tag.add_theme_stylebox_override("panel", Style.box(theme_pack.color("surface"), 24, theme_pack.color("border")))
	var label := Style.label(tag, caption, Rect2(Vector2.ZERO, size), font, theme_pack.color("ink"))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return tag

func add_door(connection: Dictionary) -> void:
	var b: Array = connection.bounds
	var bounds := Rect2(b[0], b[1], b[2] - b[0], b[3] - b[1])
	var to := Themes.IDS.find(connection.to)
	var center := bounds.get_center()
	center.x = clampf(center.x, 113, canvas.x - 113)
	var tag := make_tag(hints, "", center, Vector2(204, 56), 23)
	var icon := Control.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Style.place(tag, icon, Rect2(14, 13, 29, 29))
	var door := {"id": connection.id, "to": to, "bounds": bounds, "tag": tag, "icon": icon, "center": center,
		"label": tag.get_child(0), "locked": false}
	var label: Label = door.label
	label.position.x = 25
	label.size.x -= 25
	icon.draw.connect(func():
		var ink := theme_pack.color("ink")
		if door.locked:
			icon.draw_arc(Vector2(14, 13), 7, PI, TAU, 16, ink, 3, true)
			icon.draw_style_box(Style.box(theme_pack.color("accent_gold"), 4, ink), Rect2(4, 12, 20, 15))
			icon.draw_circle(Vector2(14, 19), 2, ink)
		else:
			var dir := -1.0 if bounds.get_center().x < canvas.x * 0.35 else 1.0
			icon.draw_line(Vector2(14 - dir * 9, 15), Vector2(14 + dir * 9, 15), ink, 3, true)
			for side: int in [-1, 1]:
				icon.draw_line(Vector2(14 + dir * 9, 15), Vector2(14 + dir * 2, 15 + side * 7), ink, 3, true)
	)
	doors.append(door)

func update_doors() -> void:
	for door in doors:
		door.tag.visible = game.tutorial.feature_visible(game.tutorial.ROOMS[door.to])
		door.locked = not game.room_open(door.to)
		door.label.text = game.ROOM_NAMES[door.to]
		door.icon.queue_redraw()

func hover(point: Vector2, elapsed: float, enabled: bool) -> void:
	anim_time = elapsed
	for shelf: Dictionary in shelves.values():
		if shelf.badge.visible:
			shelf.badge.pivot_offset = shelf.badge.size / 2
			shelf.badge.scale = Vector2.ONE * (1.0 + sin(elapsed * 4) * 0.045)
	for door in doors:
		var hot: bool = enabled and (door.bounds.has_point(point) or door.tag.get_global_rect().has_point(point))
		door.tag.modulate.a = 1.0 if hot else 0.85
		door.tag.position.y = door.center.y - 28 + sin(elapsed * 2.3) * 6
		door.tag.pivot_offset = Vector2(102, 28)
		door.tag.scale = Vector2.ONE * (1.05 if hot else 1.0)
	if is_instance_valid(mochi_fever_tag) and mochi_fever_tag.visible:
		mochi_fever_tag.scale = Vector2.ONE * (1.0 + 0.05 * sin(elapsed * 5.0))
	# Gentle living motion for Mochi and Cafe diners
	if room_id == Themes.IDS[0] and props.has("sleeping_tabby"):
		var cat: Sprite2D = props.sleeping_tabby
		if not cat.has_meta("bounce") or not (cat.get_meta("bounce") as Tween).is_valid():
			var base_s: Vector2 = cat.get_meta("fit")
			var breathe := 1.0 + 0.032 * sin(elapsed * 2.4)
			cat.scale = Vector2(base_s.x * (2.0 - breathe), base_s.y * breathe)
	if room_id == Themes.IDS[2]:
		for i in cafe_seats.size():
			var seat: Sprite2D = cafe_seats[i]
			if is_instance_valid(seat):
				var base_s: Vector2 = seat.get_meta("fit")
				var slurp := 1.0 + 0.025 * sin(elapsed * 3.1 + float(i) * 1.4)
				seat.scale = Vector2(base_s.x, base_s.y * slurp)
	atmosphere.queue_redraw()

func _draw_atmosphere() -> void:
	if game == null: return
	var ext := 2400.0
	var w := canvas.x
	var h := canvas.y
	var full := Rect2(-ext, -ext, w + 2.0 * ext, h + 2.0 * ext)
	# 1. Theme ambient wash (for playable Sunset / Cyberpunk themes)
	var theme_tint: Color = theme_pack.ambient_tint()
	if theme_tint.a > 0.005:
		atmosphere.draw_rect(full, theme_tint)
	# 2. 24/7 Day -> Sunset -> Cozy Midnight lighting cycle
	# The wash is already blended and capped against the theme tint by the game.
	var phase: Dictionary = game.visual_atmosphere()
	var wash: Color = phase.wash
	var night_amt: float = float(phase.night)
	var sunset_amt: float = float(phase.sunset)
	if wash.a > 0.005:
		atmosphere.draw_rect(full, wash)
	# 3. Warm lamp halos, lantern glows, and sunset window shafts
	var lamp_col: Color = theme_pack.lamp_color()
	var glow_strength := clampf(night_amt * 0.95 + sunset_amt * 0.45 + (0.45 if theme_tint.a > 0.12 else 0.0), 0.0, 1.0)
	if props.has("hot_food"):
		for i in 4:
			var phase_steam := fmod(anim_time * 0.55 + i * 0.25, 1.0)
			var at := anchor("hot_food") + Vector2(i * 36 - 54 + sin(phase_steam * TAU) * 9, -112 - 90 * phase_steam)
			atmosphere.draw_circle(at, 11 + phase_steam * 10, Color(1, 0.97, 0.87, sin(phase_steam * PI) * 0.64))
	if room_id == Themes.IDS[1] and glow_strength > 0.05:
		for lamp_pos: Vector2 in [Vector2(210, 415), Vector2(870, 415)]:
			for r_idx in 4:
				var rad := 85.0 + float(r_idx) * 58.0
				var c := lamp_col
				c.a = glow_strength * (0.15 - float(r_idx) * 0.03)
				atmosphere.draw_circle(lamp_pos, rad, c)
		# Ramen doorway lantern warm glow
		for r_idx in 3:
			var lc := Color(1.0, 0.78, 0.35, glow_strength * (0.16 - float(r_idx) * 0.04))
			atmosphere.draw_circle(Vector2(1010, 920), 65.0 + float(r_idx) * 42.0, lc)
	elif room_id == Themes.IDS[0]:
		# Street cozy lantern + night fireflies / twinkling stars + Mochi Zzz
		if glow_strength > 0.05:
			for r_idx in 3:
				var sc := lamp_col
				sc.a = glow_strength * (0.14 - float(r_idx) * 0.035)
				atmosphere.draw_circle(Vector2(540, 620), 140.0 + float(r_idx) * 80.0, sc)
			for i in 7:
				var fx := 120.0 + float(i) * 140.0 + sin(anim_time * 1.1 + float(i) * 1.9) * 32.0
				var fy := 420.0 + fmod(float(i) * 193.0, 740.0) + cos(anim_time * 1.4 + float(i)) * 22.0
				var pulse := 0.35 + 0.65 * absf(sin(anim_time * 2.2 + float(i) * 0.8))
				atmosphere.draw_circle(Vector2(fx, fy), 6.0, Color(1.0, 0.94, 0.62, glow_strength * pulse * 0.85))
		if props.has("sleeping_tabby"):
			var cat_pos: Vector2 = props.sleeping_tabby.global_position
			var font := ThemeDB.fallback_font
			for k in 3:
				var t := fmod(anim_time * 0.55 + float(k) * 0.33, 1.0)
				var z_pos: Vector2 = cat_pos + Vector2(28.0 + t * 28.0, -76.0 - t * 66.0)
				var z_col := theme_pack.color("ink")
				z_col.a = sin(t * PI) * 0.72
				atmosphere.draw_string(font, z_pos, "z" if k % 2 == 0 else "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, 20 + k * 4, z_col)
	elif room_id == Themes.IDS[2]:
		# Ramen Cafe warm lamp glow + rising hot broth steam curls above tables & hot water counter!
		if glow_strength > 0.05:
			for p: Vector2 in [Vector2(310, 560), Vector2(780, 560)]:
				for r_idx in 3:
					var rc := lamp_col
					rc.a = glow_strength * (0.14 - float(r_idx) * 0.035)
					atmosphere.draw_circle(p, 110.0 + float(r_idx) * 65.0, rc)
		var steam_spots: Array[Vector2] = [anchor("ramen_service") + Vector2(0, -140), anchor("coffee_service") + Vector2(0, -140)]
		for seat: Sprite2D in cafe_seats:
			if is_instance_valid(seat):
				steam_spots.append(seat.global_position + Vector2(0, -52))
		for s_idx in steam_spots.size():
			var base_p := steam_spots[s_idx]
			for k in 2:
				var prog := fmod(anim_time * 0.45 + float(s_idx) * 0.21 + float(k) * 0.5, 1.0)
				var sy := base_p.y - prog * 68.0
				var sx := base_p.x + sin(prog * TAU + float(s_idx)) * 10.0
				var sa := sin(prog * PI) * 0.42
				atmosphere.draw_circle(Vector2(sx, sy), 9.0 + prog * 8.0, Color(1.0, 0.98, 0.94, sa))

func install_chiller() -> void:
	var chiller: Sprite2D = props.chiller
	var fit: Vector2 = chiller.get_meta("fit")
	var generation: int = game.session_generation
	var at := anchor("chiller")
	chiller.scale = fit * 0.8
	chiller.position.y = -60
	chiller.modulate.a = 0.32
	var tw := chiller.create_tween()
	tw.tween_interval(0.32)
	tw.tween_property(chiller, "position:y", 0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(chiller, "modulate:a", 1, 0.3)
	tw.parallel().tween_property(chiller, "scale", fit * 1.08, 0.3)
	tw.tween_callback(func():
		if generation != game.session_generation: return
		spawn_sparkles(at - Vector2(0, 82), 12)
		popup(at + Vector2(0, 75), "Citrus Fizz Soda unlocked!")
	)
	tw.tween_property(chiller, "scale", fit, 0.26).set_trans(Tween.TRANS_BOUNCE)
	tw.parallel().tween_property(chiller, "self_modulate", Color.WHITE, 0.75).from(Color(1.45, 1.58, 1.65))

func celebrate_checkout(at: Vector2, is_fav := false, order: Texture2D = null) -> void:
	for staff_key: String in ["manager", "helper"]:
		if props.has(staff_key):
			var sp: Sprite2D = props[staff_key]
			var tw := sp.create_tween()
			tw.tween_property(sp, "position:y", -14.0, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(sp, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if props.has("checkout"):
		bounce(props.checkout)
		var counter := anchor("checkout") - Vector2(0, 119)
		var flash := ColorRect.new()
		flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		flash.color = Color("#94ffcb")
		Style.place(effects, flash, Rect2(counter - Vector2(70, 0), Vector2(140, 9)))
		var tw := flash.create_tween()
		tw.tween_property(flash, "position:y", counter.y + 52, 0.19)
		tw.parallel().tween_property(flash, "modulate:a", 0, 0.21)
		tw.tween_callback(flash.queue_free)
		var item := Style.icon(effects, order, Rect2(counter - Vector2(40, 72), Vector2(80, 80)))
		var pack := item.create_tween()
		pack.tween_property(item, "position", at - Vector2(62, 82), 0.28)
		pack.parallel().tween_property(item, "scale", Vector2.ZERO, 0.33)
		pack.tween_callback(item.queue_free)
	spawn_sparkles(at + Vector2(0, -120), 6, theme_pack.color("accent_gold"))
	if is_fav:
		spawn_hearts(at + Vector2(0, -150), 3)

func spawn_hearts(at: Vector2, count := 3) -> void:
	for i in count:
		var lbl := Label.new()
		lbl.text = "♥"
		lbl.add_theme_font_size_override("font_size", 34)
		lbl.add_theme_color_override("font_color", theme_pack.color("accent_coral"))
		lbl.position = at + Vector2(randf_range(-38.0, 38.0), randf_range(-16.0, 16.0))
		effects.add_child(lbl)
		var tw := lbl.create_tween().set_parallel()
		tw.tween_property(lbl, "position:y", lbl.position.y - randf_range(75.0, 120.0), 1.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(lbl, "modulate:a", 0.0, 0.45).set_delay(0.55)
		tw.chain().tween_callback(lbl.queue_free)

func spawn_sparkles(at: Vector2, count := 5, col := Color("#F5A623")) -> void:
	for i in count:
		var lbl := Label.new()
		lbl.text = "✦"
		lbl.add_theme_font_size_override("font_size", 28)
		lbl.add_theme_color_override("font_color", col)
		lbl.position = at
		effects.add_child(lbl)
		var ang := TAU * float(i) / float(count) + randf_range(-0.3, 0.3)
		var dest := at + Vector2(cos(ang), sin(ang)) * randf_range(55.0, 95.0)
		var tw := lbl.create_tween().set_parallel()
		tw.tween_property(lbl, "position", dest, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(lbl, "modulate:a", 0.0, 0.30).set_delay(0.25)
		tw.chain().tween_callback(lbl.queue_free)

func promo_ripple(at: Vector2) -> void:
	var ring := Node2D.new()
	ring.position = at
	effects.add_child(ring)
	ring.draw.connect(func():
		ring.draw_arc(Vector2.ZERO, 60.0, 0, TAU, 32, theme_pack.color("accent_gold"), 6.0, true)
	)
	ring.scale = Vector2(0.3, 0.3)
	var tw := ring.create_tween().set_parallel()
	tw.tween_property(ring, "scale", Vector2(2.6, 2.6), 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "modulate:a", 0.0, 0.65)
	tw.chain().tween_callback(ring.queue_free)

func doorway(id: String) -> Rect2:
	for door in doors:
		if door.id == id: return door.bounds
	return Rect2()

func update_stock(stock: Array, capacity: int) -> void:
	for index: int in shelves:
		var badge: Panel = shelves[index].badge
		var sprite: Sprite2D = shelves[index].sprite
		sprite.self_modulate = Color.WHITE if stock[index] >= 4 else (Color(0.78, 0.74, 0.69) if stock[index] >= 2 else Color(0.56, 0.50, 0.46, 0.80))
		badge.visible = stock[index] <= 2
		badge.get_child(0).text = "Refill  %d/%d" % [stock[index], capacity]

func hit(world_point: Vector2) -> bool:
	if is_instance_valid(mochi_fever_tag) and mochi_fever_tag.visible and mochi_fever_tag.get_global_rect().has_point(world_point):
		game.pet_cat()
		return true
	for door in doors:
		if not door.tag.visible: continue
		if game.tutorial.is_active() and game.data.ftue_step != "serve_drink" and not (door.to == 0 and game.tutorial.allows_action("street")): continue
		if door.bounds.has_point(world_point) or door.tag.get_global_rect().has_point(world_point):
			game.visit(door.to)
			return true
	if game.tutorial.is_active():
		if game.tutorial.allows_action("pet") and props.has("sleeping_tabby") and opaque(props.sleeping_tabby, world_point):
			game.pet_cat()
			return true
		return false
	for index: int in shelves:
		var shelf: Dictionary = shelves[index]
		if shelf.badge.visible and (shelf.badge.get_global_rect().has_point(world_point) or opaque(shelf.sprite, world_point)):
			game.restock(index)
			return true
	var keys := props.keys()
	keys.reverse()
	for key: String in keys:
		if key == "sleeping_tabby" or key.begins_with("vending_") or key.begins_with("token_crate_"):
			if not opaque(props[key], world_point): continue
			if key == "sleeping_tabby": game.pet_cat()
			elif key.begins_with("vending_"): game.use_vending(key)
			else: game.claim_delivery(key)
			return true
	return false

func opaque(sprite: Sprite2D, point: Vector2) -> bool:
	var local := sprite.to_local(point)
	return sprite.get_rect().has_point(local) and sprite.is_pixel_opaque(local)

func bounce(sprite: Sprite2D, from_small := false) -> void:
	var rest: Vector2 = sprite.get_meta("fit")
	if sprite.has_meta("bounce"):
		var previous: Tween = sprite.get_meta("bounce")
		if previous.is_valid(): previous.kill()
	sprite.scale = rest * (0.52 if from_small else 0.91)
	var tween := sprite.create_tween()
	sprite.set_meta("bounce", tween)
	tween.tween_property(sprite, "scale", rest, 0.53).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func popup(at: Vector2, caption: String, tint := Color.TRANSPARENT) -> void:
	var anchor_point := Vector2(clampf(at.x, 194.0, canvas.x - 194.0), at.y)
	var width := maxf(375, ThemeDB.fallback_font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x + 50)
	anchor_point.x = clampf(anchor_point.x, width / 2 + 6, canvas.x - width / 2 - 6)
	var tag := make_tag(effects, caption, anchor_point, Vector2(width, 57), 27)
	if tint.a > 0: tag.get_child(0).add_theme_color_override("font_color", tint)
	var tween := tag.create_tween().set_parallel()
	tween.tween_property(tag, "position:y", tag.position.y - 57, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(tag, "modulate:a", 0.0, 0.45).set_delay(0.95)
	tween.chain().tween_callback(tag.queue_free)
