# Settings window

1. Put the `ui_windows` folder from this zip over the one in your project, at `res://assets/ui_windows/`. It only adds a `settings` folder and one reference picture. Nothing gets replaced.
2. Paste this into Claude Code:

> Read res://assets/ui_windows/settings/README.md and connect the new settings window to my game as it describes.

Everything below is for Claude Code.

---

## Task

`settings.tscn` is a finished Godot 4 scene in the same stone style as the pause window. Do not rebuild or restyle it. Use it in place of how the current settings screen looks.

**Look at the project first.** Keep the existing settings logic, resolution list, save file and the way settings is opened. Connect them to this scene. Do not make a second settings system. Leave the other windows alone.

`res://assets/ui_windows/reference/settings.png` shows the finished window at 1920x1080. The cave behind it is only there for the picture.

The scene also uses `miner_label.tres` and `close_*.png` from `res://assets/ui_windows/shared/`. If those were moved, fix the paths in the scene. The script has its folder path in `DIR`.

## Rules

- Texture filter is Nearest. The scene root already sets it.
- Every image is already 4x. Keep scale at 1 and do not stretch anything.
- No image contains words. All words are Labels, and the English text also works as the translation key. If the project uses its own keys, put those in.
- If a translated word is too long, use `shared/NotoSans-SemiBold.ttf` at size 20 for that Label.

## Script

`settings_view.gd` is already on the scene. It only handles the look, focus and the resolution list.

| Function | What it does |
|---|---|
| `set_fullscreen(on)` | Puts the yellow edge on WINDOWED or FULLSCREEN |
| `set_resolutions(names, picked)` | Fills the list, for example `["1280×720", "1920×1080"]` |
| `set_resolution_enabled(on)` | Turns the resolution row gray |
| `set_volumes(master, sfx)` | 0.0 to 1.0 |
| `set_change_keys_enabled(on)` | Turns CHANGE KEYS gray |
| `focus_first()` | Call it each time the window opens |
| `is_list_open()`, `close_list()` | For the resolution list |

| Signal | When |
|---|---|
| `window_mode_picked(fullscreen)` | Apply it, then call `set_fullscreen` |
| `resolution_picked(index)` | The text is already updated. Apply the resolution |
| `master_volume_changed(value)`, `sfx_volume_changed(value)` | While a slider moves |
| `change_keys_pressed` | CHANGE KEYS |
| `back_pressed` | BACK and the X |

The `set_` functions do not send signals, so it is safe to call them with the saved values when the window opens.

## Connect each row

- **Window mode and resolution:** use the logic the game already has. If it ignores the resolution in fullscreen, turn that row gray there with `set_resolution_enabled(false)`.
- **Volume:** these said "coming soon". Make them work with the audio buses. Master is the `Master` bus. SFX is the project's sound effects bus. If there is none, add an `SFX` bus and move the sound effect players to it, but not music. Use `linear_to_db`, and mute the bus at 0. Save both with the other settings and load them when the game starts.
- **Controls:** if the project has a screen for changing keys, open it. If not, call `set_change_keys_enabled(false)` and tell me. Do not invent one.

## Opening and closing

- It opens from the title screen and from the pause window. Going back returns to whichever one opened it.
- Hide the pause window while settings is open, then show it again and put focus back on its Settings button.
- `ui_cancel` goes back too. When the resolution list is open, the script uses that press to close only the list.
- It must work while the game is paused, so set `process_mode` to When Paused or Always.
- Remove the old "coming soon" texts.

## Resolution

The window is made for a 1920x1080 base size. Check that Project Settings > Display > Window has viewport size 1920x1080, stretch mode `canvas_items` and stretch aspect `keep`. If changing this would affect other parts of the game, tell me before you change it.

## Check before you finish

1. Open settings from the title screen and from pause, and go back from both.
2. Try every resolution in windowed mode, and fullscreen. The whole window must stay visible.
3. Restart the game and check that all settings were saved.
4. Test mouse, keyboard and gamepad, including the list and the sliders.
5. Run with no errors, then tell me what you could not connect.
