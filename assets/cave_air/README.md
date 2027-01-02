# Underground air: slow fog and floating dust

1. Put this whole `cave_air` folder in your Godot project at `res://assets/cave_air/`.
2. Tell Claude Code: read the readme in assets/cave_air and do it

To change how it looks, click the `CaveAir` node:

| Setting | What it does |
|---|---|
| `fog` | 1 is normal, 0 is off, 2 is the most |
| `dust` | the same for the specks |
| `room` | the look it starts with |

The color and speed for each kind of room are in the list `LOOK` at the top of `cave_air.gd`.

Everything below is for Claude Code.

---

## Task

Add `cave_air.tscn` to the game **once**. It is finished and tested in Godot 4.3. It is all shader, with no images. It follows the camera by itself and covers the whole map. Do not add one to every room, and do not change the lights, terrain or camera.

**Look at the project first** and tell me in a few lines where you will put it.

## Step 1: add it

- Put it in the game world scene, at the same level as the rooms and Elana. Not as a child of the camera, of Elana or of a CanvasLayer. If rooms are loaded and removed, put it in the part that stays.
- `pixel_size` is the size of one art pixel in the world. It is 1 if the sprites are not scaled and the camera does the zoom. If the sprites and tiles are scaled, for example 3x, set it to 3. The specks must be as big as one pixel of Elana's sprite.
- It works with any camera, zoom and camera shake. It stops when the game is paused, so do not change its process mode.

## Step 2: drawing order

From back to front:

1. Back wall, and decor that is mixed into the back wall (-20 to -18)
2. **Fog** (-17)
3. Terrain, decor, Elana, Glint, monsters, attacks, effects
4. **Dust** (90)
5. UI on its own CanvasLayer

**Look at the z_index of the back wall, the terrain and the effects first**, then change only `Z_FOG` and `Z_DUST` in `cave_air.gd` so that this order is true. The fog must not cover the terrain or any character. If the back wall and the terrain have the same z_index, move the back wall down.

## Step 3: the look of each room

Call `change_to` when Elana enters another kind of room. It fades in 1.5 seconds:

```gdscript
cave_air.change_to(CaveAir.Room.MAGMA)
```

The rooms are `CAVE`, `MINE`, `ANT_NEST`, `ANT_COLONY`, `HOLLOWFANG` and `MAGMA`. Use what the project already has for knowing the room, such as the area name that shows on screen. If a new room loads behind a black screen, use `change_to(room, 0.0)`.

If there is nothing like that in the project yet, leave it on `CAVE` and tell me.

## Step 4: check the dark parts

- The fog gets the same lights as the back wall. Check that the light masks and the z range of the lights include it.
- The dust shows only where the screen is lighter than the solid black rock. If specks show on the black rock, raise `darkest` in the material of `Dust` a little. If there are none in normal rooms, lower it.

## Check before you finish

1. Walk through a big room. The fog and dust stay in the cave when the camera moves. They are not stuck to the screen, and there is no edge or gap.
2. The terrain, Elana and the monsters are not hazy. The UI has no dust on it.
3. The solid black rock has no fog and no dust.
4. Go into another kind of room. The look fades over.
5. Pause the game. The fog and dust stop.
6. Compare the frame rate with it on and off, and tell me both numbers.
