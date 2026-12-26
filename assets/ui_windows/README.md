# Game windows

1. Put this whole `ui_windows` folder in your Godot project at `res://assets/ui_windows/`. The path matters, because the scenes point to it.
2. Paste this into Claude Code:

> Read res://assets/ui_windows/README.md and connect these windows to my game as it describes.

Everything below is for Claude Code.

---

## Task

The 7 windows are already built as Godot 4 scenes. Do not rebuild or restyle them. Connect them to the game's existing data and input.

**Look at the project first.** Keep the existing logic for skills, stats, buffs, inventory, codex, herbs, pause and input. Replace only how the old windows look. Do not make a second system next to it.

| Window | Scene | Script on it |
|---|---|---|
| Items & Monsters | `items_and_monsters/items_and_monsters.tscn` | `shared/book_view.gd` |
| Herbs & Ores | `herbs_and_ores/herbs_and_ores.tscn` | `shared/book_view.gd` |
| Character | `character/character.tscn` | `shared/character_view.gd` |
| Inventory | `inventory/inventory.tscn` | none |
| Pause | `pause/pause.tscn` | `shared/pause_view.gd` |
| Elana skill tree | `elana_skill_tree/elana_skill_tree.tscn` | `shared/skill_tree_view.gd` |
| Glint skill tree | `glint_skill_tree/glint_skill_tree.tscn` | `shared/skill_tree_view.gd` |

`reference/` has a picture of each finished window at 1920x1080. Use them only for comparing. The bar at the bottom of each picture is the game's current HUD and is not part of this task.

## Rules

- Texture filter is Nearest. The scene roots already set it.
- Every image is already 4x. Keep scale at 1. Nothing here is a 9-slice, so do not stretch anything.
- Keep positions on multiples of 4.
- No image contains words. All words are Labels.
- Each scene is a full screen Control for 1920x1080. Put it in a CanvasLayer. Its `Dim` node darkens the game and blocks clicks. If the HUD should stay bright, put the HUD on a higher CanvasLayer.
- Text and numbers in the scenes are samples. Replace all of them with real data. Do not make up lore, effects or descriptions. List what is missing.

## Opening and closing

- Use the project's existing input actions. The keys are V for Items & Monsters, H for Herbs & Ores, C for Character, G for Glint, K for the Elana skill tree and I for Inventory.
- Close with the X button and `ui_cancel` too. Scripts emit `close_pressed`. In the inventory, connect `CloseButton.pressed`.
- If the project already pauses the game for windows, do the same. A window that is open while the tree is paused needs `process_mode` set to When Paused or Always.

## The two books

Functions: `open_tab(id)`, `set_page(page, count)`. Signals: `tab_pressed(id)`, `prev_pressed`, `next_pressed`, `close_pressed`.

- Items & Monsters tabs: `items`, `monsters`, `bosses`, `others`, `humans`.
  - items: lore notes, and items dropped by bosses that give buffs
  - others: Moleman and other NPCs that are not human
  - humans: Elana's relatives and Elana herself
- Herbs & Ores tabs: `herbs`, `ores`.
- Fill these Labels: `SectionName`, `EntryNumber`, `EntryName`, `EntryText`, `Row1Name`, `Row1Value`, and so on. Three rows fit in the box. Hide rows that are not used.
- `Picture` holds a sample. Show pixel art at scale 4, centered in the frame, whose center is at x 688, y 428 (scene position). About 160x160 fits.
- An entry the player has not found shows `???` and a dark silhouette.

## Character

Functions: `set_stat(stat, value)`, `set_xp(xp, needed)`, `set_buff(row, id, title, effect, found)`.

- Also fill `PlayerName`, `Level` and `BuffCount`.
- Buff ids: `elemander_pads`, `golden_cloak`, `hollowscale`, `ant_queen`, `danger_sense`, `voltangler`, `cobblecroak`. Show found buffs first.
- `Portrait` is one still frame of Elana. If the project has her idle animation, use that at scale 4 in the same spot.
- An effect must fit on one line, about 330 px wide. If it is longer, cut it with "..." and show the full text in a tooltip.

## Inventory

- `Slots` is a 5 by 5 grid. Each of its 25 children is 56x56. Put the item icon and count inside.
- `slot_hover.png` and `slot_selected.png` are 56x56 borders to draw on top of a slot.
- `ItemNotes` is the text on the linen patch, for the item under the mouse or the selected item.

## Pause

- Connect `pressed` on `ResumeButton`, `SettingsButton`, `ExitToTitleButton` and `ExitToDesktopButton`. The X does the same as Resume.
- The script already lights up the chosen button and moves the arrows. Call `$ResumeButton.grab_focus()` each time the window opens.

## Skill trees

Functions: `set_skill(id, state, rank, max_rank)`, `select(id)`. State is `LOCKED`, `CAN_LEARN` or `LEARNED`. Signals: `skill_pressed(id)`, `invest_pressed`, `close_pressed`.

- `set_skill` changes the frame, icon, rank number and the lines. Call it for every skill when the window opens and after each point spent.
- `select` moves the corner marks and changes the big icon. After it, fill `SkillName`, `SkillRank`, `SkillText`, `SkillNext`, `SkillNeeds` and `SkillPoints`.
- Skill ids are the node names under `Skills`, listed below. Match them to the ids the project already uses. If a skill, line or position is different in the project, the project is right: move the node, and change `LINKS` in that folder's `skill_links.gd`.
- Skills with `ability` metadata have the bigger frame.
- Do not add skill names under the nodes and do not add a legend.
- When there are no points or the skill cannot be learned, disable `InvestButton`.

**Elana:** `quick_digestion`, `herb_mastery`, `air_dash`, `elemental_potency`, `vitality`, `iron_body`, `herb_heal_plus`, `overheal_shield`, `last_stand`, `fortitude`, `elem_resist`, `bulwark`, `life_barrier`, `agility`, `wall_jump`, `agility_herb_plus`, `attack_speed`, `flash_stun`, `phantom_blur`, `luminosity_plus`, `scouting_distance`, `dodge_roll`, `double_jump`, `casting_speed`, `ice_potency`, `fire_potency`, `lightning_potency`, `double_cast`, `freeze`, `burn`, `chain_lightning`, `shield_wall`, `fire_blast`, `storm`, `power_potency`, `anger_strikes`, `shockwave`, `penetration`, `berserker`, `executioner`, `bloodlust`, `blood_fury`

**Glint:** `quick_feed`, `ore_mastery`, `weapon_damage`, `crit_chance`, `weapon_mastery`, `lethal_striker`, `overcharge`, `crit_damage`, `combo_strike`, `prime_form`, `executioner`, `herb_integration`, `elemental`, `toxic`, `lifesteal`, `phantom`, `slow`, `burn`, `chain`

## Fonts

- **Titles:** `title_font.fnt` in each folder, only at size 68. The color is part of the font, so keep the Label's font color white. It has A to Z, numbers, common punctuation and accented Latin letters. Small letters show as capitals.
- **Names, numbers, buttons:** `shared/miner_label.tres`, size 40. Only use sizes 10, 20, 30 or 40.
- **Descriptions:** `shared/NotoSans-SemiBold.ttf`, size 18 or 20.

The title and its two side pictures are in one HBoxContainer, so the sides move by themselves when the title gets longer.

## Translation

- Label text is the English word, so it also works as the translation key. If the project uses its own keys, put those in instead.
- If a translated word is too long, use Noto Sans SemiBold at 20 for that Label. Do not squash the pixel font.
- For a language these fonts do not cover, such as Japanese or Russian, add a fallback font for it.

## Check before you finish

1. Open all 7 windows with no errors and compare them with `reference/`.
2. Test mouse, keyboard and gamepad.
3. Test empty and full: no buffs and all buffs, no XP and full XP, an empty inventory, and a skill tree with nothing learned and with everything learned.
4. Tell me what is missing or what you could not connect.
