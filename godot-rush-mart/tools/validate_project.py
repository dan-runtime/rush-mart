"""Offline Rush Mart v2 integrity checks. See playtest.gd for gameplay checks."""
import ast
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def check(ok, message):
    if not ok:
        raise ValueError(message)


def text(relative):
    return (ROOT / relative).read_text(encoding="utf-8")


def main():
    config = text("project.godot")
    for setting in (
        'config/features=PackedStringArray("4.3", "GL Compatibility")',
        'run/main_scene="res://scenes/MainStore.tscn"',
        "window/size/mode=3",
        "window/size/viewport_width=1080",
        "window/size/viewport_height=1920",
        "window/size/window_width_override=450",
        "window/size/window_height_override=800",
        'window/stretch/mode="canvas_items"',
        'window/stretch/aspect="expand"',
        'renderer/rendering_method="gl_compatibility"',
    ):
        check(setting in config, f"Missing project setting: {setting}")

    scene = text("scenes/MainStore.tscn")
    check('type="Camera2D"' in scene and 'type="CanvasLayer"' in scene, "Camera or HUD layer missing")

    art = []
    for kit, expected_count in [("assets", 19), ("assets_v2", 31)]:
        pngs = sorted((ROOT / kit).rglob("*.png"))
        check(len(pngs) == expected_count, f"Wrong PNG count in {kit}")
        for png in pngs:
            header = png.read_bytes()[:26]
            check(header[:16] == b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR", f"Invalid PNG: {png.name}")
            width, height, bit_depth, mode = struct.unpack(">IIBB", header[16:])
            check(width > 0 and height > 0 and (bit_depth, mode) == (8, 6), f"Not RGBA8: {png.name}")
            art.append(png)
    check(len(list((ROOT / "assets_v2/zones").glob("*.png"))) == 5, "Missing room shell")
    check(len(list((ROOT / "assets_v2/merge_tokens").glob("*.png"))) == 8, "Missing merge token")

    save = text("scripts/SaveManager.gd")
    check("user://rush_mart_v2_save.json" in save, "Unexpected save location")
    tabs = ast.literal_eval(save.split("const TABS := ", 1)[1].split("\n\n", 1)[0])
    check(len(tabs) == 9 and sum(tab[1] for tab in tabs) == 22299, "Default ledger changed")
    check([tab[1] for tab in tabs if tab[2] == 23] == [100, 40], "Dec 23 needs both tabs")
    check(tabs[-1][2] == 31 and '["notice"] = 26' in save, "Lease notice date changed")

    print(f"PASS: Fullscreen project settings, {len(art)} RGBA PNGs, and {len(tabs)} default tabs.")


if __name__ == "__main__":
    main()
