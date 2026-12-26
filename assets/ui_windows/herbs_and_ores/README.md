# Herb and ore pictures

1. Put the `ui_windows` folder from this zip over the one in your project, at `res://assets/ui_windows/`. It only adds files. Nothing gets replaced.
2. Paste this into Claude Code:

> Read res://assets/ui_windows/herbs_and_ores/README.md and add the herb and ore pictures to my Herbs & Ores window as it describes.

Everything below is for Claude Code.

---

## Task

The Herbs & Ores window is already built and connected. **Do not rebuild it, restyle it or change how it works.** Only add these 10 pictures, so each page shows its own herb or ore.

First look at how the window fills its pages now, and add the pictures there. If herbs and ores already have a data file or resource, put the picture in it. Do not make a second list.

## Pictures

All are in `res://assets/ui_windows/herbs_and_ores/`.

| Tab | Page | Name | Picture |
|---|---|---|---|
| herbs | 1 | Heal Herb | `picture_heal_herb.png` |
| herbs | 2 | Power Shroom | `picture_power_shroom.png` |
| herbs | 3 | Agility Puffball | `picture_agility_puffball.png` |
| herbs | 4 | Fire Bloom | `picture_fire_bloom.png` |
| herbs | 5 | Frost Fruits | `picture_frost_fruits.png` |
| herbs | 6 | Elec Coral | `picture_elec_coral.png` |
| ores | 1 | Sword Ore | `picture_sword_ore.png` |
| ores | 2 | Chain Claw Ore | `picture_chain_claw_ore.png` |
| ores | 3 | Spear Ore | `picture_spear_ore.png` |
| ores | 4 | Warhammer Ore | `picture_warhammer_ore.png` |

If the project uses other ids or another page order, keep the project's and match by name.

## Rules

- Set the picture as the texture of the `Picture` node in `herbs_and_ores.tscn`.
- Every picture is 152x152 and already 4x. Show it at scale 1, texture filter Nearest. The node's original spot is x 612, y 352, size 152x152. If it was moved or scaled for something else, put it back to that.
- If an entry is not found yet, use the same picture as a dark silhouette: set `self_modulate` on `Picture` to #2e1a0c. Set it back to white for found entries. If the window already has its own look for this, keep that.
- These are only for the book. Do not use them for inventory slots or items in the world.
- `sample_picture.png` was only a placeholder. Stop using it.

## Check before you finish

1. Open every herb and ore page and check that the picture matches the name.
2. Check one entry that is found and one that is not.
3. Run with no errors, then tell me anything you could not match.
