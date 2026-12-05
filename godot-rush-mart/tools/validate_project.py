"""Offline integrity checks for the Cozy Mart runtime pack."""
import ast
import json
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
KIT = ROOT / "assets" / "themes" / "cozy_mart_topdown"
ROOMS = {"zone1_street", "zone2_main_mart", "zone3_ramen_cafe", "zone4_backroom"}
PALETTE = {"surface": "#FFF8EE", "ink": "#5C3D2E", "border": "#DFC7A9",
           "accent_mint": "#00C48C", "accent_gold": "#F5A623", "accent_coral": "#FF5A73"}


def check(ok, message):
    if not ok:
        raise ValueError(message)


def text(relative):
    return (ROOT / relative).read_text(encoding="utf-8")


def png_dimensions(path):
    header = path.read_bytes()[:26]
    check(header[:16] == b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR", f"Invalid PNG: {path}")
    width, height, depth, mode = struct.unpack(">IIBB", header[16:])
    check(width > 0 and height > 0 and depth == 8 and mode in (2, 6), f"Expected RGB(A)8: {path}")
    return width, height


def main():
    config = text("project.godot")
    for setting in (
        'run/main_scene="res://scenes/MainStore.tscn"',
        "window/size/mode=0",
        "window/size/viewport_width=1080",
        "window/size/viewport_height=1920",
        "window/size/window_width_override=450",
        "window/size/window_height_override=800",
        'window/stretch/mode="canvas_items"',
        'window/stretch/aspect="expand"',
    ):
        check(setting in config, f"Missing project setting: {setting}")
    scene = text("scenes/MainStore.tscn")
    check('type="Camera2D"' in scene and 'type="CanvasLayer"' in scene, "Camera or HUD layer missing")
    check("Neighborhood" not in scene, "Diagonal background still in scene")

    theme = json.loads((KIT / "theme.json").read_text(encoding="utf-8"))
    layout = json.loads((KIT / "layout_slots.json").read_text(encoding="utf-8"))
    check(theme["id"] == layout["id"] == KIT.name, "Theme IDs disagree")
    check(tuple(layout["canvas"]) == (1080, 1920), "Expected 1080 × 1920 coordinates")
    check(all(theme["palette"][key] == value for key, value in PALETTE.items()), "Palette differs")
    rooms = layout["rooms"]
    check(set(rooms) == ROOMS, "The pack must have four stable room IDs")
    count = 0
    for key, room in rooms.items():
        check(png_dimensions(KIT / room["background"]) == (1080, 1920), f"Wrong room dimensions: {key}")
        slot_ids = set()
        for slot in room["slots"]:
            check(slot["id"] not in slot_ids, f"Duplicate slot in {key}")
            slot_ids.add(slot["id"])
            png_dimensions(KIT / slot["asset"])
            check(("width" in slot) != ("height" in slot), f"Invalid slot scale: {slot}")
            x, y = slot["at"]
            check(0 <= x <= 1080 and 0 <= y <= 1920, f"Out-of-bounds slot: {slot}")
            count += 1
        for connection in room["connections"]:
            left, top, right, bottom = connection["bounds"]
            check(0 <= left < right <= 1080 and 0 <= top < bottom <= 1920, f"Invalid doorway: {connection}")
            check(any(other["id"] == connection["id"] and other["to"] == key
                      for other in rooms[connection["to"]]["connections"]), f"Missing return path: {connection}")

    save = text("scripts/SaveManager.gd")
    check("user://rush_mart_cozy_save.json" in save, "Unexpected save location")
    tabs = ast.literal_eval(save.split("const TABS := ", 1)[1].split("\n\n", 1)[0])
    check(len(tabs) == 9 and sum(tab[1] for tab in tabs) == 22299, "Default clipboard changed")
    check([tab[1] for tab in tabs if tab[2] == 23] == [100, 40], "Dec 23 needs both tabs")
    check(tabs[-1][2] == 31 and '["notice"] = 26' in save, "Lease notice date changed")
    story = text("scripts/StoryManager.gd")
    chapters = ast.literal_eval(story.split("const CHAPTERS := ", 1)[1].splitlines()[0])
    quests = ast.literal_eval(story.split("const QUESTS := ", 1)[1].split("\nconst ", 1)[0])
    portraits = ast.literal_eval(story.split("const PORTRAITS := ", 1)[1].split("\nconst ", 1)[0])
    scenes = ast.literal_eval(story.split("const SCENES := ", 1)[1].split("\n\n", 1)[0])
    check(len(chapters) == 4 and len(quests) == 10, "Expected four chapters and ten quest milestones")
    check(all(coins > 0 and xp > 0 for _, coins, xp in quests), "Quest rewards need coins and XP")
    check(len(scenes) == 5 and all(2 <= len(scene) <= 3 for scene in scenes), "Story scenes must stay short")
    check({speaker for scene in scenes for speaker, _ in scene} == portraits.keys(), "Missing character portraits")
    for portrait in portraits.values():
        png_dimensions(KIT / portrait)
    print(f"PASS: Four chapters, ten guided quests and {len(portraits)} character portraits.")
    print(f"PASS: Mobile viewport, four connected rooms, {count} art slots and {len(tabs)} clipboard tabs.")


if __name__ == "__main__":
    main()
