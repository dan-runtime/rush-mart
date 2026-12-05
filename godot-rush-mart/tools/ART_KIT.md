# Rush Mart 24/7 Phase 1 art kit

The 19 PNGs are standalone RGBA textures. The room contains the architecture, lighting, and entry mat. All furniture and characters are separate. The included JPG is a contact sheet, not a game texture.

## Godot placement

Keep the room at native size as a background. With a top-left origin, the rear floor corner is `(540, 577)`. One floor tile along either axis steps by `(48, 24)` or `(-48, 24)`. The entry is baked into the lower-left edge, so keep the walkable floor inside that threshold.

Set `y_sort_enabled` on the common Node2D for actors and props. Place each actor or prop root at its ground contact, and place its child Sprite2D with `centered = false` and `offset = -anchor`. The anchors below are source-image pixels, measured from the top-left corner. Scale the Sprite2D, not the world ground coordinates.

| Sprite | Suggested anchor (x, y) | Starting scale |
| --- | --- | --- |
| Drink cooler | (238, 380) | 0.625 |
| Snack shelf | (228, 385) | 0.625 |
| Hot food bar | (272, 346) | 0.625 |
| Slurpee machine | (199, 398) | 0.625 |
| Checkout counter | (233, 396) | 0.625 |
| All six characters | (194, 406) | 0.44 |

The checkout anchor is a starting point. Tall props with large footprints can need separate occlusion regions if actors must walk behind one part while standing in front of another.

## Regenerate or verify

Use Python 3 and Pillow. The generator uses Windows Segoe UI when available.

```powershell
python godot-rush-mart/tools/generate_art.py --preview godot-rush-mart/tools/phase1-preview.jpg
python godot-rush-mart/tools/generate_art.py --verify-only
```
