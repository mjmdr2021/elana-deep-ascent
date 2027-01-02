# Ant ledges

1. Put this whole `ant_ledges` folder in your Godot project at `res://assets/ant_ledges/`.
2. Paste this into Claude Code:

> Read res://assets/ant_ledges/README.md and add the ant ledges as it describes.

Everything below is for Claude Code.

---

## Task

Add 4 small ledges for the two ant rooms. They are ready scenes, tested in Godot 4.3. Elana jumps up through the bottom and lands on top, **the same as the top of `support_beams` from `mine_decor`**. Do not write new movement code, do not redraw anything and do not change finished rooms.

| Scene | Room |
|---|---|
| `ledge_nest_a.tscn`, `ledge_nest_b.tscn` | Ant infested area |
| `ledge_colony_a.tscn`, `ledge_colony_b.tscn` | Ant colony |

- Each one is 1 tile wide, 16 pixels. The origin is the middle of its top, where she stands. Two next to each other make a wider ledge.
- Set the collision layer to the same one as the support beams. If the support beams are not in the project, use the layer of the ground.
- If the game lets her drop down through the support beams, it must work here the same way.
- Same scale as the other ant pieces, texture filter Nearest, no color tint. Draw them behind Elana and the ants, and in front of the back wall.
- `preview.png` is a mockup of how it should look. It is only for comparing.

I will place them in the rooms myself.

## Tell me

- How high Elana can jump, in tiles, so that I know how far apart to put them.
- If ants can also stand on them.

## Check before you finish

1. She jumps up through each ledge from below and lands on top. She does not hit her head.
2. She can walk off both sides, and walk across two ledges that touch without getting stuck.
3. The support beams work the same as before.
4. Run with no errors, then tell me what you could not connect.
