# Moleman trade window and respec potions

1. Put the `ui_windows` folder from this zip over the one in your project, at `res://assets/ui_windows/`. It only adds files. Nothing gets replaced.
2. Paste this into Claude Code:

> Read res://assets/ui_windows/moleman_trade/README.md and connect the trade window and the respec potions to my game as it describes.

Everything below is for Claude Code.

---

## Task

`moleman_trade.tscn` is a finished Godot 4 scene. Do not rebuild or restyle it. Use it in place of how the current trade window looks: the plain boxes, the "Ore: 2/3" text and the plain Trade button.

**Look at the project first.** Keep the existing trade logic, prices, stash, inventory, save file and the way the window opens. Connect them to this scene. Do not make a second trade system. Leave the other windows alone.

`res://assets/ui_windows/reference/moleman_trade.png` shows the finished window at 1920x1080. The items, amounts and prices in it are only samples.

The scene also uses `miner_label.tres`, `NotoSans-SemiBold.ttf` and `close_*.png` from `res://assets/ui_windows/shared/`. If those were moved, fix the paths.

## Rules

- Texture filter is Nearest. The scene root already sets it.
- Every image is already 4x. Keep scale at 1 and do not stretch anything.
- Full screen Control for 1920x1080. Put it in a CanvasLayer like the other windows. If the bottom HUD should stay bright, the HUD goes on a higher CanvasLayer.
- No image contains words. All words are Labels, and the English text also works as the translation key.

## The four lists

| List | Where | Slots |
|---|---|---|
| `bag` | Left, Elana's inventory | 25 |
| `stash` | Right, Moleman's stash | 25 |
| `get` | Middle top, what she buys | 16 |
| `give` | Middle, what she pays with | 16 |

If the project can have more different items than that, tell me. Do not hide them silently.

## Script

`trade_view.gd` is already on the scene. It only handles the look.

| Function | What it does |
|---|---|
| `set_items(list, items)` | `items` is an Array of `{"icon": Texture2D, "count": int}`. Call it again each time something moves |
| `set_needs(rows)` | What he wants. See below |
| `set_trade_enabled(on)` | Lights up the TRADE button, or turns it gray |
| `set_note(list, title, text)` | The paper note under a bag. `list` is `bag` or `stash`. Two lines fit |
| `focus_first()` | Call it each time the window opens |

| Signal | When |
|---|---|
| `item_pressed(list, index, mouse_button)` | An item is clicked, or chosen with `ui_accept` |
| `item_hovered(list, index)` | The mouse or focus is on an item. `index` is -1 when it leaves |
| `trade_pressed` | TRADE |
| `close_pressed` | The X |

- Clicking an item must do what it does now. If the project also has right click, drag, or moving a whole stack, keep that.
- Pause, `ui_cancel` and what happens to items left in the trays when the window closes: same as now. Items must never get lost.
- `item_hovered`: show the item's name, and under it how many she has for `bag`, or the price for `stash`. Use the real price from the project.

## What he wants

```gdscript
trade.set_needs([
	{"name": "HERBS", "have": 6, "need": 10},
	{"name": "ORES", "kind": "ores", "have": 10, "need": 10},
])
```

- `need` is the total price of everything in `get`. `have` is what is in `give`.
- Any herbs count for HERBS and any ores count for ORES, unless the project's prices already say something else.
- If a trade needs only one of them, give only that row. It moves to the middle by itself. If nothing is in `get`, give `[]`.
- If he wants one certain item, use its name and add `"icon"` with its icon from `item_icons/`. A long name takes the place of the bar.
- Turn TRADE on only when something is in `get` and every row has enough. The real check must still happen in the trade code when it is pressed.

If the project's trades only know about ores today, add herbs to the price in the same way the ore price works. **Do not make up prices.** Keep the ones that are there, and list which items still need one from me.

## Respec potions

There are only two. If the project already has them as items, only give them these pictures. The colored squares they use now were pink and teal.

| Item | Slot icon, 48x48 | Not owned | Big picture, 152x152 |
|---|---|---|---|
| Elana's respec potion | `item_icons/icon_elana_respec.png` | `icon_elana_respec_empty.png` | `moleman_trade/picture_elana_respec.png` |
| Glint's respec potion | `item_icons/icon_glint_respec.png` | `icon_glint_respec_empty.png` | `moleman_trade/picture_glint_respec.png` |

- Use the icons like the herb and ore icons in `item_icons/`, everywhere an item icon shows.
- The big pictures are for a page or a popup, at scale 1. Do not add new pages for them unless I ask.
- **What they do:** Elana's gives back all skill points spent in her tree, and Glint's does the same for his tree. If the project already has a respec, use it. If not, tell me how skill points are saved and ask me before you build it.
- A potion must not be used up if there is nothing to give back.

## Check before you finish

1. Open the trade: both bags show the right items and amounts.
2. Put an item in `get`: the price shows. Add payment: the bars fill, then turn green, and TRADE lights up.
3. Trade: items move the right way, amounts are right in the bag, the stash and after loading a save.
4. A trade that costs only ores, one that costs only herbs, and one that costs both.
5. Close the window with items still in the trays: nothing is lost or doubled.
6. Mouse, keyboard and gamepad all work.
7. The inventory window and the quick slots still look and work the same.
8. Run with no errors, then tell me what you could not connect.
