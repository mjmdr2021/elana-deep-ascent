# The five ants: pictures and animations

Normal Ant, Flying Ant, Warrior Ant, Shellback, Swarmer. This folder **replaces the older `ants` folder** (the one with three idle pictures). `warrior_ant_idle.png`, `shellback_idle.png` and `swarmer_idle.png` keep their names but are now strips with many frames.

**Rules for this job**
- Look first at `enemy.tscn`, `warrior_ant.tscn`, `shellback.tscn`, `swarmer.tscn`, the flying ant's scene and their scripts. Then tell Jeff in a few lines what you will change.
- Only add and connect. HP, damage, defense, speeds, resistances, cooldowns and AI stay like they are.
- If something is different from what this file says, or a name does not exist, ask before you change it.
- The ant Swarmer is **not** Hollowfang's Swarmer (a small snake). Do not touch that one.
- Do not add other poses or effects.

Put the folder at `res://assets/ants/`. Texture filter Nearest, no mipmaps, no compression.

## The pictures

All look to the **left**. Every picture of one ant has the same frame size, so nothing jumps when the animation changes. The middle of the bottom row is the point between the feet.

`ant_art.gd` cuts the strips and has every frame's time. You do not need to type frames by hand:

```gdscript
AntArt.setup($AnimatedSprite2D, "warrior_ant")   # normal_ant, flying_ant, warrior_ant, shellback, swarmer
$AnimatedSprite2D.play("walk")
```

`setup()` puts the feet at the sprite node's position. So place the sprite node on the bottom edge of the body box. For the flying ant, move the sprite node so the ant's body sits on the body box.

| Ant | Frame | Animations |
|---|---|---|
| `normal_ant` | 64x44 | idle, walk, attack, leap, jump, death |
| `warrior_ant` | 124x60 | idle, walk, attack, stab, jump, death. Slash is separate |
| `shellback` | 68x34 | idle, walk, attack, death |
| `swarmer` | 32x26 | idle, walk, attack, death |
| `flying_ant` | 76x56 | fly, attack, drop, land. Slash is separate |

If the old scenes use other animation names, keep the game's names in the code and only play the matching new one.

## Steps

### 1. Looks
- Connect all five ants with `AntArt.setup()`. Take the tint off (back to white).
- The pictures are drawn at real size, so the ant's scale must be 1. If the Warrior Ant still has scale 1.4 or the Swarmer 0.6, set it to 1 and give the boxes the sizes they had with the scale, so **the fight stays the same**:

| | Body | Hurtbox | Attack zone |
|---|---|---|---|
| Warrior Ant (was 1.4) | 22.4x22.4 | 33.6x28, offset (0, -2.8) | 28x22.4 |
| Swarmer (was 0.6) | 9.6x9.6 | 14.4x12, offset (0, -1.2) | 12x9.6 |

- The aggro zone and every other offset under the scaled node is multiplied the same way. The scenes share `enemy.tscn`, so make the shapes unique in each scene first. If this was already done with the older folder, leave it.
- When an ant turns around, flip only the sprite (`flip_h`). Flip the slash with it.

### 2. Walk
The walk is made for the normal speeds: Normal Ant and Warrior Ant 40, Shellback 20, Swarmer 45. When an ant chases, play it faster: `speed_scale = current speed / normal speed`.

### 3. Attacks
The damage should happen on the hit frames. Frames count from 0. "Reach" is how far the picture goes in front of the ant's middle, in pixels.

| Ant | Animation | Hit frames | First hit after | Total | Reach |
|---|---|---|---|---|---|
| Normal Ant | attack | 3 to 4 | 275 ms | 595 ms | 20 |
| Normal Ant | leap | 3 to 5 | 320 ms | 715 ms | 29 |
| Warrior Ant | attack (slash) | 4 to 5 | 395 ms | 735 ms | 39 with the slash |
| Warrior Ant | stab | 7 to 9 | 420 ms | 765 ms | 54 |
| Shellback | attack | 4 to 5 | 535 ms | 985 ms | 25 |
| Swarmer | attack | 2 to 4 | 190 ms | 525 ms | 15 |
| Flying Ant | attack (slash) | 6 to 8 | 260 ms | 535 ms | 27 |

- The forward move is already in the pictures. Do not also push the body forward.
- If the game has its own attack time, use `speed_scale` so the animation fits it. Keep the game's timing and damage.
- **Second attacks:** `leap` (Normal Ant) and `stab` (Warrior Ant) are a second look for their attack. Pick one of the two at random each time. Same damage and cooldown. They reach further than the attack zone, so **ask Jeff** if the zone should reach further for them or stay the same.
- **Flying Ant attack:** it only slashes when Elana is close to it. If it has no attack in the code yet, ask Jeff for the damage and the cooldown first.

### 4. Slash
`warrior_ant_slash.png` and `flying_ant_slash.png` are their own pictures, so they can be recolored or used again. The frame size is the same as the ant's.
- Make a second `AnimatedSprite2D` at the **same place** as the ant's sprite, in front of it, hidden. Call `AntArt.setup()` on it with the same ant.
- Show it and play `slash` when the attack reaches **frame 3** (Warrior Ant) or **frame 5** (Flying Ant). Hide it when it ends. Give it the same `speed_scale` and `flip_h`.
- If the attack is stopped (hit, death), hide it right away.

### 5. Jump (only Normal Ant and Warrior Ant)
The pictures do not move up. The body moves with the game's physics:

| Play | When |
|---|---|
| `jump_start` | on the ground, before the jump. 200 ms. Give the upward speed when its last frame starts (after 150 ms) |
| `jump_up` | going up, repeats |
| `jump_top` | near the top, when the up and down speed is small |
| `jump_down` | going down, repeats. Also when it walks off an edge |
| `jump_land` | touches the floor, then back to idle or walk |

If these ants do not jump in the code yet, only add the animations and **ask Jeff when they should jump** and how high. Shellback and Swarmer never jump.

### 6. Death
- Normal Ant, Warrior Ant, Shellback, Swarmer: play `death` once. The last frame stays.
- **Flying Ant:** play `drop_start` once, then `drop_loop` while it falls with normal gravity. When it touches the terrain, play `land` once. It needs the collision with the terrain while it falls, but no hurtbox and no damage.
- When death starts, turn off the attack, the hurtbox and the AI at once.
- Keep what the game does now with a dead enemy (drops, removing it), but wait until the animation is over.

## Test

- Each ant stands on the floor, not in it and not above it, in every animation.
- Walk left and right: they look where they go, the slash too.
- With Visible Collision Shapes on, the boxes are the same size as before.
- Each attack hurts Elana once, on the hit frames, not in the wind-up.
- Hit an ant in the middle of its slash: no slash stays on the screen.
- Kill the Flying Ant high up and just over the floor: it falls, lands once and lies still.
- Ants that hatch from the Ant Queen's eggs use the new pictures too.
