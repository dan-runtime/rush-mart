"""Assemble the art-only Cozy Mart previews and validate the deliverables."""
import argparse
import json
from math import pi, sin
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageOps

HERE = Path(__file__).resolve().parent
KIT = HERE.parents[1] / "assets" / "themes" / "cozy_mart"
SIZE = (1080, 1920)
R = Image.Resampling.LANCZOS
GROUPS = {
    "rooms": "zone1_street zone2_main_starter zone2_main_upgraded zone3_ramen_cafe zone4_backroom",
    "props": "drink_cooler snack_shelf hot_food_bar slurpee_machine checkout_counter vending_machine stray_cat street_bench potted_plant ramen_bar_table coffee_bar delivery_pallet",
    "characters": "manager cashier_helper staff_barista staff_restocker staff_greeter customer_1 customer_2 customer_3 customer_vip customer_seated_1",
    "ui": "coin_icon clipboard_icon icon_ramen icon_drink icon_coffee icon_hotdog icon_slurpee token_crate",
}
GROUPS = {group: names.split() for group, names in GROUPS.items()}
GROUP = {name: group for group, names in GROUPS.items() for name in names}
PICS = {name: KIT / group / (name + ".png") for name, group in GROUP.items()}


def ingest(sources):
    for name, source in sources.items():
        path = PICS[name]
        path.parent.mkdir(parents=True, exist_ok=True)
        with Image.open(source) as im:
            if GROUP[name] == "rooms":
                rgb = ImageOps.fit(im.convert("RGB"), SIZE, R)
                # Open up the playable floor without cropping either HUD-safe edge.
                w, h = SIZE
                lift = {"zone1_street": 76, "zone2_main_starter": 244,
                        "zone2_main_upgraded": 165, "zone3_ramen_cafe": 182,
                        "zone4_backroom": 197}[name]
                def sample(y):
                    return y + lift * sin(pi * y / h) ** 2
                mesh = [((0, y, w, ny), (0, sample(y), 0, sample(ny),
                                          w, sample(ny), w, sample(y)))
                        for y in range(0, h, 24) for ny in [min(y + 24, h)]]
                out = rgb.transform(SIZE, Image.Transform.MESH, mesh, Image.Resampling.BICUBIC)
            else:
                assert im.mode == "RGBA", (name, im.mode)
                alpha = im.getchannel("A")
                low, high = alpha.getextrema()
                assert low == 0 and high >= 247, (name, low, high)
                if high != 255:
                    im = im.copy()
                    alpha = alpha.point(lambda v: min(255, round(v * 255 / high)))
                    im.putalpha(alpha)
                bounds = alpha.point(lambda v: 255 if v >= 12 else 0).getbbox()
                assert bounds, name
                out = im.crop(bounds)
                limit = {"props": (512, 512), "characters": (420, 460), "ui": (240, 240)}
                out.thumbnail(limit[GROUP[name]], R)
                out = ImageOps.expand(out, border=8, fill=(0, 0, 0, 0))
            out.save(path, optimize=True)


# Entries are sprite, ground-contact x and y, visible height, and optional mirror.
# Sorting by the ground contact keeps overlapping sprites independent of image padding.
LAYOUTS = {
    "street": ("zone1_street", [
        ("vending_machine", 151, 1200, 281),
        ("street_bench", 369, 1303, 158),
        ("stray_cat", 363, 1228, 71),
        ("potted_plant", 979, 1267, 142),
        ("potted_plant", 239, 1322, 85, True),
        ("staff_greeter", 690, 1219, 163),
        ("customer_1", 794, 1467, 163),
        ("customer_3", 457, 1518, 164, True),
    ]),
    "main_mart": ("zone2_main_upgraded", [
        ("drink_cooler", 167, 1043, 324),
        ("snack_shelf", 412, 1114, 234),
        ("hot_food_bar", 840, 1040, 244),
        ("slurpee_machine", 964, 1160, 222),
        ("snack_shelf", 156, 1371, 238),
        ("manager", 856, 1271, 176),
        ("checkout_counter", 822, 1385, 233),
        ("customer_1", 723, 1518, 171, True),
        ("customer_2", 465, 1322, 159, True),
        ("customer_vip", 356, 1549, 176),
        ("potted_plant", 64, 1480, 94),
    ]),
    "ramen_cafe": ("zone3_ramen_cafe", [
        ("potted_plant", 91, 1131, 140),
        ("staff_barista", 315, 1119, 188, True),
        ("coffee_bar", 263, 1223, 238),
        ("ramen_bar_table", 695, 1212, 188),
        ("customer_seated_1", 781, 1263, 166),
        ("ramen_bar_table", 403, 1480, 205),
        ("customer_seated_1", 313, 1517, 175, True),
        ("customer_2", 881, 1480, 173),
    ]),
}


def load_sprite(name):
    with Image.open(PICS[name]) as im:
        return im.crop(im.getbbox())


def stamp(base, name, x, y, height, mirror=False):
    sprite = load_sprite(name)
    sprite = sprite.resize((max(1, round(sprite.width * height / sprite.height)), height), R)
    if mirror:
        sprite = ImageOps.mirror(sprite)
    if name != "stray_cat":
        radius = round(sprite.width * (0.42 if GROUP[name] == "props" else 0.26))
        depth = max(5, round(radius * 0.24))
        blur = max(3, round(depth * .58))
        pad = blur * 4
        shadow = Image.new("RGBA", (2 * (radius + pad), 2 * (depth + pad)))
        ImageDraw.Draw(shadow).ellipse((pad, pad, pad + 2 * radius, pad + 2 * depth),
                                       fill=(100, 53, 37, 68))
        base.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(blur)),
                             (x - radius - pad, y - depth - pad))
    base.alpha_composite(sprite, (x - sprite.width // 2, y - height))


def font(size, face="segoeuib.ttf"):
    name = Path("C:/Windows/Fonts") / face
    return ImageFont.truetype(str(name), size) if name.is_file() else ImageFont.load_default(size=size)


def kit_sheet():
    w, h = 1440, 2240
    sheet = Image.new("RGB", (w, h), "#fff3df")
    d = ImageDraw.Draw(sheet)
    ink = "#5c3d2e"
    d.rounded_rectangle((64, 50, 1376, 215), radius=36, fill="#f8dfba")
    d.text((96, 76), "RUSH MART 24/7  /  THEME 01", font=font(22), fill="#80563d")
    d.text((91, 110), "Cozy Mart asset kit", font=font(57, "georgiab.ttf"), fill=ink)
    d.text((1306, 151), "30 ISOLATED SPRITES", anchor="ra", font=font(21), fill=ink)
    y = 254
    specs = (("characters", "01   Shop crew & customers", "#b8ddcc", 5, 235),
             ("props", "02   Furniture & street details", "#f6cd9f", 4, 242),
             ("ui", "03   Food & utility icons", "#f4c1ad", 4, 200))
    labels = {"slurpee_machine": "Slush machine", "icon_slurpee": "Frozen slush",
              "customer_seated_1": "Seated customer", "customer_vip": "VIP customer"}
    for group, title, accent, cols, cell_h in specs:
        d.rounded_rectangle((65, y, 1375, y + 44), radius=15, fill=accent)
        d.text((85, y + 20), title, anchor="lm", font=font(23), fill=ink)
        y += 58
        gap = 15
        cell_w = (1310 - (cols - 1) * gap) // cols
        for index, name in enumerate(GROUPS[group]):
            row, col = divmod(index, cols)
            x = 65 + col * (cell_w + gap)
            top = y + row * (cell_h + gap)
            d.rounded_rectangle((x, top, x + cell_w, top + cell_h), radius=19,
                                fill="#fff9ed", outline="#ecd3b5", width=2)
            sprite = load_sprite(name)
            sprite.thumbnail((cell_w - 32, cell_h - 62), R)
            sheet.paste(sprite, (x + (cell_w - sprite.width) // 2,
                                 top + 12 + (cell_h - 60 - sprite.height) // 2), sprite)
            label = labels.get(name, name.removeprefix("staff_").removeprefix("icon_").replace("_", " ").capitalize())
            d.text((x + cell_w // 2, top + cell_h - 22), label, anchor="mm", font=font(19), fill=ink)
        y += ((len(GROUPS[group]) + cols - 1) // cols) * (cell_h + gap) + 19
    d.text((65, h - 36), "COZY MART  /  GOUACHE GAME ART", font=font(18), fill="#80563d")
    sheet.save(HERE / "preview_cozy_kit_sheet.jpg", quality=94, subsampling=0, optimize=True)


def build():
    for name, (room, entries) in LAYOUTS.items():
        base = Image.open(PICS[room]).convert("RGBA")
        for entry in sorted(entries, key=lambda item: item[2] + (155 if item[0] == "stray_cat" else 0)):
            stamp(base, *entry)
        base.convert("RGB").save(HERE / f"preview_cozy_{name}.jpg", quality=94, subsampling=0, optimize=True)
    kit_sheet()


def verify():
    for name, path in PICS.items():
        assert path.stat().st_size > 0, path
        with Image.open(path) as im:
            im.load()
            assert im.format == "PNG", path
            if GROUP[name] == "rooms":
                assert im.size == SIZE and im.mode == "RGB", path
            else:
                assert im.mode == "RGBA", path
                a = im.getchannel("A")
                assert a.getextrema() == (0, 255), path
                box = a.getbbox()
                assert box and box[0] and box[1] and box[2] < im.width and box[3] < im.height, path
                assert a.histogram()[0] > im.width * im.height * .08, path
    for name in (*LAYOUTS, "kit_sheet"):
        with Image.open(HERE / f"preview_cozy_{name}.jpg") as im:
            im.load()
            assert im.size == (SIZE if name in LAYOUTS else (1440, 2240)), name
    theme = json.loads((KIT / "theme.json").read_text(encoding="utf-8"))
    assert theme["id"] == "cozy_mart"
    assert set(theme["palette"]) == {"surface", "border", "text", "accent_mint",
                                     "accent_gold", "accent_coral", "ink"}
    print("Verified 5 opaque full-bleed rooms, 30 RGBA sprites, 4 JPGs and theme metadata.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--sources", type=Path, help="Optional JSON map from asset stem to original image path")
    parser.add_argument("--ingest-only", action="store_true")
    parser.add_argument("--verify-only", action="store_true")
    args = parser.parse_args()
    if args.sources:
        ingest(json.loads(args.sources.read_text(encoding="utf-8-sig")))
    if not args.ingest_only:
        if not args.verify_only:
            build()
        verify()

