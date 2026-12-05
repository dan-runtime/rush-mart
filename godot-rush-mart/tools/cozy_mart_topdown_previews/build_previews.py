"""Rebuild the stand-alone connected room mockups with Python 3 and Pillow."""
import argparse
from io import BytesIO
import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageOps

HERE = Path(__file__).resolve().parent
KIT = HERE.parents[1] / "assets" / "themes" / "cozy_mart_topdown"
SIZE = (1080, 1920)
LANCZOS = Image.Resampling.LANCZOS
COPIED_PROPS = "wall_chiller wall_grocery hot_food slush snack_shelf ice_cream checkout".split()
NEW_PROPS = ("vending bench stray_cat planter noodles_shelf candy_rack coffee_bar "
             "hot_water ramen_table delivery_pallet manager_desk").split()
ROOMS = set("zone1_street zone2_main_mart zone3_ramen_cafe zone4_backroom".split())


def check(condition, explanation):
    if not condition:
        raise ValueError(explanation)


def stamp(room, slot):
    with Image.open(KIT / slot["asset"]) as source:
        check(source.mode == "RGBA", slot["asset"])
        sprite = source.crop(source.getchannel("A").getbbox())
    if slot.get("mirror", False):
        sprite = ImageOps.mirror(sprite)
    check(("width" in slot) != ("height" in slot), slot)
    if "width" in slot:
        w = slot["width"]
        h = max(1, round(sprite.height * w / sprite.width))
    else:
        h = slot["height"]
        w = max(1, round(sprite.width * h / sprite.height))
    x, y = slot["at"]
    left, top = x - w // 2, y - h
    check(left >= 0 and top >= 0 and left + w <= SIZE[0] and y <= SIZE[1],
          f"Out of frame: {slot}")
    if opacity := slot.get("shadow", 0):
        rx = max(3, round(w * (0.25 if slot["asset"].startswith("characters/") else 0.43)))
        ry = max(3, round(rx * 0.14))
        blur = max(2, round(ry * 0.65))
        pad = blur * 4
        shadow = Image.new("RGBA", (2 * (rx + pad), 2 * (ry + pad)))
        ImageDraw.Draw(shadow).ellipse((pad, pad, pad + 2 * rx, pad + 2 * ry),
                                       fill=(92, 61, 46, opacity))
        room.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(blur)),
                             (x - shadow.width // 2, y - shadow.height // 2))
    room.alpha_composite(sprite.resize((w, h), LANCZOS), (left, top))


def compose(layout):
    with Image.open(KIT / layout["background"]) as bg:
        check(bg.size == SIZE and bg.format == "PNG", layout["background"])
        room = bg.convert("RGBA")
    check(room.getchannel("A").getextrema() == (255, 255), layout["background"])
    for slot in layout["slots"]:
        stamp(room, slot)
    jpg = BytesIO()
    room.convert("RGB").save(jpg, "JPEG", quality=95, subsampling=0, optimize=True)
    return jpg.getvalue()


def check_assets(compare_originals=False):
    expected = {name + "_front" for name in COPIED_PROPS + NEW_PROPS}
    check({p.stem for p in (KIT / "props").glob("*.png")} == expected, "Prop manifest differs")
    if compare_originals:
        legacy = KIT.parent / "cozy_mart"
        verified = HERE.parent / "cozy_mart_topdown_test"
        check((KIT / "theme.json").read_bytes() == (legacy / "theme.json").read_bytes(),
              "Source theme.json differs")
        for group in ("characters", "ui"):
            originals = sorted((legacy / group).glob("*.png"))
            check(bool(originals), f"Missing original {group} assets")
            check({p.name for p in originals} == {p.name for p in (KIT / group).glob("*.png")}, group)
            for path in originals:
                check(path.read_bytes() == (KIT / group / path.name).read_bytes(), path)
        for name in COPIED_PROPS:
            filename = name + "_front.png"
            check((KIT / "props" / filename).read_bytes() ==
                  (verified / filename).read_bytes(), filename)
    counts = {}
    for group in ("props", "characters", "ui"):
        files = list((KIT / group).glob("*.png"))
        for path in files:
            with Image.open(path) as im:
                check(im.mode == "RGBA" and im.format == "PNG", path)
                alpha = im.getchannel("A")
                check(alpha.getextrema() == (0, 255), path)
                x0, y0, x1, y1 = alpha.getbbox()
                check(0 < x0 < x1 < im.width and 0 < y0 < y1 < im.height, path)
        counts[group] = len(files)
    print("Verified transparent RGBA:", counts)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--verify", action="store_true", help="Check existing output without writing.")
    parser.add_argument("--compare-originals", action="store_true",
                        help="Also verify that legacy assets were copied byte for byte.")
    args = parser.parse_args()
    manifest = json.loads((KIT / "layout_slots.json").read_text(encoding="utf-8"))
    check(tuple(manifest["canvas"]) == SIZE, manifest["canvas"])
    layouts = manifest["rooms"]
    check(set(layouts) == ROOMS, layouts)
    check({layout["background"] for layout in layouts.values()} ==
          {path.relative_to(KIT).as_posix() for path in (KIT / "rooms").glob("*.png")}, "Room manifest differs")
    for key, layout in layouts.items():
        for conn in layout["connections"]:
            links = layouts[conn["to"]]["connections"]
            check(any(other["to"] == key and other["id"] == conn["id"] for other in links), conn)
            x0, y0, x1, y1 = conn["bounds"]
            check(0 <= x0 < x1 <= SIZE[0] and 0 <= y0 < y1 <= SIZE[1], conn)
        path = HERE / layout["preview"]
        data = compose(layout)
        if args.verify:
            check(path.read_bytes() == data, f"Preview does not match layout: {path.name}")
        else:
            path.write_bytes(data)
        with Image.open(path) as im:
            check(im.size == SIZE and im.format == "JPEG", path)
        print(f"{path.name}: {SIZE[0]} x {SIZE[1]}, {len(layout['slots'])} sprites")
    if args.verify or args.compare_originals:
        check_assets(args.compare_originals)


if __name__ == "__main__":
    main()
