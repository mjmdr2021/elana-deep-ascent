# Abandoned mine decor

1. Put this whole `mine_decor` folder in your Godot project at `res://assets/mine_decor/`.
2. Paste this into Claude Code:

> Read res://assets/mine_decor/README.md and add the mine decor as it describes, one step at a time.

Everything below is for Claude Code.

---

## Task

Add these pieces so I can place them in the room called abandoned mining area. The scenes are finished and tested in Godot 4.3. Connect them to the game's own player, attack and health code. Do not redraw anything and do not rebuild systems that already exist.

**Look at the project first.** Tell me in a few lines how you will connect the attacks, the health, the ladder and the lights before you start. Then do the steps below in order and test each one before the next.

`preview.gif` is a mockup of how it should look. It is only for comparing. Elana slides in it because it is not the real game.

## Size

Everything is drawn at the same size as Elana's sprite, 1 tile = 16 pixels. If her sprite is scaled in the game, use the same scale for these. Texture filter is Nearest, no color tint. Draw all of it behind Elana and in front of the back wall.

## Step 1: things that are only decor

Use a Sprite2D with the image, no collision. She walks in front of them.

`stairs`, `pulley`, `pickaxe_and_bags`, `tools`, `mine_cart`, `mine_cart_tipped`, `rails`, `rails_broken`, `ladder_broken`, `chain_hook`, `helmet`, `fallen_planks`, `cobweb`

- They are in `sprites/`. All stand on the floor, except `chain_hook` and `cobweb`, which hang from the ceiling.
- `rails` repeats side by side. The wooden pieces under the rail sink 3 pixels into the floor.
- `cobweb` is for a top left corner. Flip it for a top right corner.
- The ore in the carts, bags and bucket is only a picture. It can not be picked up.
- Make one small scene for each, so I can drag them into a room.

## Step 2: support beams, `support_beams.tscn`

4 tiles wide and 2 tiles high. The origin is the middle of its bottom. The top is a one-way floor: she walks under it, jumps up through it and lands on it. Set its collision layer to the one the game uses for ground. If the game already lets her drop through one-way floors, make it work here too.

## Step 3: lanterns, `lantern.tscn`

The origin is the top of its chain, so put it on the ceiling.

- `lit` off shows the dark lantern with no light.
- `brightness` is 0.7. `flicker` is on.
- It uses a normal PointLight2D. If the game already has its own way to make lights, use that, but keep my 3 `lantern_light` textures and the flicker.
- It should light the walls, the ground and Elana. Check its item cull mask against the light masks in the project. The herb light uses its own layer so that it does not tint Elana. Do not change that one.

## Step 4: barrel and crate, `barrel.tscn` and `crate.tscn`

They block the way until they are broken. The origin is the middle of the bottom.

- Call `hit()` when any of Elana's attacks touches one: every weapon, and the fireballs. Use the same check the game uses for hitting enemies.
- Set the collision layers so that they block Elana. Tell me if they also block enemies.
- `hits` is 1. `drop_chance` is 1, so each always drops one apple.
- They must be whole again when she enters the room again. If the room is loaded from new, that already happens. If not, call `reset()`.

## Step 5: apple, `apple.tscn`

The barrel and the crate drop it by themselves. Touching it heals 5% of her total health at once.

- `heal_part` is 0.05. When she touches it, the apple sends the signal `eaten(player, part)` and calls `heal_part(part)` on the player if that function exists. Add that function and use the game's own heal code. Never go above her full health.
- It finds Elana by the group in `player_group`, which is `player`. Change it to what the project uses.
- Its collision mask must be the ground, and the mask of its `Touch` area must be Elana's layer.
- If the game shows healing numbers or plays a sound when healing, use the same here.

## Step 6: ladder, `ladder.tscn`

The origin is the middle of its bottom. Set `tiles` for the height. It changes in the editor right away.

The ladder only says where it is. Add the climbing to Elana's own movement code as a new state:

| Input | What happens |
|---|---|
| W at a ladder | grabs it and climbs up |
| S on the ladder | climbs down |
| S on top of the ladder | climbs down from the top |
| nothing | she holds still, no gravity |
| jump | lets go |

- Use the project's own input actions. **If W or S already does something, tell me before you change it.**
- While she climbs: no gravity, no left and right, and her x is the middle of the ladder.
- If she has a climbing animation, use it, and pause it when she holds still. If not, use her idle for now and tell me.
- If she gets hit or stunned, she lets go.

This worked in my test. Fit it to her code. `feet` is the y of the bottom of her collision shape and `HALF` is from her origin to her feet:

```gdscript
# find a ladder: she overlaps it, or she stands on its top
var near: MineLadder = null
for l in get_tree().get_nodes_in_group("ladder"):
	if l.overlaps_body(self) or (absf(global_position.x - l.global_position.x) < 6 and absf(feet - l.top_y()) < 3):
		near = l

# grab it. climb is -1 for W and 1 for S
if not climbing and near and ((climb < 0 and feet > near.top_y() + 2) or (climb > 0 and feet < near.bottom_y() - 2)):
	climbing = true
	ladder = near
	add_collision_exception_with(ladder.top_floor())
	global_position.x = ladder.global_position.x

# on the ladder
if climbing:
	velocity = Vector2(0, climb * CLIMB_SPEED)      # 45 pixels a second at scale 1
	move_and_slide()
	# then measure feet again
	if climb < 0 and feet <= ladder.top_y():
		global_position.y = ladder.top_y() - HALF    # she stands on the small floor on top
		let_go()
	elif climb > 0 and (is_on_floor() or feet >= ladder.bottom_y()):
		let_go()

# let_go(): climbing = false, velocity = zero, remove_collision_exception_with(ladder.top_floor())
```

The ladder has a small one-way floor on its top, `Top`. Put it on the ground layer. The numbers 6, 3 and 2 are for scale 1.

## Check before you finish

1. Beams: walk under, jump up through, stand on top, walk off.
2. Barrel and crate: they block her, break with every weapon, and do not block after breaking.
3. Apple: heals 5%, and does not go above full health. It stays on the ground and does not fall through.
4. Ladder: up, down, hold still, jump off, get hit on it, and step from the top onto a ledge.
5. Lanterns: they light the room and flicker, and the herb glow looks the same as before.
6. Leave the room and come back: barrels and crates are whole again.
7. Run with no errors, then tell me what you could not connect.
