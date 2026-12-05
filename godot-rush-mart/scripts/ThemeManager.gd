extends RefCounted
## Presentation-only theme registry. No dependency on save data or unlocks.
signal changed

const ROOT := "res://assets/themes/"
const DEFAULT := "cozy_mart_topdown"
const IDS := ["zone1_street", "zone2_main_mart", "zone3_ramen_cafe", "zone4_backroom"]
const CARDS := [
	[DEFAULT, "Cozy Mart", "Gouache storefronts and warm cream counters."],
	["cyberpunk_night_shift", "Cyberpunk Night Shift", "Neon signs and a rain-soaked night market."],
	["norse_tavern", "Norse Tavern", "Warm lanterns, timber beams and a hearth."]
]
const Art := preload("res://scripts/MartArt.gd")

var active_id := ""
var manifest: Dictionary
var layout: Dictionary
var canvas := Vector2(1080, 1920)

func activate(id: String) -> bool:
	if id == active_id: return true
	if not id.is_valid_identifier(): return false
	var base := ROOT.path_join(id)
	if not FileAccess.file_exists(base.path_join("theme.json")) or not FileAccess.file_exists(base.path_join("layout_slots.json")):
		return false
	var next_theme: Variant = JSON.parse_string(FileAccess.get_file_as_string(base.path_join("theme.json")))
	var next_layout: Variant = JSON.parse_string(FileAccess.get_file_as_string(base.path_join("layout_slots.json")))
	if not next_theme is Dictionary or not next_layout is Dictionary: return false
	if next_theme.get("id") != id or not next_layout.get("rooms", {}) is Dictionary: return false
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
	return FileAccess.file_exists(folder.path_join("theme.json")) and FileAccess.file_exists(folder.path_join("layout_slots.json"))

func room(id: String) -> Dictionary:
	return layout.rooms[id]

func color(key: String) -> Color:
	return Color.from_string(str(manifest.palette.get(key, "#FFF8EE")), Color("#FFF8EE"))

func texture(path: String, trim := true) -> Texture2D:
	var full_path := ROOT.path_join(active_id).path_join(path)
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
