# Items & Monsters book

1. Put this whole `codex_book` folder in your Godot project at `res://assets/codex_book/`.
2. Paste this into Claude Code:

> Read res://assets/codex_book/README.md and build the book screen it describes.

Everything below is for Claude Code.

---

## Task

Build the Items & Monsters book as a Godot 4 UI scene, `codex_book.tscn`, with a script. It is a full rebuild of the look of the current Items & Monsters window.

**Look at the project first.** If there is already an Items & Monsters window with entry data, discovery tracking, tabs or an input action, keep that logic and data and connect it to this new look. Do not make a second system next to it.

The look is an old, worn book. `reference/found.png`, `reference/not_found.png` and `reference/lore_note.png` show the finished screen at 1920x1080. Open all three before you start and match them. They are only for looking at, so do not use them in the game. The entry text in them is sample text.

## Rules

- Texture filter: Nearest on every image.
- Every image is already 4x. Keep scale at 1 and do not stretch anything. Nothing here is a 9-slice.
- No image contains words. All words are Labels that use translation keys.
- Decorative images must not block mouse clicks.

## Window

- The window is 1120x776. On a 1920x1080 screen its top-left corner is at (400, 68).
- All positions below are measured from the window's top-left corner.
- Behind the window, put a full screen black ColorRect at about 60% opacity that blocks clicks to the game.

## Images, in drawing order (back to front)

| Order | Image | Position | Size |
|---|---|---|---|
| 1 | The 4 closed tabs | see Tabs | |
| 2 | `book_open_blank.png` | 0, 120 | 1120x640 |
| 3 | The open tab | see Tabs | |
| 4 | `title_sign.png` | 388, 0 | 344x56 |
| 4 | `close_*.png` button | 1064, 104 | 44x44 |
| 4 | `picture_frame.png` or `picture_frame_unknown.png` | 196, 256 | 200x200 |
| 4 | `divider.png` | 596, 236 | 472x12 |
| 4 | `note_box.png` | 596, 432 | 472x160 |
| 4 | `prev_*.png` button | 64, 648 | 144x52 |
| 4 | `next_*.png` button | 912, 648 | 144x52 |
| 4 | `page_counter.png` | 492, 732 | 136x44 |

## Tabs

Files are `tab_<name>_normal.png`, `tab_<name>_hover.png` and `tab_<name>_active.png`.

| Tab | x | Width | Text shadow color |
|---|---|---|---|
| items | 96 | 156 | #2a1d0c |
| monsters | 264 | 204 | #161c10 |
| bosses | 480 | 172 | #230f0d |
| others | 664 | 172 | #101c24 |
| humans | 848 | 172 | #1c1524 |

| State | y | Height | Draw order | Label position inside the tab |
|---|---|---|---|---|
| normal | 68 | 64 | behind the book | 56, 8 |
| hover | 60 | 72 | behind the book | 56, 12 |
| active | 60 | 120 | in front of the book | 56, 8 |

- The book covers the bottom of closed tabs. That is on purpose.
- The open tab hangs over the page, so it must be drawn in front of the book.
- Keep the clickable area of a tab the same in normal and hover, so it does not flicker when the mouse is on its edge.

## Fonts

- **`miner_label.tres`, size 40:** titles, tabs, buttons, numbers and the note box. Only use sizes 10, 20, 30 or 40.
- **`NotoSans-SemiBold.ttf`, size 20:** the entry description. Leave its import settings on default (antialiasing on).

## Text

Positions are the top-left corner of the Label. Miner Label Labels are 40 px tall.

| Text | Position | Width | Align | Color |
|---|---|---|---|---|
| Window title | 460, 8 | 264 | left | #ecd9ae, shadow #120d08 |
| Closed tab name | see Tabs | | left | #cdb98c, shadow from table |
| Hover or open tab name | see Tabs | | left | #ecd9ae, shadow from table |
| Category name, left page | 64, 196 | 464 | center | #5c1c16 |
| Entry number, left page | 64, 468 | 464 | center | #6b4a28 |
| Entry name, right page | 600, 196 | 464 | left | #5c1c16 |
| Description, Noto Sans 20 | 600, 264 | 452, height 156, word wrap | left | #2e1a0c |
| Note rows, left side | 616, 444 / 488 / 532 | 428 | left | #6b4a28 |
| Note rows, right side | 616, 444 / 488 / 532 | 428 | right | #2e1a0c |
| Prev button text, inside the button | 52, 4 | 84 | left | #ecd9ae, disabled #80786a |
| Next button text, inside the button | 32, 4 | 76 | left | #ecd9ae, disabled #80786a |
| Page counter | 492, 732 | 136 | center | #ecd9ae |

- Where a shadow is listed, it is 4 px down and 0 px sideways.
- When Prev or Next is pressed, move its text down 4 px.
- If a translated word is too long for its space, use Noto Sans SemiBold at 20 for that Label. Do not squash the pixel font.

## Pictures

- The space for a picture inside the frame is 168x168, at (212, 272) in the window.
- Ignore the empty space around a sprite when you size and center it. Elana's sprite is 46x27, but she only fills a small part of it.
- Center the picture sideways and rest its bottom at about y = 416, on the drawn floor line. If it is taller than 136 px, center it in the space instead.
- Show sprites at whole number scales only (4x if it fits, then 3x, 2x, 1x), with Nearest filter.
- Use the sprites already in the project. If an entry has no sprite, leave the frame empty and list it at the end. Do not draw new ones.

## What goes in each tab

| Tab | Entries | Note rows |
|---|---|---|
| items | Lore notes, and items dropped by bosses that give a buff | Lore notes: none. Boss items: Buff, Dropped by |
| monsters | Regular enemies | Found in, Drops, Defeated |
| bosses | Bosses | Found in, Drops, Defeated |
| others | The Moleman and other NPCs that are not human | Found in |
| humans | Elana and her relatives | Whatever the project has for them |

- Leave a row out if the project has no info for it. If no rows are left, hide the note box.
- Herbs and ores do not go in this book. They have their own notebook.
- Put Elana first in humans. She is the player, so she is always discovered.
- **Lore notes:** use `picture_lore_note.png` (104x120) at (244, 296) when the note has no picture of its own. Hide the note box, and let the description use the whole page, down to y = 636. If the text is still too long, make it scroll. See `reference/lore_note.png`.
- Do not make up lore, relatives, NPCs or buffs. Use what is in the project and list what is missing.

## Entries

Each entry needs:
- category: items, monsters, bosses, others or humans
- name and description (translation keys)
- picture
- up to 3 note rows, each with a label and a value (for example Found in, Drops, Defeated)
- whether the player has discovered it

**Discovered:** show everything, with `picture_frame.png`.

**Not discovered** (see `reference/not_found.png`):
- use `picture_frame_unknown.png`, with no picture
- show `???` in #6b4a28 as the name
- show "Not yet discovered." as the description
- hide the note box and its rows

If the project has no entry data yet, make a small custom Resource for it with one sample entry per tab, and mark them clearly as samples.

## Behavior

- Open and close with the project's existing input action for this window (the V key). Also close with the X button and `ui_cancel`.
- Clicking a tab opens that category. Remember the last page of each tab while the game is running.
- Prev and Next move one entry at a time. Prev is disabled on the first entry and Next on the last.
- The counter shows `current / total` for the open tab.
- If a category is empty, show no picture, name or notes, disable both buttons, and show `0 / 0`.
- Works with mouse, keyboard and gamepad: left and right change the page, and the shoulder buttons change the tab. Check for conflicts with existing input actions first.
- If the project already pauses the game for other windows, do the same here.

## Translation keys

Use the project's existing translation setup if there is one.

| Key | English |
|---|---|
| CODEX_TITLE | ITEMS & MONSTERS |
| CODEX_TAB_ITEMS | ITEMS |
| CODEX_TAB_MONSTERS | MONSTERS |
| CODEX_TAB_BOSSES | BOSSES |
| CODEX_TAB_OTHERS | OTHERS |
| CODEX_TAB_HUMANS | HUMANS |
| CODEX_ENTRY | ENTRY {n} |
| CODEX_PREV | PREV |
| CODEX_NEXT | NEXT |
| CODEX_UNKNOWN_DESC | Not yet discovered. |

## Check before you finish

1. Run the scene with no errors.
2. Compare it with the 3 reference images at 1920x1080.
3. Click through all 5 tabs, and try the first and last page of each.
4. Tell me what is missing: sprites, entry data, or anything you could not connect.
