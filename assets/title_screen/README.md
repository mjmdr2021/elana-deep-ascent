# Title screen

1. Put this whole `title_screen` folder in your Godot project at `res://assets/title_screen/`.
2. Paste the prompt below into your AI.

If you put the folder somewhere else, change the path near the top of the prompt.

## Prompt

```
Build my title screen in Godot 4 as a new scene, title_screen.tscn, with a script.

Assets are in res://assets/title_screen/.
My Elana idle sprite (46x27) and Glint sprite (12x12) are already in the project. Find and use those. Don't draw new ones.

GENERAL
- Root: full screen Control, designed for 1920x1080.
- Texture filter: Nearest on everything.
- All images are already 4x, so keep scale at 1. Only Elana and Glint use scale 4.
- All positions below are top-left. Turn off "centered" on any Sprite2D.
- Don't let any decorative image block mouse clicks.

LAYERS, back to front
1. title_background_the_drop.png at (0, 0)
2. logo_gold.png at (592, 52), size 736x252
3. chain_tile.png, two TextureRects set to Tile, each 8x688, at (1488, 0) and (1788, 0)
4. Menu buttons (below)
5. Elana at (696, 508), scale 4, playing her idle animation if she has one
6. A Node2D for Glint holding glint_glow.png at (800, 432), and my Glint sprite on top of it at (816, 448), scale 4

BUTTONS (TextureButton, 384x68 each)
- Continue at (1448, 448): continue_normal / hover / pressed / disabled
- New Game at (1448, 528): new_game_normal / hover / pressed
- Settings at (1448, 608): settings_normal / hover / pressed
- Exit at (1448, 688): exit_normal / hover / pressed
- Use the hover image as the focused look too. TextureButton draws texture_focused on top of the current image, so make sure pressed still shows correctly.

BUTTON TEXT
- The images have no text. Add a Label inside each button.
- Label area: x 68 to 372, full button height, centered both ways.
- Font: cave_pixel.tres, size 40, color #fff0cf, with a dark brown #2b180c shadow 4 px down and 0 px sideways.
- When the button is pressed, move the label down 4 px.
- Use translation keys so I can translate it later: MENU_CONTINUE, MENU_NEW_GAME, MENU_SETTINGS, MENU_EXIT. Add the English text: CONTINUE, NEW GAME, SETTINGS, EXIT.

BEHAVIOR
- Works with mouse, keyboard and gamepad. Up/down moves between buttons and skips disabled ones.
- If there is no save file, disable Continue and start focus on New Game. Otherwise start focus on Continue.
- Use my existing save system, game scene and settings scene if the project has them. If any are missing, leave a clear TODO. Don't invent them.
- Exit quits the game.

ANIMATION
- Glint and his glow float up and down together about 8 px, slow and smooth, looping. The teal light on the rocks is painted into the background, so don't move him away from that spot.

When done, run the scene and check for errors, then tell me what you couldn't connect.
```

To make it the first screen when the game starts, add this line at the end of the prompt:

`Set it as the main scene.`
