# Map window

1. Put the `ui_windows` folder from this zip over the one in your project, at `res://assets/ui_windows/`. It only adds a `map` folder and one reference picture. Nothing gets replaced.
2. Paste this into Claude Code:

> Read res://assets/ui_windows/map/README.md and use the new map window in my game as it describes.

Everything below is for Claude Code.

---

## Task

`map.tscn` is a finished Godot 4 scene: an old paper map the player can drag and zoom. It draws the level by itself, in ink, from tile data. Use it in place of how the current map window (M key) looks. Do not rebuild or restyle it.

**Look at the project first.** The current map already knows which tiles are open, which are walls and which are explored, and marks the characters with a red and a yellow dot. Keep all of that: the exploring code, the saved data and the input. Only send the data to this scene instead of drawing the old picture. Do not make a second exploring system. Do not change the small minimap in the HUD.

Before you change anything, tell me in a few lines how the current map stores explored tiles, and how you will connect it.

`res://assets/ui_windows/reference/map.png` shows the look, made from my level. It is only for comparing.

The scene also uses `miner_label.tres` and `close_*.png` from `res://assets/ui_windows/shared/`. If files were moved, fix the paths in the scene, and `DIR` in the script.

## Sending the level

```gdscript
# layer is the level's tile layer. Use the project's own explored and solid checks.
map.rebuild(layer.get_used_rect().grow(1), Vector2(layer.tile_set.tile_size), func(cell: Vector2i) -> int:
	if not is_explored(cell):
		return InkMapWindow.UNKNOWN
	return InkMapWindow.WALL if is_solid(cell) else InkMapWindow.OPEN)
```

- Call `rebuild` when the window opens. If tiles get explored while it is open, call `set_cell(cell, kind)` for each one.
- **A wall next to an explored open tile must count as explored.** Then it gets an ink line and pen strokes. If it is unknown, the map draws a dotted line there, which means "not explored yet".
- If the current map stores explored as a soft value from 0 to 1, count it as explored from about 0.5.
- If platforms or doors are not in the tile layer but show on the current map, include them the same way it does now.
- All positions below must be in the same space as the tile layer. If the layer is moved or scaled, use `layer.to_local(node.global_position)`.
- If the level is made of several rooms or layers, use the same shared grid the current map uses.

## Characters

```gdscript
map.set_elana(elana_feet_position)
map.set_glint(glint_position)
map.find_elana()   # call it when the window opens
```

Positions are where the feet touch the floor, not the middle of the body. Red was Elana and yellow was Glint on the old map. Check this in the code.

## Icons

```gdscript
map.clear_icons()
map.add_icon("moleman", position, "MOLEMAN")
```

| Kind | What it marks | Name tag |
|---|---|---|
| `moleman` | The Moleman | MOLEMAN |
| `respawn` | Elana's respawn points | RESPAWN POINT |
| `ore` | Spots where ore can be mined | ORE |
| `ritual` | Ritual nodes | RITUAL NODE |

- Find these in the project and add one icon for each. Use the spot on the floor where it stands.
- An icon stays hidden until the player has explored that spot. The script does this.
- Pointing at an icon shows its name tag. The name goes through `tr()`, so it can be translated. If the project has better names, such as the kind of ore, use those.
- If places are only loaded when their room is loaded, save each spot the first time it loads, together with the explored tiles, so the icon does not disappear.
- If a mined ore spot never comes back, remove its icon.
- If something in the table does not exist in the project yet, skip it and tell me.

## Opening, closing and controls

- Keep the project's input action for the map. Close with the X (`close_pressed`) and `ui_cancel` too.
- If the project pauses the game for windows, do the same, and set `process_mode` to When Paused or Always.
- Already working in the scene: drag with the left mouse button, zoom with the wheel or the + and - buttons, and the eye button goes back to Elana. `ui_left`, `ui_right`, `ui_up` and `ui_down` move the map, which also covers a gamepad.
- If the project has gamepad support, connect two buttons to `zoom(1)` and `zoom(-1)`, and one to `find_elana()`.

## Rules

- Do not change the size of `Canvas`. It is 380x177 on purpose and is shown 4x bigger, so the map has the same pixel size as the rest of the art.
- Texture filter is Nearest. All images are already 4x. Do not stretch them. `tag.png` is a 9-slice, 24 px margins, already set up.
- No image contains words. The title, the drag hint and the name tags are Labels, and the English text works as the translation key.
- `ZOOMS` in the script sets the zoom steps, in art pixels per tile. If the level is very big or very small, change the numbers there.

## Check before you finish

1. Compare the shape with the old map. Every cave, wall and platform must be in the same place.
2. Explore a new spot, open the map, and check that it was added. Save, restart and check that it is still there.
3. Check that Elana, Glint and every icon stand in the right place at every zoom step.
4. Drag to all four edges, zoom in and out, and press the eye button.
5. Run with no errors, then tell me what you could not connect.
