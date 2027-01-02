# Ant colony

1. **The `ant_nest` folder must already be in the project** at `res://assets/ant_nest/`. This one uses its ant hole and its breaking script.
2. Put this whole `ant_colony` folder in your Godot project at `res://assets/ant_colony/`.
3. Paste this into Claude Code:

> Read res://assets/ant_colony/README.md and add the ant colony as it describes, one step at a time.

Everything below is for Claude Code.

---

## Task

Add these pieces so I can build the room called ant colony, the deep part after the ant infested area. The scenes are finished and tested in Godot 4.3. Connect them the same way as the pieces from `ant_nest`. Do not redraw anything, and do not change `ant_nest` or finished rooms.

**First check that `res://assets/ant_nest/nest_breakable.gd` and `ant_hole.gd` exist.** If they are somewhere else, fix the two paths: the first `extends` line in `colony_breakable.gd`, and the script in `sap_hole.tscn`. If they are not in the project at all, stop and tell me.

Do the steps in order and test each one before the next. `preview.gif` is a mockup of how it should look. It is only for comparing.

## Size

Everything is drawn at the same size as Elana's sprite, 1 tile = 16 pixels. Use the same scale as the `ant_nest` pieces. Texture filter is Nearest, no color tint. Draw all of it behind Elana and the ants, and in front of the back wall.

## Step 1: tiles

`tiles/colony_tiles.png` has the same size, places and shapes as `ant_tiles.png` and the cave tileset. Add it the same way the ant tiles were added: a new atlas source in the same TileSet, with the collision, terrain and other settings copied from the tile at the same place. If there are terrains, make one for the colony.

`tiles/colony_tiles_transition.png` is 4 x 4 tiles, from the ant infested area to the colony. It has the same places as `ant_tiles_transition.png`. Column and row start at 0:

| Where | Ant area to colony | Colony to ant area |
|---|---|---|
| Floor, left to right | (0,0) (1,0) | (2,0) (3,0) |
| Ceiling, left to right | (0,1) (1,1) | (2,1) (3,1) |
| Wall on the right side of a room, top to bottom | (0,2) (0,3) | (1,2) (1,3) |
| Wall on the left side of a room, top to bottom | (2,2) (2,3) | (3,2) (3,3) |

`tiles/colony_tiles_filled.png` is 4 x 2 tiles: normal tiles with something in the holes. Row 0 has eggs, row 1 has sap. The columns are floor, ceiling, wall on the left side of a room, wall on the right side of a room. Give them the same collision as the normal ones. If a terrain is used, add them as other versions of those tiles with a low probability, about 0.2 each.

Optional: tint the back wall in this room darker and redder, `Color(0.6, 0.47, 0.84)`. Only the back wall of this room.

## Step 2: things that are only decor

Use a Sprite2D with the image from `sprites/`, no collision. Make one small scene for each.

- `brood_wall`: on the back wall
- `sap_drips`: on the ceiling
- `food_leftovers`: on the floor

`sap_pillar.tscn` is already a scene. The origin is the middle of its bottom. Set `tiles` so that it goes from the floor to the ceiling. It changes in the editor right away. It has no collision, she walks in front of it.

## Step 3: honeypot ant, `honeypot_ant.tscn`

This is the light of the room. It hangs from the ceiling, and the origin is the middle of its top. It is not an enemy and can not be hit. It is a normal PointLight2D. Check its item cull mask like you did for the honeydew light. Do not change the herb light.

## Step 4: larvae and fungus

`larvae_pile.tscn` and `fungus_garden.tscn`. The origin is the middle of the bottom.

- Call `hit()` when any of Elana's attacks touches one: every weapon, and the fireballs. Use the same check as for the cocoons of `ant_nest`. Both are Area2D.
- One hit is enough. They do not block the way, do not attack and drop nothing.
- **Larvae:** they wiggle while alive, then pop into green goo.
- **Fungus:** bursts, then the spores sink to the floor. The spores only look nice, they do nothing to her. While it bursts it is drawn in front of Elana with `front_z`, which is 5. If that is not in front of her in this project, change the number.
- They must be back when she enters the room again. If the room is loaded from new, that already happens. If not, call `reset()`.

## Step 5: sap hole, `sap_hole.tscn`

It is the ant hole of `ant_nest` with another picture. The settings and the script are the same, so connect it the same way: set `ant_scene` to the ant enemy, check `player_group`, and use what you already did for `ant_out`. The origin is the middle of the hole. Put it on the back wall above a floor.

The egg sacs, cocoons and holes from `ant_nest` can also be used in this room.

## Check before you finish

1. Walk from the ant infested area into the colony: floor, ceiling and walls have no gaps, and she does not get stuck on the transition tiles.
2. Larvae and fungus: she walks past them, and every weapon breaks them in one hit.
3. The fungus burst covers Elana for a moment, and everything is gone at the end.
4. Sap hole: the ant climbs up behind the sap, never more than 2 alive, stops after 4.
5. Leave the room and come back: everything starts over.
6. The ant infested area and the herb glow look the same as before.
7. Run with no errors, then tell me what you could not connect.
