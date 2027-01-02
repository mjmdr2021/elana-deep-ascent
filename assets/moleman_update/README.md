# Moleman: new idle and the choice menu

**Rules for this job**
- Look at the project first: Moleman's scene and script, the white Talk / Trade / Cancel box, the dialogue box and the trade window. Then tell Jeff in a few lines how you will connect it.
- Only change what is written here. What Talk, Trade and Cancel do stays the same.
- If something is different from what this file says, ask before you change it.

## 1. His idle

`moleman_idle_<color>.png`: 240x24, **10 frames of 24x24** in one row, 0.11 s per frame, looped. Filter Nearest.

- Use **blue** for now, it is his color in the game today. `plum`, `grey` and `brown` are the same drawing in other colors. Jeff has not picked one yet, so keep the color in one place where it is easy to change.
- It has the same size and feet position as his old sprite, so his position, scale and collision stay.
- Replace only his standing animation. Keep his other animations, if he has any, and how he turns to Elana.

## 2. The choice menu

`res://assets/ui_windows/choice_menu/choice_menu.tscn` replaces the white Talk / Trade / Cancel box. Do not rebuild or restyle it. `ui_windows/reference/choice_menu.png` shows the look.

Put one in the same CanvasLayer as the dialogue box, above the game.

```gdscript
menu.open("MOLEMAN", [["talk", tr("Talk")], ["trade", tr("Trade")], ["cancel", tr("Cancel")]], "brown")
menu.point_at(moleman_head.get_global_transform_with_canvas().origin)   # about 8 px above his head
menu.chosen.connect(_on_choice)     # connect once. Gives back "talk", "trade" or "cancel"
```

- Call `_on_choice` into the code that runs now for each choice. The menu closes itself.
- Call `point_at` every frame while it is open if he or the camera can move.
- It handles its own input: up and down (also W and S), Enter, the mouse, and Esc for Cancel. Remove the old box's input so nothing chooses twice. If the game has its own actions, set `up_action`, `down_action`, `accept_action` and `cancel_action` on the node. Add the interact key as accept if the old box used it, but the key press that opens the menu must not choose something.
- Elana must stand still while it is open, like now. If the game is paused then, set the menu's process mode to Always.
- If the HUD is hidden, set `bottom_limit` to 1080.
- Pictures have no text in them. The words come from the code, so they can be translated.
- It uses `ui_windows/shared/miner_label.tres`. If the project already has that file, keep yours, it is the same.

## Test

1. Up, down, Enter, mouse and Esc. Each choice does what it did before.
2. Open it, choose Talk, finish talking, open it again.
3. Near the left and right edges of the screen.
4. Moleman stands at the same height as before and does not jump.

Then delete `moleman_update/README.md`, and move his pictures to where his old ones are.
