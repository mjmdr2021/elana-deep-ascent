# Ant area

1. Put this whole `ant_nest` folder in your Godot project at `res://assets/ant_nest/`.
2. Paste this into Claude Code:

> Read res://assets/ant_nest/README.md and add the ant area as it describes, one step at a time.

Everything below is for Claude Code.

---

## Task

Add these pieces so I can build the room called ant infested area. The scenes are finished and tested in Godot 4.3. Connect them to the game's own player, attack and ant code. Do not redraw anything and do not rebuild systems that already exist.

**Look at the project first.** Tell me in a few lines how you will connect the tiles, the attacks and the ant before you start. Then do the steps in order and test each one before the next.

`preview.gif` and `preview_egg_sac.gif` are mockups of how it should look. They are only for comparing. The egg sac in `preview.gif` is an older version. Use the one with sap.

## Size

Everything is drawn at the same size as Elana's sprite, 1 tile = 16 pixels. If her sprite is scaled in the game, use the same scale for these. Texture filter is Nearest, no color tint. Draw all of it behind Elana and the ants, and in front of the back wall.

## Step 1: tiles

`tiles/ant_tiles.png` has the same size, places and shapes as `cave_tiles_272x112.png`, the cave tileset. Find that tileset in the project. It may have another name.

- Add the ant tiles as a new atlas source in the same TileSet. Copy the collision, terrain and other settings of each cave tile to the ant tile at the same place.
- If the cave tiles use a terrain for autotiling, make a second terrain for the ant tiles.
- If the project's cave tiles have a different layout or were recolored, stop and tell me.
- Do not change the cave tiles or any finished room.

`tiles/ant_tiles_transition.png` is 4 x 4 tiles. Each change from stone to dirt is 2 tiles long. Column and row start at 0:

| Where | Cave to ant | Ant to cave |
|---|---|---|
| Floor, left to right | (0,0) (1,0) | (2,0) (3,0) |
| Ceiling, left to right | (0,1) (1,1) | (2,1) (3,1) |
| Wall on the right side of a room, top to bottom | (0,2) (0,3) | (1,2) (1,3) |
| Wall on the left side of a room, top to bottom | (2,2) (2,3) | (3,2) (3,3) |

Give them the same collision as the normal floor, ceiling and wall tiles. I will place them by hand.

Optional: tint the back wall in this room a little redder, `Color(0.85, 0.74, 0.84)`. Only the back wall of this room.

## Step 2: things that are only decor

Use a Sprite2D with the image from `sprites/`, no collision. Make one small scene for each, so I can drag them into a room.

- On the floor: `dirt_mound`, `dirt_mound_small`, `egg_pile`, `egg_pile_small`, `buried_miner_stuff`, `miner_sitting`, `miner_lying`, `miner_buried`, `skull_and_bones`
- On the back wall: `tunnel_hole_eyes`, `tunnel_hole_small`
- On the ceiling: `roots`

## Step 3: honeydew light, `honeydew.tscn`

The origin is the middle of its top, so put it on the ceiling. `brightness` is 0.6, and it slowly gets brighter and darker. It is a normal PointLight2D, like the mine lanterns. Check its item cull mask against the light masks in the project. Do not change the herb light.

## Step 4: egg sac and cocoons

`egg_sac.tscn`, `cocoon.tscn`, `cocoons_wall.tscn`

- Call `hit()` when any of Elana's attacks touches one: every weapon, and the fireballs. If the barrels and crates from `mine_decor` are already connected, use the same check. The function has the same name.
- They break in 1 hit and drop nothing.
- **Egg sac:** blocks the way until it breaks. It is a StaticBody2D and its origin is the middle of its bottom.
- **Cocoons:** do not block. They are Area2D, so make sure the attacks can also find areas. The hanging one has its origin at the top and leaves its threads on the ceiling. The origin of the wall one is its middle.
- The puddle of sap is only a picture. It does nothing to her.
- They must be whole again when she enters the room again. If the room is loaded from new, that already happens. If not, call `reset()`.

## Step 5: ant hole, `ant_hole.tscn`

Put it on the back wall above a floor. The origin is the middle of the hole.

- Set `ant_scene` to the ant enemy that is already in the game. The image of the ant is temporary. The hole takes the picture from the ant's own scene, so nothing has to change here when I replace it.
- It shows a picture of the ant climbing up inside the hole. Then the real ant appears at the same place and falls to the floor by its own gravity. If the ant has no gravity, tell me.
- `picture_faces_left` is on, because the ant looks left in its image.

| Setting | Now | What it does |
|---|---|---|
| `near` | 90 | How close Elana must be |
| `max_alive` | 2 | Ants from this hole at the same time |
| `max_total` | 4 | After this many the hole stops. 0 = never |
| `seconds_between` | 2.5 | Wait before the next one |

- It finds Elana by the group in `player_group`, which is `player`. Change it to what the project uses.
- It counts an ant as dead when its node is removed. If dead ants stay in the room, tell me.
- When the ant comes out, it sends the signal `ant_out(ant)`. If the ant needs setup, such as facing Elana or starting to chase, do it there.
- When she enters the room again it must start from zero. If the room is not loaded from new, call `reset()`.
- If the game gives XP or drops for each ant, tell me, because she can fight up to 4 from each hole every time she comes back.

## Check before you finish

1. Walk from the cave into the ant area: floor, ceiling and walls have no gaps, and she does not get stuck on the transition tiles.
2. Egg sac: blocks her, breaks with every weapon, and does not block after that.
3. Cocoons: she walks past them, and every weapon breaks them.
4. Ant hole: nothing when she is far, never more than 2 alive, stops after 4.
5. The ant that comes out acts like the other ants in the game.
6. Leave the room and come back: sacs, cocoons and holes start over.
7. The herb glow and the other lights look the same as before.
8. Run with no errors, then tell me what you could not connect.
