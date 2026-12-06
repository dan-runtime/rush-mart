# Rush Mart 24/7

Version 8 · The Midnight Comeback

Open this Godot 4.7.2 project or double-click the **Play Rush Mart 24-7.bat**
launcher in the parent folder. Desktop starts in a 450 × 800 window. Press
**F11** for fullscreen and again to return to portrait preview.

- The prologue starts on a fresh save. The quest pill guides you through ten
  milestones across four chapters. A gold **Claim** button awards coins and
  XP. Open **Story** to replay unlocked chapters.
- Scroll or pinch to zoom from 1× to 1.45×. At higher zoom, drag or swipe to
  move around. Doorways and the room pills use the same unlock rules.
- Tap the front shopper's coin bubble to scan an order. Tap shelves marked
  **Refill** to replenish them. The Cashier Helper and Restocker can do these
  jobs for you. Customers sometimes chat or drop a glowing tip after checkout.
  Tap it before it fades to collect 25 coins.
- Buy fixtures in **Decor**. The purchase takes you to the installed fixture
  or newly opened room. Visit Mochi on the Street for a coin bonus, and tap
  golden Backroom crates for free R&D draws.
- In **R&D**, open crates and tap a matching pair on the 4 × 3 board. Merged
  ingredients unlock recipes and shop bonuses.
- **Clipboard** starts with nine fictional shop tabs. Hold **Hold to peek** to
  reveal a private note. Alert previews never show the note. Open any tab to
  edit it or confirm deletion. Monthly due days that don’t exist in a short
  month fall on its last day. Settling a tab grants 500 coins, three crates,
  and 15 seconds of double checkout earnings.
- After at least a minute away, **Welcome Back!** shows the coins credited
  based on your Facility and Service ratings, up to eight hours. **Sound**
  mutes both procedural café music and shop cues.

Progress saves to `user://rush_mart_cozy_save.json`. The **Theme** picker
is a separate visual setting and does not write to that save. Use **Reset Save
(Dev)** at the bottom of **Story** or **Theme** to delete local progress and
restart at the Prologue. On Web, the first tap or click starts the music if
sound is enabled.

## Theme packs

`scripts/ThemeManager.gd` loads `assets/themes/<theme_id>/theme.json` and
`layout_slots.json`. A compatible pack provides the same four room IDs and
gameplay slot IDs, with its own art, palette, room layout and doorway bounds.
Placements use bottom-center anchors measured after trimming transparent PNG
padding. Optional `slot_tuning` entries in the theme manifest adjust sprite
height and ordering without modifying the artwork or the layout reference.
The game owns unlocks, inventory, routes between semantic anchors and saves.

When exporting, include `assets/themes/*/*.json` in the non-resource file
filter. Godot's runtime reads those manifests directly as JSON.

## Checks

Run from the project directory with Godot 4.7.2.

```powershell
godot --headless --path . --import
godot --headless --path . --quit-after 90
godot --headless --path . --script res://tools/playtest.gd
python tools/validate_project.py
```

The gameplay test covers story progression and replay, offline earnings,
Clipboard editing and deletion, tips, and room interactions. It uses in-memory
shops and a temporary file to check save rotation. It does not write to the player’s save. Omit `--headless` and add
`-- --capture` to capture the rendered portrait and tall layouts in the
Windows temp directory.
