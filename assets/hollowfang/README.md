# Hollowfang: new look for all five attacks, and the Swarmer

This is **art plus the code that plays it**. It is not a new boss. The game's `hollowfang.gd`, `hollowfang_spit.gd`, `hollowfang_spike.gd` and the Swarmer keep their brain: states, cooldowns, attack selection, aiming, damage, HP, pending group. Only their placeholder look is replaced.

**Rules for this job**
- Read the game's Hollowfang code, both projectiles, the Swarmer and the boss room first. Then tell Jeff in a few lines how you will connect it.
- Only add and connect. Do not rebuild the boss. Do not change numbers (damage, cooldowns, speeds, counts) except the ones under "Ask Jeff".
- If something in the project is different from what this file expects, ask before you change it.
- Do the steps in order, and let Jeff test after each one. Do not do everything in one go.
- Do not add poses, effects or animations that are not in here.

Put this folder at `res://assets/hollowfang/`. The debris and the stalactites use pictures from `res://assets/hollowfang_nest/decor/` (the nest pack). If that folder is somewhere else in the project, change `DECOR` in `boss_fx.gd` and `stalactite.gd`. The other paths are `DIR` in `hollowfang_art.gd` and the `preload` lines in the egg, spike and swarmer scripts.

All pictures are 1 art pixel = 1 game pixel for a boss that is about 400 px wide. Texture filter Nearest, no mipmaps.

If the project already has a class called `BossFx`, `CameraShake`, `Stalactites` or `FallingStalactite`, rename mine.

## Files

| File | What |
|---|---|
| `hollowfang_art.gd` | **The one node to use.** Holds all looks and shows the right one |
| `hollowfang_slam_art.gd` + png | BA, head slam with roar |
| `hollowfang_thrust_art.gd` + png | CA, three thrusts |
| `hollowfang_tail_slam_art.gd` + png | CD, repeated tail slam |
| `hollowfang_spit_art.gd` + `hollowfang_spit.png` | Spit Volley, the head |
| `hollowfang_eject_art.gd` + `hollowfang_spikes.png` | Eject Spikes, the head |
| `hollowfang_egg_art.gd` + `egg.png` | look of one spit projectile |
| `hollowfang_spike_art.gd` + `spike.png` | look of one spike projectile, 50x8 |
| `hollowfang_swarmer_art.gd` + `swarmer.png` | look of the Swarmer, 8 frames of 40x24 |
| `hollowfang_tail.png` | the tail alone, always its own sprite |
| `hollowfang_head_places.gd` | where his head is in every frame |
| `boss_fx.gd` | smoke, dust, debris (all math) |
| `camera_shake.gd` | camera shake, only if the game has none |
| `stalactite.gd`, `stalactites.gd` | falling stalactites, only if the game has none |

## Step 1: the body

1. Add a `Node2D` with `hollowfang_art.gd` to the boss. Set `player`.
2. Place it: in the picture the floor is y = 224, the left edge is x = 0, his chest ends at x = 390, he looks to the right. For looking left use `scale.x = -1` on this node.
3. **His left edge is a straight cut.** It must sit behind a wall or outside the screen.
4. Hide the placeholder shapes of body and head. Keep their collision.
5. Every frame, move the game's `_head` node (or at least its hitbox and hurtbox) to `art.head_place()`, and turn it with `art.head_angle()`. The head is about 150x95. If the game moves `_head` itself with tweens during an attack, the art and the hitbox will not match: then let the art lead. Ask Jeff if that is not a small change.
6. He needs free room above: while he spits upwards the head reaches about 35 px higher than in the rest pose.
7. Set `ceiling_height` to the real height of the room (floor to ceiling).

`art.cancel()` stops everything (death, phase change, stun).

**Camera shake:** first look if the project already has one. If yes, leave `shake` empty and call the game's shake from the signals below. If not, put `camera_shake.gd` on a Node under the Camera2D and give it to `art.shake`.

## Step 2: BA, the head slam

`art.head_slam()` plays all of it. Use the signals of `art.slam`:

| Signal | When | Use |
|---|---|---|
| `roar_started` | mouth wide open | roar sound, light shake |
| `roar_ended` | the head starts to swing | |
| `hit_ground` | the head hits the floor | damage starts, hard shake |
| `eyes_opened` | he gets up | damage ends |
| `finished` | back in rest pose | |

`roar_time` = how long he roars (use the game's telegraph time), `down_time` = how long the head stays on the floor, `speed` = everything.

## Step 3: CA, the thrusts

`art.thrusts()`: thrust 1, back, thrust 2, back, charge, thrust 3 (the long one). Signals of `art.thrust`:
`thrust(number)` damage starts, `bite(number)` full reach, damage ends after this, `charge_started` / `charge_ended`, `finished`. `charge_time` = the warning before the third one.

## Step 4: CD, the tail slam

`art.tail_slams(3)`: up, slam, up, slam, up, slam. No waiting before a slam.

The frames of one slam are in `SLAM` in `hollowfang_tail_slam_art.gd`: top 4, down 5-7, hit 8, floor 9-10, up 11-13. This part repeats. Ask it any time:
- `art.tail_slam.can_hurt()` true only on the way down and at the hit
- `art.tail_slam.slam_number()` 1, 2, 3 (0 = none), `phase()` the name of the part, `slam_time()` seconds for one slam
- signals `slam_started(number)`, `hit_ground(number)`, `slam_ended(number)`, `finished`

The tail touches the floor from about x = 150 to x = 370 in the picture.

**Stalactites:** if the game already drops some, call that from `hit_ground` and leave `stalactites` empty. If not: add a Node2D with `stalactites.gd` to the room, put 6 to 10 nodes with `stalactite.gd` under it (position = the ceiling line, `kind` = which picture), and give it to `art.stalactites`. They must only hang where there is a real ceiling. Damage: signal `hit_body(body)`; set their collision mask to the player's layer and `floor_mask` to the terrain. Each slam drops `how_many` (2), one of them always the closest to the player. They grow back after 6 seconds.

## Step 5: Spit Volley

The game stays in charge: `spit_count`, `spit_fire_interval`, the new aim for every shot, the +-15 degrees, damage, HP, `_spit_volley_pending`.

- Telegraph starts: `art.spit_open()` (needs 0.24 s)
- Between the shots, every frame: `art.spit.look(art.spit.aim_at(player_middle))`, so his head follows her
- Every shot:
```gdscript
var angle := art.spit.aim_at(_get_target().global_position) + random_spread   # the game's own spread
var start := art.spit.shoot(angle)      # where the egg comes out
# start the game's spit projectile at `start`, flying in direction `angle`
```
  This replaces "60 px out from the head".
- After the last shot: `art.spit.close()`

On the projectile: hide the placeholder, add a child Node2D with `hollowfang_egg_art.gd`, give it `fx = art.fx`, call `fly(angle)`. Do not rotate the projectile itself.
- Hits Elana, or is destroyed: `art.fx.shells(position)` and remove it, no hatch.
- Hits terrain: stop it, turn off its damage and hurtbox, call `land(normal)`, wait for the signal `burst` (0.32 s), then spawn the Swarmer there as before. It must still count in `_spit_volley_pending` during these 0.32 s.
- Times out in the air after 5 s: no `land`, just `art.fx.shells(position)` and spawn the Swarmer as before.

## Step 6: Eject Spikes

- Telegraph starts: `art.eject_curl()` (0.26 s)
- Hold starts (`EJECT_HOLD`, 1 s): **pick the random points in the trigger zone now**, not when he fires, and call `art.eject.show_spikes(points)`. The spikes push out of his forehead and already point at them. Any number works.
- End of the hold, in `_fire_eject_spikes()`: `for s in art.eject.fire():` start one game spike at `s.position` in direction `s.angle`. Do not pick new points here.
- After `eject_active_time`: `art.eject.uncurl()`

On the projectile: hide the placeholder rect, add a child Node2D with `hollowfang_spike_art.gd`, call `fly(angle)`. When it hits terrain call `stick()`. Do not rotate the projectile itself, only its collision shape. **The spike is 50x8 now** (was 40x6): make its collision and hurtbox 50x8. Speed, drag, stun, HP and lifetime stay.

## Step 7: the Swarmer

Jeff wants this look for the Swarmer. Hide its placeholder and add a child Sprite2D with `hollowfang_swarmer_art.gd`, at its feet. It turns and crawls by itself, from how the Swarmer really moves. The body in the picture is about 34x16. Compare that with the Swarmer's collision: if they are far apart, ask Jeff before changing the collision. If Swarmers are also used in other places, ask if they should look like this there too.

## Ask Jeff

1. **Spit speed.** The game has 180 px/s. The preview he liked used 560, which looks like a bullet. 180 looks slow with this art.
2. **Swarmer collision**, if it does not fit the picture.

## Test

- Each attack alone, then in the normal attack selection.
- Head hitbox on the head in all five attacks.
- Tail: exactly one tail visible at any time.
- Boss dies or changes phase in the middle of each attack: no spikes left on his head, no shake left on the camera.
- Spit: an egg on the floor, on a wall and on the ceiling. Kill all Swarmers, then he may spit again.
- Pixels: nothing blurry, no smooth rotation on eggs and spikes.
