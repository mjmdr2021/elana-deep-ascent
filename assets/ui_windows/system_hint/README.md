# System tips

1. Put the `ui_windows` folder from this zip over the one in your project, at `res://assets/ui_windows/`. It only adds a `system_hint` folder and one reference picture. Nothing gets replaced.
2. Paste this into Claude Code:

> Read res://assets/ui_windows/system_hint/README.md and use the new stone sign for my system tips as it describes.

Everything below is for Claude Code.

---

## Task

`system_hint.tscn` is a finished Godot 4 scene: a stone sign for tips such as "Press SHIFT while in air to air dash". Use it in place of the white box with the red border. Do not rebuild or restyle it.

**Look at the project first.** Keep what already decides which tip shows, when it starts and when it ends. Change only how it looks. Do not make a second tip system. This is only for system tips. Characters talking use `dialogue/dialogue_box.tscn`.

`res://assets/ui_windows/reference/system_hint.png` shows the look. It is only for comparing.

The scene also uses `NotoSans-SemiBold.ttf` and `miner_label.tres` from `res://assets/ui_windows/shared/`. If files were moved, fix the paths in the scene, and the path of `KEY_IMAGE` in the script.

## How to use it

Put one `system_hint.tscn` in a CanvasLayer above the game and hide it at the start.

```gdscript
hint.show_hint(tr("HINT_AIR_DASH"))   # "Press {air_dash} while in air to air dash"
hint.hide_hint()
```

- Write the key inside { }. Use the project's real input action name, so the sign shows the key the player has set. `{air_dash}` above is an example. Find the real name.
- If the word in { } is not an input action, it is shown as it is, for example `{SHIFT}`.
- A tip can have more than one key, or none.
- The sign is at the top center of the screen. It grows with the text, and wraps after 900 px. `top_margin` changes how far down it is. Move it if it covers something there, like a boss HP bar.
- Call `refresh()` if the player changes a key while a tip is open.
- It shows keyboard and mouse only. If the game has gamepad support, tell me before you add button pictures.

## Change the existing tips

Find every system tip in the project. Replace key names typed in the text with { } and the action name. Keep the rest of the words as they are.

The { } part stays the same in every translation. Translators can move it to where it fits in their language.

## Images

All are already 4x. Texture filter is Nearest. The scene and script already have these settings.

| Image | Size | Use |
|---|---|---|
| `stone.png` | 320x152 | 9-slice, 28 px margins on all sides, both axes set to Tile |
| `eye.png` | 28x24 | One on each end. Do not stretch |
| `key.png` | 48x56 | 9-slice, 16 px left and right, 24 px top and bottom. Always 56 px tall |

## Text

- Tip: `NotoSans-SemiBold.ttf`, size 24, #fff6e4, shadow #141110 3 px down.
- Key: `miner_label.tres`, size 40, #2e1a0c.
- No image contains words. For a language these fonts do not cover, such as Japanese or Russian, add a fallback font.

## Check before you finish

1. Show every tip in the game and check that each key is the right one.
2. Test a long tip, a tip with two keys and a tip with none.
3. Run with no errors, then tell me what you could not connect.
