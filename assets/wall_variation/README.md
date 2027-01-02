# Ceiling and wall variation

Uneven and broken versions of the straight ceiling and wall tiles, for all 5 rooms. They go with the uneven floors.

1. Do `wall_joins` first.
2. Put this whole `wall_variation` folder in your Godot project at `res://assets/wall_variation/`.
3. Tell Claude Code: read the readme in assets/wall_variation and do it

Everything below is for Claude Code.

---

## Task

Add these tiles to the project's tilesets and make the game **alternate between them and the normal tile**, the same way as the uneven floors. They are finished and tested in Godot 4.3. Do not redraw anything, and do not change the floors, corners, joins or decor.

**This is only the picture. The collision stays flat, exactly like the normal tile.** Jumping against a wall or a ceiling must feel the same as before.

| Image in `tiles/` | For | Normal tile in the 272x112 sheet |
|---|---|---|
| `ceiling_...png` | straight ceiling | tile (13, 5) |
| `left_wall_...png` | wall on the **left side** of a room | tile (15, 5) |
| `right_wall_...png` | wall on the **right side** of a room | tile (9, 5) |

The end of the name is the room: `cave`, `ant_nest`, `ant_colony`, `hollowfang_nest`, `magma`. Tile positions are in a 16 x 16 grid, starting at 0.

- `_ant_colony_filled` and `_filled_2` are for the filled colony tiles, `_magma_hot` is for the hotter magma tiles. Use them only if the project uses those tiles.
- Tiles 0 to 5 in each image are uneven. In the images with 9 tiles, 6 is cracked, 7 is chipped and 8 is crumbled.
- If a room type is not in the project yet, skip it and tell me.

## Step 1: add them to the tilesets

The cells are **16 x 22 for ceilings and 22 x 16 for walls, not 16 x 16**, because the bumps stick out into the room. Do not cut them yourself. `wall_variation.gd` does it:

```gdscript
const WallVariation := preload("res://assets/wall_variation/wall_variation.gd")
var part := WallVariation.Part.CEILING      # or LEFT_WALL, RIGHT_WALL
var new_source := WallVariation.add(tile_set, source_id, WallVariation.TILE[part], image, part)
```

It copies collision, terrain and the other settings from the normal tile, and returns the new source id. Save the TileSet after it. Run it only once for each image.

## Step 2: alternate them

**New rooms.** If the walls use a Godot terrain, this already works after step 1. Each time I paint, Godot picks between the normal tile (1.0), the 6 uneven ones (0.8 each) and the 3 broken ones (0.25 each). If the project picks tiles with its own code, make that code choose the same way. Use the position of the cell for the random number, so a room always looks the same.

**Rooms that are already painted.** `WallVariation.mix(layer, source_id, tile, new_source, part)` swaps the straight tiles of one TileMapLayer:

- It only touches that one tile. Corners, joins and floors stay.
- The same tile never comes twice in a row, and about 1 in 8 is broken.
- Run `WallJoins.fix` on a room before you use `mix` on it.
- If the project uses the old `TileMap` node, change `mix` to work with it.

**Show me the list of rooms and ask which ones before you use `mix`.** Commit or save a copy first.

Texture filter Nearest, no color tint. `preview.png` is a mockup, only for comparing.

## Check before you finish

1. A long wall and a long ceiling show different tiles, not the same one over and over.
2. Elana slides down both walls and jumps against the ceiling. Her position against them is the same as with the normal tile.
3. There is no gap or line between the new tiles and the tiles around them, corners included.
4. Run with no errors, then tell me which room types have the variation.
