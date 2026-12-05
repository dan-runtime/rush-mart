# Cozy Mart Top-Down

Four connected Rush Mart 24/7 room mockups and a separate, self-contained art kit at
`../../assets/themes/cozy_mart_topdown/`. The rooms are full-bleed 1080 × 1920 PNGs.
Doors and passages are painted into the room backgrounds. Furniture, characters
and UI are separate transparent PNGs. The original theme metadata, characters,
UI and seven verified props are preserved byte for byte. The new kit ID is in
`layout_slots.json`; the copied `theme.json` retains its original ID.

The requested new-prop list names **11** sprites, and all 11 are included. The
preview layout records the three reciprocal visual connections and every sprite's
placement, size and draw order. It does not add game navigation or change a scene.

## Reproduce or verify

Run from this directory with Python 3 and Pillow (built with Pillow 12.3.0).

```powershell
python build_previews.py
python build_previews.py --verify
python build_previews.py --verify --compare-originals
```

The last command additionally compares inherited assets to the two original
directories. Rebuilding and ordinary verification do not require those originals
or any generated source files. See `generation_prompts.json` for the built-in image
generation prompts. The previews are pure art composites with no HUD.