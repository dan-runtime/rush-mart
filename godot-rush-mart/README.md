# Rush Mart 24/7

Open this Godot project or double-click the existing **Play Rush Mart 24-7.bat**
launcher in the parent folder. The game starts fullscreen. Press **F11** to
switch to the **450 × 800** desktop preview or to return to fullscreen. On the
command line, pass `-- --portrait-preview` to start in the smaller window.

- Drag or swipe the store to look around. Use the pills to visit rooms.
- Tap a shopper's coin bubble or the register to check them out. Tap low shelves
  to refill them. The Cashier Helper and Restocker can take over these tasks.
- Buy the **Mart Fit-Out** in Decor to change the look of Main Mart and unlock its
  additional fixtures. Use Decor to unlock the Ramen Corner and Backroom.
- In R&D, open a crate and tap two matching ingredients. The Recipe Book shows
  which ingredient pairs each recipe needs.
- Clipboard alerts are in-game previews. Hold **Hold to peek** to see a note.
  **SETTLE** records the tab as settled in the game and starts 15 seconds of
  double checkout earnings. It does not pay or connect to any real account.

Progress automatically saves to `user://rush_mart_v2_save.json`.

## Checks

Run these from the project directory using Godot 4.7.2.

```powershell
godot --headless --path . --import
godot --headless --path . --quit-after 90
godot --headless --path . --script res://tools/playtest.gd
python tools/validate_project.py
```

The playtest uses a disposable in-memory save. For rendered 450 × 800
screenshots, omit `--headless` and add `-- --capture` to the playtest command.
It writes the PNGs to the current Windows temp directory.
