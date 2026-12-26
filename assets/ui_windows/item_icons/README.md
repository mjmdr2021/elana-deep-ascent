# Small herb and ore icons

1. Put the `ui_windows` folder from this zip over the one in your project, at `res://assets/ui_windows/`. It only adds a new `item_icons` folder. Nothing gets replaced.
2. Paste this into Claude Code:

> Read res://assets/ui_windows/item_icons/README.md and add the herb and ore icons to my inventory and quickslots as it describes.

Everything below is for Claude Code.

---

## Task

The inventory window and the quickslot bar (1 to 0) already exist. **Do not rebuild or restyle them, and do not change how items work.** Only add these icons.

First look at how items get their icon now. If each item has a data file or resource with an icon, set it there once, so the inventory and quickslots both use it. Do not make a second item list.

## Icons

All are in `res://assets/ui_windows/item_icons/`.

| Item | Icon | When the player has 0 |
|---|---|---|
| Heal Herb | `icon_heal_herb.png` | `icon_heal_herb_empty.png` |
| Power Shroom | `icon_power_shroom.png` | `icon_power_shroom_empty.png` |
| Agility Puffball | `icon_agility_puffball.png` | `icon_agility_puffball_empty.png` |
| Fire Bloom | `icon_fire_bloom.png` | `icon_fire_bloom_empty.png` |
| Frost Fruits | `icon_frost_fruits.png` | `icon_frost_fruits_empty.png` |
| Elec Coral | `icon_elec_coral.png` | `icon_elec_coral_empty.png` |
| Sword Ore | `icon_sword_ore.png` | `icon_sword_ore_empty.png` |
| Chain Claw Ore | `icon_chain_claw_ore.png` | `icon_chain_claw_ore_empty.png` |
| Spear Ore | `icon_spear_ore.png` | `icon_spear_ore_empty.png` |
| Warhammer Ore | `icon_warhammer_ore.png` | `icon_warhammer_ore_empty.png` |

If the project uses other ids, keep the project's and match by name.

## Rules

- Every icon is 48x48 and already 4x. Show it at scale 1, texture filter Nearest. Do not stretch it to fill the slot.
- Slots are 56x56 in both places, so put the icon at (4, 4) inside the slot. If a slot in the project has another size, center the icon and keep it on whole multiples of 4.
- Drawing order in a slot, back to front: slot, icon, hover or selected border, number.
- Quickslots: keep the key number in the top left corner, on top of the icon, with a 4 px dark outline so it stays readable.
- Item count: bottom right corner of the slot, `miner_label.tres` at size 40, also with a dark outline. Hide it if the count is 1 or less. If the game already shows the count somewhere, keep that.
- Use the `_empty` icon only when an item stays in a quickslot with 0 left. In the inventory, an item with 0 left disappears as it does now.
- Icons must not block mouse clicks or drag and drop.
- The bigger `picture_*.png` files in `herbs_and_ores/` are only for the Herbs & Ores book. Do not use them here.

## Check before you finish

1. Put all 10 items in the inventory and check that each icon matches its name.
2. Put items in quickslots, use one until it reaches 0 and check that it turns gray. Pick up more and check that the color comes back.
3. Run with no errors, then tell me anything you could not match.
