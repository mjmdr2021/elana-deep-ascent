# Bottom bar update

1. Put the `ui_windows` folder from this zip over the one in your project, at `res://assets/ui_windows/`. It adds a `hud` folder and one reference picture. The item icons in it are the same ones you already have.
2. Paste this into Claude Code:

> Read res://assets/ui_windows/hud/README.md and fix my bottom bar as it describes.

Everything below is for Claude Code.

---

## Task

The bottom bar already exists and works. **Fix how it looks. Do not rebuild it, and do not change what it does.** The stone panel, the bars and the buttons stay where they are, at the same size.

`res://assets/ui_windows/reference/hud.png` shows the finished bar, at the bottom 200 px of a 1920x1080 screen. Open it first and match it. It is only for comparing. Its values are samples.

Find how the bar is built now, and tell me in a few lines which nodes you will change before you start.

## Rules

- Positions below are screen pixels on a 1920x1080 screen. The stone panel is at (220, 900). If the project's bar uses another origin or scale, convert them.
- Every image is already 4x. Texture filter is Nearest. Do not stretch anything.
- Keep positions on multiples of 4.
- No image may contain words or numbers. All text is Labels.
- All text on the bar uses `res://assets/ui_windows/shared/miner_label.tres` at size 40. The tiny numbers come from a smaller size. Only sizes 10, 20, 30 and 40 are sharp.
- "Dark outline" means outline size 16, color #120d0b.

## 1. Quickslots

Now the item covers the key number, and the item count is tiny.

- Use `quickslot.tscn` for each of the 10 slots, at x 660 + 60 for each slot, y 908. It draws the slot, item, key and count in the right order.
- `set_key("1")`, `set_item(icon, count)`, `set_selected(on)`. For an empty slot, call `set_item(null)`.
- The keys are 1 to 9, then 0. If the project lets the player change them, show the changed key.
- Icons are in `item_icons/`. When an item stays in a slot with 0 left, use its `_empty` icon.
- Keep the existing clicking, dragging and selecting. If the old slots handle mouse input, keep those nodes and put this look inside them. The new scene ignores the mouse, apart from its root.
- Remove the old number images and count labels. The mouse-over image is `slot_hover.png`.

## 2. Minimap

Now it is blurry, covers its wood frame and does not match the new map window.

- Replace the picture and its frame with `minimap.tscn` at (228, 908). It has the same ink and paper style as `map/map.tscn`.
- It needs the same tile data as the map window. `rebuild(rect, tile_size, kind_of)` and `set_cell(cell, kind)` work the same way as there. See `map/README.md`. Call both from the same place, so the two maps always match.
- A wall next to an explored open tile must count as explored.
- Call `set_elana(feet_position)` every frame, and `set_depth("0m")` when the depth changes.
- `tile_px` is the zoom. 1.5 shows about 20 tiles across. Change it if the old minimap showed clearly more or less.
- Put the small arrow at (284, 1056), drawn after the minimap, with nothing covering it. Use `arrow_expand.png` or `arrow_collapse.png`, whichever the bar uses now, and its `_hover` image. Keep what it does.

## 3. Buttons

Replace only these images. Keep the key letters and what the buttons do.

| Button | New images |
|---|---|
| C | `button_character_normal.png`, `_hover`, `_pressed` |
| G | `button_glint_normal.png`, `_hover`, `_pressed` |
| I | `button_inventory_normal.png`, `_hover`, `_pressed` |

## 4. Herb and ore boxes

Now the bottom is cut off, and they look broken when empty.

- Use `gauge.tscn` for both: herb at (1580, 900), ore at (1640, 900). Remove the old boxes, icons, short names and dashes.
- `show_item(id, level, amount)`: `level` is 0.0 to 1.0, and `amount` is the text to show, for example "45". The ids are listed in the script.
- When nothing is equipped, call `show_item("")`.

## 5. Text

The position is the top left corner of the Label. All are 40 px tall.

| Text | Position | Width | Align | Color | Outline |
|---|---|---|---|---|---|
| Level number, after LV | 64, 1032 | 60 | left | #fff0cf | no |
| HP, for example 110 / 110 | 660, 956 | 600 | center | #fff0cf | dark |
| Stack names | 1280, 960, then +24 for each | 180 | left | off #8a817a, active #ffd45c | no |
| Stack counts, for example x4 | 1384, 960, then +24 for each | 120 | right | off #8a817a, active #fff0cf | no |
| SP badge | 1272, 1036 | 240 | center | #fff0a8 | no |

- A stack is active when its count is above 0.
- If the stack names are images with words in them, replace them with Labels.

## 6. SP badge

Now two small lines are printed over the words "SP READY".

- Use `sp_badge_1.png` at (1272, 1044). It has no words. `sp_badge_2.png` is the brighter one, for blinking if the badge blinks now.
- Show one line: Elana's and Glint's unspent points added together, for example "6 SP READY".
- Hide the badge and its text at 0.
- For translation, use one text with a placeholder, for example `"%d SP READY"`.

## Check before you finish

1. Compare the bar with `reference/hud.png`.
2. Fill all 10 quickslots, select each one, and use an item until it reaches 0.
3. Test HP with 4 digits, level 100, a depth like 1024m, and stack counts of 10 or more. Nothing may overlap or be cut off.
4. Test herb and ore: empty, low and full.
5. Walk around and check that the minimap follows Elana and adds new parts.
6. Run with no errors, then tell me what you could not connect.
