extends RefCounted
## Presentation-only theme registry. Supports fallback art sharing + distinct palettes & ambient lighting.
signal changed

const ROOT := "res://assets/themes/"
const DEFAULT := "cozy_mart_topdown"
const IDS := ["zone1_street", "zone2_main_mart", "zone3_ramen_cafe", "zone4_backroom"]
const CARDS := [
	[DEFAULT, "Cozy Mart", "Gouache storefronts and warm cream counters."],
	["sunset_neighborhood", "Golden Sunset", "Warm apricot light, terracotta accents and golden hour glow."],
	["cyberpunk_night_shift", "Cyberpunk Night Shift", "Indigo night market with glowing mint & neon coral signs."],
	["norse_tavern", "Norse Tavern", "Warm lanterns, timber beams and a hearth."]
]
const Art := preload("res://scripts/MartArt.gd")

const PREFS_PATH := "user://rush_mart_prefs.json"
const DEFAULT_WASH_CAP := 0.40

var active_id := ""
## Theme choice lives in its own preferences file, never in the gameplay save.
var prefs_path := PREFS_PATH
var manifest: Dictionary
var layout: Dictionary
var canvas := Vector2(1080, 1920)

func activate(id: String) -> bool:
	if id == active_id: return true
	if not id.is_valid_identifier(): return false
	var base := ROOT.path_join(id)
	if not FileAccess.file_exists(base.path_join("theme.json")):
		return false
	var next_theme: Variant = JSON.parse_string(FileAccess.get_file_as_string(base.path_join("theme.json")))
	if not next_theme is Dictionary or next_theme.get("id") != id:
		return false
	var fallback_id: String = str(next_theme.get("fallback_theme", ""))
	var layout_path := base.path_join("layout_slots.json")
	if not FileAccess.file_exists(layout_path) and fallback_id != "":
		layout_path = ROOT.path_join(fallback_id).path_join("layout_slots.json")
	if not FileAccess.file_exists(layout_path):
		return false
	var next_layout: Variant = JSON.parse_string(FileAccess.get_file_as_string(layout_path))
	if not next_layout is Dictionary or not next_layout.get("rooms", {}) is Dictionary: return false
	if not next_layout.rooms.has_all(IDS) or not next_theme.get("palette", {}).has_all(["surface", "ink", "border", "accent_mint", "accent_gold", "accent_coral"]): return false
	var dimensions: Array = next_layout.get("canvas", [1080, 1920])
	if dimensions.size() != 2 or float(dimensions[0]) <= 0 or float(dimensions[1]) <= 0: return false
	active_id = id
	manifest = next_theme
	layout = next_layout
	canvas = Vector2(dimensions[0], dimensions[1])
	changed.emit()
	return true

func available(id: String) -> bool:
	var folder := ROOT.path_join(id)
	if not FileAccess.file_exists(folder.path_join("theme.json")): return false
	if FileAccess.file_exists(folder.path_join("layout_slots.json")): return true
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("theme.json")))
	if parsed is Dictionary and str(parsed.get("fallback_theme", "")) != "":
		return FileAccess.file_exists(ROOT.path_join(str(parsed.fallback_theme)).path_join("layout_slots.json"))
	return false

func load_pref() -> String:
	if not FileAccess.file_exists(prefs_path): return ""
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(prefs_path))
	if parsed is Dictionary: return str(parsed.get("theme", ""))
	return ""

func save_pref() -> bool:
	var file := FileAccess.open(prefs_path, FileAccess.WRITE)
	if file == null:
		push_warning("Theme preference could not be saved.")
		return false
	file.store_string(JSON.stringify({"theme": active_id}))
	file.close()
	if OS.has_feature("web"): JavaScriptBridge.force_fs_sync()
	return true

## Upper bound for ambient tint and day/night wash composited together.
func wash_cap() -> float:
	return clampf(float(manifest.get("lighting_wash_cap", DEFAULT_WASH_CAP)), 0.0, 0.6)

## Trims the day/night wash so tint + wash never covers more than wash_cap().
func capped_wash(wash: Color) -> Color:
	var tint_alpha := clampf(ambient_tint().a, 0.0, 0.95)
	var room_left := maxf(0.0, 1.0 - (1.0 - wash_cap()) / (1.0 - tint_alpha))
	wash.a = minf(wash.a, room_left)
	return wash

func room(id: String) -> Dictionary:
	return layout.rooms[id]

func color(key: String) -> Color:
	return Color.from_string(str(manifest.palette.get(key, "#FFF8EE")), Color("#FFF8EE"))

func ambient_tint() -> Color:
	var raw: String = str(manifest.get("ambient_tint", ""))
	if raw.is_empty(): return Color(0, 0, 0, 0)
	return Color.from_string(raw, Color(0, 0, 0, 0))

func lamp_color() -> Color:
	var raw: String = str(manifest.get("lamp_color", "#FFD275"))
	return Color.from_string(raw, Color("#FFD275"))

func texture(path: String, trim := true) -> Texture2D:
	var full_path := ROOT.path_join(active_id).path_join(path)
	if not ResourceLoader.exists(full_path):
		var fallback_id: String = str(manifest.get("fallback_theme", DEFAULT))
		full_path = ROOT.path_join(fallback_id).path_join(path)
	return Art.thumbnail(full_path) if trim else Art.texture(full_path)

func tuned_slots(id: String) -> Array:
	var result: Array = room(id).slots.duplicate(true)
	var tuning: Dictionary = manifest.get("slot_tuning", {})
	var offsets: Dictionary = tuning.get(id, {})
	var ordered: Array = []
	var foreground: Array = []
	for slot: Dictionary in result:
		if str(slot.asset).begins_with("characters/") and slot.has("height"):
			slot.height = float(slot.height) * float(tuning.get("character_height_multiplier", 1.0))
		var override: Dictionary = offsets.get(slot.id, {})
		if override.has("x"): slot.at[0] = override.x
		if override.has("after"):
			for sibling: Dictionary in result:
				if sibling.id == override.after:
					slot.at[1] = float(sibling.at[1]) + float(override.get("dy", 0))
					break
			foreground.append(slot)
		else:
			ordered.append(slot)
	for slot: Dictionary in foreground:
		var reference: String = offsets[slot.id].after
		for i in ordered.size():
			if ordered[i].id == reference:
				ordered.insert(i + 1, slot)
				break
	return ordered
