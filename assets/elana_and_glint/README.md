# Elana's attacks, her new movements, and Glint

Put this folder in the project at `res://assets/elana_and_glint/`. Then type in Claude Code: `read the readme in assets/elana_and_glint and do it`

Everything below is for Claude Code.

- **The attacks, plunges, dodge, wall jump, effects and controls are already built in the game.** This is only the art. Connect it to what is there. Do not change damage, hitboxes, speed, cooldowns or controls, and do not build a second version of anything.
- Look at the project first. If an animation here has no place in the game, or something is different from this file, make one list and ask Jeff.
- Every file is one row of frames. Elana looks right, use `flip_h` as before. Filter Nearest, no compression, no mipmaps.
- **The frames have different sizes, but Elana is in the same spot, measured from the middle of the frame.** Keep her sprite centered and do not change scale, offset or collision. The wall sprites are the only exception, see below.
- Times are thousandths of a second per frame. For attacks they are only proportions: the game decides how long an attack takes.
- If a file with the same job exists already, replace it. If she has older versions of these attacks from a folder `elana_attacks` or `elana_attack_sprites`, these are the same or newer.
- `head_positions.json`: how far her head is from its place in the idle animation, x and y for every frame, looking right. One entry means the same in all frames. Add it to `bob` of her scarf and ponytail, so they stay on her. `null` = hide both for this frame.

---

# 1. Attacks (folder `attacks`)

"Hit" is the frame where the hit is seen, counted from 0. "Repeats" plays until the next part starts.

| File | Frames | One frame | Times | Hit | Repeats |
|---|---|---|---|---|---|
| `elana_fist_punch_up` | 5 | 94x75 | 45, 24, 32, 40, 60 | 2 |  |
| `elana_fist_punch_down` | 5 | 94x75 | 45, 24, 32, 40, 60 | 2 |  |
| `elana_fist_air_slam` | 7 | 94x75 | 80, 80, 20, 32, 42, 42, 90 | 3 |  |
| `elana_fist_uppercut_charge` | 4 | 94x75 | 65 | - | yes |
| `elana_fist_uppercut_start` | 1 | 94x75 | 35 | 0 |  |
| `elana_fist_uppercut_rise` | 4 | 94x75 | 30 | - | yes |
| `elana_fist_uppercut_end` | 2 | 94x75 | 60, 120 | - |  |
| `elana_sword_up` | 6 | 94x75 | 45, 22, 24, 34, 38, 55 | 2 |  |
| `elana_sword_slam` | 5 | 94x75 | 55, 22, 30, 40, 60 | 2 |  |
| `elana_sword_sweep` | 6 | 94x27 | 90, 35, 35, 50, 50, 70 | 2 |  |
| `elana_sword_heavy_up` | 9 | 94x67 | 120, 110, 130, 35, 35, 45, 60, 70, 130 | 4 |  |
| `elana_sword_dash` | 1 | 46x27 | 220 | 0 |  |
| `elana_sword_air_dash` | 1 | 46x27 | 220 | 0 |  |
| `elana_sword_air_down` | 7 | 94x75 | 70, 60, 20, 32, 45, 45, 80 | 3 |  |
| `elana_spear_sweep` | 9 | 94x27 | 90, 40, 40, 40, 40, 40, 45, 55, 70 | 2 |  |
| `elana_spear_up` | 8 | 94x75 | 70, 28, 28, 28, 35, 40, 45, 90 | 2 |  |
| `elana_spear_dash` | 4 | 46x27 | 30 | 0 | yes |
| `elana_spear_air_dash` | 4 | 46x27 | 30 | 0 | yes |
| `elana_spear_charge` | 4 | 126x47 | 60 | - | yes |
| `elana_spear_charge_more` | 2 | 126x47 | 60 | - | yes |
| `elana_spear_charge_full` | 2 | 126x47 | 60 | - | yes |
| `elana_spear_charged_dash` | 4 | 126x47 | 30 | 0 | yes |
| `elana_spear_air_down` | 10 | 94x75 | 75, 30, 25, 22, 22, 24, 34, 40, 40, 75 | 4 |  |
| `elana_claw_sweep` | 9 | 94x27 | 45, 25, 25, 25, 25, 25, 25, 35, 45 | 2 |  |
| `elana_claw_up_start` | 3 | 94x75 | 40, 45, 25 | 2 |  |
| `elana_claw_up_rise` | 4 | 94x75 | 30 | - | yes |
| `elana_claw_up_end` | 3 | 94x75 | 35, 40, 90 | - |  |
| `elana_claw_dash` | 4 | 62x27 | 30 | 0 | yes |
| `elana_claw_air_dash` | 4 | 62x27 | 30 | 0 | yes |
| `elana_hammer_up` | 9 | 94x75 | 70, 75, 95, 24, 24, 34, 55, 95, 115 | 4 |  |
| `elana_hammer_down` | 8 | 94x75 | 70, 80, 110, 22, 34, 60, 130, 120 | 4 |  |
| `elana_hammer_side` | 9 | 94x75 | 70, 80, 95, 24, 24, 30, 60, 110, 130 | 4 |  |
| `elana_hammer_air_down` | 8 | 94x75 | 70, 80, 100, 22, 34, 55, 90, 110 | 4 |  |
| `elana_hammer_spin_charge` | 2 | 94x75 | 105 | - | yes |
| `elana_hammer_spin` | 6 | 94x75 | 34 | 0 | yes |
| `elana_hammer_spin_end` | 1 | 94x75 | 320 | - |  |
| `elana_plunge_sword_start` | 2 | 94x75 | 60, 30 | - |  |
| `elana_plunge_sword_fall` | 4 | 94x75 | 25 | 0 | yes |
| `elana_plunge_sword_land` | 4 | 94x75 | 30, 40, 45, 90 | 0 |  |
| `elana_plunge_spear_start` | 2 | 94x75 | 55, 35 | - |  |
| `elana_plunge_spear_fall` | 4 | 94x75 | 25 | 0 | yes |
| `elana_plunge_spear_land` | 4 | 94x75 | 30, 40, 45, 90 | 0 |  |
| `elana_plunge_hammer_start` | 2 | 94x75 | 190, 30 | - |  |
| `elana_plunge_hammer_fall` | 4 | 94x75 | 25 | 0 | yes |
| `elana_plunge_hammer_land` | 4 | 142x75 | 35, 50, 75, 260 | 0 |  |
| `elana_plunge_claw_start` | 2 | 94x75 | 50, 95 | - |  |
| `elana_plunge_claw_fall` | 1 | 94x75 | 25 | - | yes |
| `elana_plunge_claw_land` | 9 | 94x75 | 30, 28, 28, 28, 28, 28, 30, 45, 60 | 0 |  |

- `plunge_..._fall` plays until she touches the ground. `plunge_claw`: the chain and the claw on the ground are not in the picture, the game draws them.
- The normal hammer attack keeps its 10 pictures, only the timing is new: 110, 150, 32, 45, 90, 110, 120, 32, 70, 170. Same total time as now.
- `hammer_spin`: slow in the first turn (120, 105, 90, 75, 62, 50), then 34 per frame, slow again in the last turn.
- Herbs do not change the yellow of her fists.

---

# 2. Movements (folder `movement`)

| File | Frames | One frame | Times | Repeats |
|---|---|---|---|---|
| `elana_dodge_roll` | 10 | 46x27 | 45, 36, 36, 36, 36, 36, 36, 36, 36, 50 | no |
| `elana_wall_grab` | 3 | 46x27 | 60, 90, 350 | no, hold the last frame |
| `elana_wall_slide` | 4 | 46x27 | 71 | yes |
| `elana_wall_jump` | 3 | 46x27 | 60, 80, 100 | no, hold the last frame |
| `elana_idle_play_fist` | 48 | 78x59 | 83 | no |
| `elana_idle_play_sword` | 48 | 78x59 | 83 | no |
| `elana_idle_play_spear` | 58 | 78x59 | 83 | no |
| `elana_idle_play_claw` | 60 | 78x59 | 83 | no |
| `elana_idle_play_hammer` | 64 | 78x59 | 83 | no |

- **Dodge roll:** stretch or shorten all times together so it fits the dodge of the game. She has no weapon in her hands in the roll and wall sprites, so they are the same for every weapon.
- **Wall grab, then slide:** play `wall_grab` when she touches the wall. She stays still for 0.5 seconds, then `wall_slide` while she slides down.
- **Where the wall is:** in `wall_grab` and `wall_slide` the wall is on her right and its edge is exactly in the **middle of the frame**. So while she is on a wall, move only the sprite sideways until its middle is on the edge of the wall, and put it back when she leaves. Left wall: the same with `flip_h`. Scarf, ponytail and auras must move along with the sprite.
- **Wall jump:** she looks where she flies, the wall is behind her. So `flip_h` changes in the moment she jumps. Hold the last frame until the normal air animation takes over.
- **`idle_play_...`** is one for each weapon. It starts and ends in her normal idle pose. Play it once after she stands still for about 8 to 12 seconds, then go back to the normal idle. Stop it at once when she moves, attacks or gets hit.

---

# 3. Glint (folder `glint`)

The folder has a `.gdignore`, so Godot does not see it. That is on purpose, because the class name `GlintSprite` may only exist once.

1. Compare the project's `glint_sprite.gd` with the new one. If it was changed by hand, bring those changes over and tell Jeff which ones. If the project already has this new version, skip this part.
2. Copy `glint/glint_sprite.gd` and everything in `glint/sprites` over the old ones in `res://assets/glint/`. **Do not copy the `.gdignore`.** Then delete the folder `glint` from here.

What is new, and what to connect:

- **Idle animations only while Elana stands still.** `still_time` is the same as before: seconds she stands still, 0 when she moves. When she walks he only breathes and moves his whiskers.
- **Scouting look.** When X is pressed while she has a weapon, he looks a bit like that weapon:

```gdscript
glint_sprite.scout_look = "sword"      # "sword", "claw", "spear" or "hammer". Set it when scouting starts with that weapon
glint_sprite.scout_look = ""           # when scouting ends, or when the weapon runs out while he scouts
```

  Scouting without a weapon: leave it empty, he looks normal.
- **Elana turns around.** Glint is always in front of her. In the frame she turns, put him on her other side at once, set his `flip_h`, and call `turn()` with the spot where he was:

```gdscript
var old := glint_sprite.global_position
# ...put him on her other side, flip him...
glint_sprite.turn(old)
```

  He zips there behind her with a smear in 0.2 seconds. If the project moves him there slowly by itself, turn that off for this moment only. `behind_z` is added to his z index during the smear, so that he is behind Elana. Check it with the z index of her sprite, scarf and hair.
- **Elana falls.** Set it every frame while he follows her. He gets pulled long, more when she falls faster:

```gdscript
glint_sprite.fall_speed = maxf(0.0, velocity.y) / pixel_size if not is_on_floor() else 0.0
```

  `full_drop` is the falling speed with the longest smear, in art pixels per second. Set it to about her fastest fall. While he scouts, keep `fall_speed` at 0.
- Call `glint_sprite.stop_smear()` before he changes into a weapon, after a respawn and when the room changes.

His light, his herb colors and `glint_transform` stay as they are and work with this.

---

## Check before you finish

1. Every attack and movement, looking left and right. Her feet stay at the same height and she does not jump to the side.
2. Both walls: hand and feet touch the wall, no gap and not inside it. Jump from wall to wall and from the floor.
3. Scarf and hair stay on her.
4. Get hit in the middle of a roll, a slide, an idle and a charge: nothing keeps repeating, and the sprite is back in its normal place.
5. Glint: turn left and right quickly, drop from high up, scout with each weapon, stand still for 30 seconds.
6. Run with no errors, then tell Jeff what you connected and what had no place.
