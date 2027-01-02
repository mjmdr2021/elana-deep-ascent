# Hollowfang's nest

1. Put this whole `hollowfang_nest` folder in your Godot project at `res://assets/hollowfang_nest/`.
2. Paste this into Claude Code:

> Read res://assets/hollowfang_nest/README.md and add the nest pieces as it describes.

## How to use them

Drag a scene into the room and pick the settings in the inspector.

**`nest_decor.tscn`**: skulls, shells, fangs, scales, rocks, stalactites and stalagmites. Only decor.

| Setting | What to pick |
|---|---|
| `piece` | Which one. The names starting with `BACK_ROCK` go on the back wall |
| `depth` | **Normal:** full color. **Near** and **Far:** mixed into the back wall, good for rocks and stalagmites |
| `flip` | Mirrors it, so that two of the same do not look copied |

Put everything on the floor line, stalactites on the ceiling line, and `BACK_ROCK` pieces anywhere on the back wall.

**`wall_rock.tscn`**: rocks that stick out of a side wall. Elana can stand on them.

| Setting | What to pick |
|---|---|
| `shape` | 5 plain rocks, 3 with snake skin, 4 with scales |
| `look` | **Nest**, or **Cave** for your normal cave. Cave only changes the 5 plain ones |
| `side` | Which wall it is on |
| `can_stand` | On. Turn it off to make it only decor. `SHARP` and `SKIN_B` are always only decor |

Put it on the edge of the wall, at the height where she stands.

**`ribcage.tscn`**: Elana walks through it. Half is behind her, half is in front of her.

Everything below is for Claude Code.

---

## Task

These pieces are **finished and tested in Godot 4.3**. Connect them to this project. Do not redraw anything, do not write new movement code, do not change finished rooms, and do not place pieces in my rooms. I will place them myself.

## Standing on the wall rocks

- They work **the same as the top of `support_beams` from `mine_decor` and the ledges from `ant_ledges`**: she jumps up through them and lands on top.
- Put `wall_rock.tscn` on the same collision layer as those. If they are not in the project, use the layer of the ground.
- If the game lets her drop down through those, it must work here the same way.
- `nest_decor.tscn` and `ribcage.tscn` have no collision. They must not stop her, hurt her or block attacks.

## Drawing order

From back to front:

1. Back wall
2. `FAR` (-20), `NEAR` (-19), `BACK_ROCK` pieces (-18)
3. Terrain
4. `NORMAL` decor, wall rocks and the back half of the ribcage (1)
5. Items, monsters, Elana, attacks, effects
6. The front half of the ribcage (50)
7. UI

Wall rocks and the fangs in the ground must be **in front of the terrain**, because a small part of them sits on top of the tiles. **Look at the z_index of the terrain, Elana and the monsters first**, then change only the numbers in `nest_decor.gd`, `wall_rock.gd` and `ribcage.tscn` so that this order is true. These pieces ignore the z_index of their parent. If `cave_rocks` is in the project, use the same numbers for `FAR` and `NEAR` as there.

## Colors

- Texture filter Nearest, no color tint, same scale as Elana's sprite. 1 tile = 16 pixels.
- They must get the same lights as the terrain, so check the light mask.
- `WALL` in `nest_decor.gd` is the color that `FAR` and `NEAR` mix with. Take the real color from the image of this room's back wall, without lights, and change it there.

## Tiles, optional

`tiles/hollowfang_tiles_272x112.png` is the normal cave tile sheet in a dusty brown for this room. Every tile is in the same place as in the normal cave sheet, so it can use the same terrain setup. **Add it as a new source or a new TileSet. Do not replace the normal cave tiles**, and do not repaint a room with it unless I ask.

`preview.png` is a mockup of how the room can look. It is only for comparing.

## Check before you finish

Make a test room, not one of mine.

1. She jumps up through a `MEDIUM`, `LONG` and `DOUBLE` rock on both walls, lands on top and walks off.
2. With `can_stand` off she falls through.
3. She walks past the skull piles, shells and fangs without getting stuck.
4. She walks through the ribcage, and the front half covers her.
5. Support beams and ledges work the same as before.
6. Run with no errors, then tell me the final order numbers and what you could not connect.
