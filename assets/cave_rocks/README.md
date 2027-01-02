# Cave rocks, stalactites and stalagmites

1. Put this whole `cave_rocks` folder in your Godot project at `res://assets/cave_rocks/`.
2. Paste this into Claude Code:

> Read res://assets/cave_rocks/README.md and add the cave rocks as it describes.

## How to use them

Drag `cave_rock.tscn` into a room and pick these in the inspector:

| Setting | What to pick |
|---|---|
| `room` | Cave, Mining Area, Ant Infested Area or Ant Colony |
| `shape` | 5 rocks, 3 stalagmites, 3 stalactites |
| `depth` | **Far:** dark, far behind. **Near:** behind Elana. **Front:** covers Elana and the monsters |
| `flip` | Mirrors it, so that two of the same do not look copied |
| `see_through` | Off. If on, a Front rock fades while Elana is behind it |

Rocks and stalagmites go on the floor line, stalactites on the ceiling line. Put big ones in Far, and a few smaller ones in Near that overlap them.

Everything below is for Claude Code.

---

## Task

These are **all only decor: no collision, no damage, nothing to hit or pick up.** The scene is finished and tested in Godot 4.3. Make sure the drawing order is right in this project. Do not redraw anything, do not change the tiles, and do not place rocks in my rooms. I will place them myself.

## Drawing order, the most important part

From back to front:

1. Back wall
2. `FAR` rocks
3. `NEAR` rocks
4. Terrain, other decor, items, monsters, Elana, weapons, effects
5. `FRONT` rocks. **They must cover Elana, every monster, items, attacks and effects**, so that anyone who walks behind them is hidden
6. UI

The order is set in `Z` at the top of `cave_rock.gd`: -20, -19 and 100. The rocks ignore the z_index of their parent.

**Look at the project first.** Find the z_index of the back walls, terrain, Elana, monsters, weapons and effects, then:

- Change the three numbers in `Z` so that the order above is true in every room. Do not change the z_index of anything else.
- If the back wall is in a CanvasLayer or a parallax layer, tell me how you will keep the order.
- The UI must be in its own CanvasLayer above the game. If it is not, tell me before you change it.

## Colors

- `FAR` and `NEAR` use `background_rock.gdshader`. It mixes the rock with the color of the wall behind it. The wall colors are in `WALLS`, one for each room. If a room's back wall has another color in the game, take that color from its image without lights, and change it there.
- `FRONT` uses no shader. It already has the same colors as the tiles. It must get the same lights as the terrain, so check the light mask.
- Texture filter is Nearest, no color tint. Use the same scale as Elana's sprite. 1 tile = 16 pixels.
- Do not make the herb light or any other light look different.

`see_through` finds Elana by the group in `player_group`, which is `player`. Change it to what the project uses.

`preview.gif` is a mockup of how it should look. It is only for comparing.

## Check before you finish

Make a test room, not one of mine, with a Far, a Near and a Front rock and a Front stalactite.

1. Elana and a monster walk in front of Far and Near, and are hidden behind Front.
2. Weapons, fireballs, herb auras and the Hollowscale line are also hidden behind Front.
3. The UI is never covered.
4. Nothing stops her, hurts her or blocks attacks.
5. Front rocks sit in the floor and stalactites in the ceiling with no gap.
6. Turn on `see_through` for one Front rock: it fades when she is behind it, and only that one.
7. Run with no errors, then tell me the final order numbers and what you could not connect.
