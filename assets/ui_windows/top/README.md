# Top of the screen

1. Put the `ui_windows` folder from this zip over the one in your project, at `res://assets/ui_windows/`. It adds a `top` folder and two reference pictures. The item icons in it are the same ones you already have.
2. Paste this into Claude Code:

> Read res://assets/ui_windows/top/README.md and add the area name, pickup notes and boss HP bar to my game as it describes.

Everything below is for Claude Code.

---

## Task

Add three finished Godot 4 scenes to the game. Do not rebuild or restyle them. All three are hidden or empty until something happens, then go away by themselves. The top left stays empty on purpose.

| Scene | Where | When |
|---|---|---|
| `area_name.tscn` | top center | Elana enters a different area |
| `pickups.tscn` | top right | Elana picks something up |
| `boss_bar.tscn` | top center | during a boss fight |

`res://assets/ui_windows/reference/top_exploring.png` and `top_boss.png` show the look. They are only for comparing. Their names and numbers are samples, and the bottom bar in them is an old one.

**Look at the project first.** Use the areas, pickups and boss HP the game already has. If the game already shows one of these three in another way, replace that look and do not show it twice. Tell me in a few lines how you will connect each one before you start.

## Rules

- Put one of each in the same CanvasLayer as the bottom bar, below the big windows (inventory, map, pause and so on).
- They fill the screen and ignore the mouse. Do not change that.
- Texture filter is Nearest. All images are already 4x. Do not stretch them.
- No image contains words. Send every name through `tr()`.
- Do not make up area names or boss names. If one is missing, tell me and skip it.

## Area name

```gdscript
area_name.show_area(tr("AREA_KEY"))
```

- It fades in, stays for about 2.5 seconds, then fades out. The times are `fade_in`, `hold` and `fade_out`.
- **Only show it when Elana enters an area that is different from the one she was in.** Remember the current area and compare. Moving between rooms of the same area must not show it.
- Do not show it when she respawns in the same area, when a window closes or when the game is unpaused. When a save is loaded, show it once.
- If she steps back and forth over the border, wait at least 10 seconds before showing the same name again.
- If the game has no areas yet, only rooms, do not guess which rooms belong together. Make one simple place where I can give each room an area name, and tell me where it is.
- The letters are A to Z, numbers, common punctuation and accented Latin letters. Small letters show as capitals.

## Pickups

```gdscript
pickups.add_pickup(tr("SPEAR_ORE"), preload("res://assets/ui_windows/item_icons/icon_spear_ore.png"), 2)
```

- Call it wherever an item is really added to the inventory: herbs, ores, boss items and lore notes.
- Picking up more of the same item adds to the note that is already showing. At most 5 notes show at once.
- Do not call it when a save is loaded, or when an item is only moved between slots.
- Use the item's own icon. Icons are 48x48. For a lore note, use a picture the project already has for it. If there is none, tell me.

## Boss HP bar

```gdscript
boss_bar.show_boss(tr("BOSS_KEY"), hp, max_hp)
boss_bar.set_hp(hp)      # each time the boss HP changes
boss_bar.hide_boss()
```

- Show it when the fight really starts, not when the boss is only near.
- Hide it when the boss dies, when Elana dies and when she leaves the fight.
- After a hit, the lost part stays pale for a moment, then shrinks. The script does this.
- For a boss with a second phase, call `show_boss` again with the new HP.
- If a normal HP bar floats above the boss, hide that one for bosses. Keep it for normal enemies.

## So they do not overlap

- When a boss fight starts, call `area_name.hide_now()`. Do not show an area name during the fight.
- The stone tips (`system_hint`) also use the top center, if the project has them. While the boss bar is showing, set the tip's `top_margin` to 152. Set it back to 64 after. If a tip is showing when Elana enters a new area, show the area name after the tip is gone.

## Check before you finish

1. Walk between two rooms of the same area: no name. Enter a different area: the name shows once and fades.
2. Respawn, pause and open a window: no name.
3. Pick up one item, several of the same, and more than 5 different ones quickly.
4. Fight a boss: start, hits, death. Also die in the fight and try again. The bar must start full.
5. Run with no errors, then tell me what you could not connect.
