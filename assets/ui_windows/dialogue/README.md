# Dialogue box

1. Put the `ui_windows` folder from this zip over the one in your project, at `res://assets/ui_windows/`. It only adds a `dialogue` folder and one reference picture. Nothing gets replaced.
2. Paste this into Claude Code:

> Read res://assets/ui_windows/dialogue/README.md and use the new dialogue box in my game as it describes.

Everything below is for Claude Code.

---

## Task

`dialogue_box.tscn` is a finished Godot 4 scene. Use it in place of the white dialogue box. Do not rebuild or restyle it.

**Look at the project first.** Keep the existing dialogue logic: the lines, their order, the input that continues, any typing effect, and whatever stops the player while talking. Change only how the box looks. Do not make a second dialogue system.

`res://assets/ui_windows/reference/dialogue_box.png` shows the look. It is only for comparing.

The scene also uses `NotoSans-SemiBold.ttf` and `miner_label.tres` from `res://assets/ui_windows/shared/`. If those were moved, fix the paths in the scene. The script has its folder path in `DIR`.

## How to use it

Put one `dialogue_box.tscn` in a CanvasLayer above the game, so the camera does not move or zoom it. Hide it when nobody is talking.

```gdscript
box.say("ELANA", tr("LINE_KEY"), "blue")
box.point_at(speaker_head.get_global_transform_with_canvas().origin)
```

- `say(speaker, text, tag)` fills the box and sets its size. Long lines wrap at 640 px and the box grows by itself.
- `point_at(screen_position)` puts the tip of the tail there. Use a spot about 8 px above the speaker's head. Call it every frame while the box is open if the speaker or the camera can move. The box stays inside the screen and above the HUD.
- `show_arrow(on)` shows or hides the red arrow. Hide it while the text is still being typed.
- For a typing effect, change `text_label.visible_characters` after `say`. The box already has its full size, so it does not jump.
- An empty speaker name hides the name tag. Use that for narration.
- If the HUD is hidden during dialogue, set `bottom_limit` to 1080.

## Name tag colors

| Speaker | Tag |
|---|---|
| Elana | `blue` |
| Glint | `cyan` |
| Moleman | `brown` |
| Anyone else | `green`, `red`, `violet`, `ochre` or `gray` |

Keep the color of each speaker in one place, for example a dictionary next to the dialogue data. If a speaker has no color yet, use `gray` and tell me the name.

## Images

All are already 4x. Texture filter is Nearest. The scene already has these settings.

| Image | Size | Use |
|---|---|---|
| `box.png` | 352x192 | 9-slice, 32 px margins on all sides, both axes set to Tile |
| `name_*.png` | 136x52 | 9-slice, 20 px left and right, 24 px top and bottom, horizontal set to Tile. Always 52 px tall |
| `tail.png` | 48x36 | Do not stretch |
| `arrow.png` | 28x16 | Do not stretch |

- Keep Tile. Stretch would smear the torn edges.
- Keep every size and position on multiples of 4. The script already does this.

## Text

- Dialogue: `NotoSans-SemiBold.ttf`, size 28, #2e1a0c.
- Name: `miner_label.tres`, size 40, #fff2d2.
- No image contains words, so all text can be translated. For a language these fonts do not cover, such as Japanese or Russian, add a fallback font.
- If the project uses BBCode in dialogue (bold, colors, shaking), tell me before you change `Text` to a RichTextLabel.

## Check before you finish

1. Play a short line, a long line, and one with no speaker.
2. Talk near the left and right edges of the screen, and while the camera moves.
3. Check that every speaker has the right name and color.
4. Run with no errors, then tell me what you could not connect.
