# Ant infested area to Hollowfang's nest

1. Put this whole `ant_to_hollowfang` folder in your Godot project at `res://assets/ant_to_hollowfang/`.
2. Tell Claude Code: read the readme in assets/ant_to_hollowfang and do it

Everything below is for Claude Code.

---

## Task

Add `ant_to_hollowfang_transition.png` as a new atlas source in the TileSet that has the ant tiles and the Hollowfang tiles. It is finished. Do not redraw it, and do not change the old tiles or any room. I will place these tiles by hand.

- It goes with the dusty brown sheet `hollowfang_tiles_272x112.png` from `res://assets/hollowfang_nest/tiles/`. If that sheet is not in the project yet, add it first, the way the readme in `hollowfang_nest` says. If Hollowfang's nest uses the normal cave tiles, stop and tell me. Then this transition is not needed.
- The image is 4 x 4 tiles of 16 x 16, with the same layout as `ant_to_magma_transition.png`. Each change is 2 tiles long.
- Give every tile the same collision and other settings as the normal floor, ceiling or wall tile it replaces. No terrain, so automatic painting never picks them.
- Texture filter Nearest, no color tint.

Column and row start at 0:

| Where | Ant to Hollowfang | Hollowfang to ant |
|---|---|---|
| Floor, left to right | (0,0) (1,0) | (2,0) (3,0) |
| Ceiling, left to right | (0,1) (1,1) | (2,1) (3,1) |
| Wall on the right side of a room, top to bottom | (0,2) (0,3) | (1,2) (1,3) |
| Wall on the left side of a room, top to bottom | (2,2) (2,3) | (3,2) (3,3) |

`preview.png` is a mockup, only for comparing. The background fade in it is not part of the tiles.

## Check before you finish

1. In a test room, place all 8 changes between ant tiles and Hollowfang tiles. There is no gap or hard line.
2. Elana walks over the floor change in a straight line.
3. Run with no errors, then tell me the name of the new source.
