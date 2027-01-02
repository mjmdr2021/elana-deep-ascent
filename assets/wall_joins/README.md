# Wall joins

The missing tiles for places where a thin wall meets a ceiling, a floor or another wall, for all 5 rooms.

1. Put this whole `wall_joins` folder in your Godot project at `res://assets/wall_joins/`.
2. Tell Claude Code: read the readme in assets/wall_joins and do it

Everything below is for Claude Code.

---

## The problem

The tile sheets have 22 shapes, but a full set needs 47. Where a wall that is 1 tile wide meets the ceiling, there was no right tile, so the game used the plain wall tile and its top is cut off flat. This folder has the 25 missing shapes for each room. They are finished and tested in Godot 4.3. Do not redraw anything, and do not change the old tiles or their settings.

| Image in `tiles/` | Goes with |
|---|---|
| `joins_cave.png` | the cave sheet, `cave_tiles_272x112.png` |
| `joins_ant_nest.png` | `ant_tiles.png` |
| `joins_ant_colony.png` | `colony_tiles.png` |
| `joins_hollowfang_nest.png` | `hollowfang_tiles_272x112.png` |
| `joins_magma.png` | `magma_tiles_272x112.png` |

The sheets may have other names in the project. If a room type is not in the project yet, skip it and tell me.

## Step 1: add them to the tilesets

Look at how the project picks its wall tiles first, then tell me in a few lines what you will do.

**With Godot terrains.** `wall_joins.gd` does everything:

```gdscript
const WallJoins := preload("res://assets/wall_joins/wall_joins.gd")
var joins := WallJoins.add(tile_set, source_id, image)
```

- `source_id` is the normal sheet of that room. It copies collision and the other settings from the normal tiles, sets the terrain, and returns the new source id. Save the TileSet after it.
- The terrain set must be **Match Corners and Sides**. In another mode Godot cannot tell these shapes apart, and the terrain is left empty. If it is another mode, stop and tell me.
- The sheets must have the 272x112 layout. If not, change the positions in `SHAPES`, `NORMAL` and `CORNER_TILE` to the same tiles in the project.
- All 25 tiles are solid. The ones with every side closed copy their collision from the normal corner tile `CORNER_TILE`. If that one is not a full square in the project, give them a full square.

**With the project's own code.** Use the list `SHAPES` in `wall_joins.gd`. It says for each tile which sides and which corners are open. Add the 25 shapes to the code that picks the tile.

Run this only once for each room type. If the source is already there, do not add it again.

## Step 2: rooms that are already painted

`WallJoins.fix(layer, from_sources, joins)` replaces the joins that are wrong. It also corrects a normal tile right next to one if Godot picked a wrong tile there too. Nothing else changes.

- `from_sources` are the sources of that room: the normal sheet **first**, then the uneven floors if they are used.
- With `true` as the fourth argument it only counts and changes nothing.
- Every painted cell of the layer counts as wall. If decor, ladders or platforms are on the same layer, leave them out in `_closed`.
- If the project uses the old `TileMap` node, change `fix`, `shape_at` and `_closed` to work with it.

**Count first, show me the list of rooms with the number of wrong joins, and ask before you change them.** Commit or save a copy first.

Texture filter Nearest, no color tint. `preview.png` is a mockup, only for comparing.

## Check before you finish

1. In a test room, paint a thin wall from the ceiling, from the floor and from both side walls, and a cross. No wall is cut off flat.
2. Elana cannot walk or jump through any join, and does not get stuck on one.
3. Rooms without thin walls look the same as before.
4. Run with no errors, then tell me which room types have the joins.
