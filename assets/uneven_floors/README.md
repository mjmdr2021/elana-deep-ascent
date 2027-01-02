# Uneven and broken floors

For the cave, ant infested area, ant colony and Hollowfang's nest. The magma floor is in the `magma_room` folder.

1. Put this whole `uneven_floors` folder in your Godot project at `res://assets/uneven_floors/`.
2. Tell Claude Code: read the readme in assets/uneven_floors and do it

Everything below is for Claude Code.

---

## Task

Add these floor tiles to the project's tilesets. They are finished and tested in Godot 4.3. Do not redraw anything, and do not change the walls, ceilings, corners or decor.

**This is only the picture. The collision stays flat, exactly like the normal floor tile.** Elana must walk over it in a straight line.

**First check if these floors were already added from `res://assets/magma_room/floors/`.** That folder has the same images. If a room type already has them, skip it. Never add the same floor twice.

| Image in `floors/` | For the floor tile of |
|---|---|
| `floor_cave.png` | cave |
| `floor_ant_nest.png` | ant infested area |
| `floor_ant_colony.png` | ant colony |
| `floor_ant_colony_filled.png`, `floor_ant_colony_filled_2.png` | the filled floor tiles of the ant colony, only if the project uses them |
| `floor_hollowfang_nest.png` | Hollowfang's nest |

Tiles 0 to 5 in each image are uneven. In the images that have 9 tiles, 6 is cracked, 7 is chipped and 8 is crumbled.

## Step 1: add them to the tilesets

The cells are **16 x 22, not 16 x 16**, because the bumps stick out above the tile. Do not cut them yourself. `floor_tiles.gd` does it:

```gdscript
const FloorTiles := preload("res://assets/uneven_floors/floor_tiles.gd")
var new_source := FloorTiles.add(tile_set, source_id, floor_tile, image)
```

- It copies collision, terrain and the other settings from the normal floor tile, and returns the new source id. Save the TileSet after it.
- `source_id` and `floor_tile` are the normal flat floor tile that is open only on top. In the 272x112 sheets it is at pixel (176, 80), which is tile (11, 5) in a 16 x 16 grid.
- If that tile uses a terrain, new floors that I paint get the uneven ones by themselves.
- If a room type is not in the project yet, skip it and tell me.

## Step 2: rooms that are already painted

`FloorTiles.mix(layer, source_id, floor_tile, new_source)` swaps the flat floor tiles of one TileMapLayer. It only touches that one tile and keeps everything else.

**Show me the list of rooms and ask which ones before you use it.** Commit or save a copy first. If the project uses the old `TileMap` node, change `mix` to work with it.

Texture filter Nearest, no color tint. `preview.png` is a mockup, only for comparing.

## Check before you finish

1. Elana walks over uneven, cracked, chipped and crumbled floor. Her height never changes.
2. Monsters walk over it the same as before.
3. There is no gap or line between the new floor and the tiles around it.
4. Run with no errors, then tell me which room types have the new floors.
