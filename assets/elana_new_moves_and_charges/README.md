# Elana: new moves and charges

1. Put the `elana_new_moves_and_charges` folder into `res://assets/`.
2. Paste this into Claude Code:

> Read the readme in assets/elana_new_moves_and_charges and do it.

Everything below is for Claude Code.

---

- **This is only art.** The attacks, the chain claw mechanics, plunges, charging, wall jump, air dash, effects and controls are built in the game already. Connect the pictures to what is there. Do not change damage, hitboxes, speed, cooldowns or controls, and do not build a second version of anything.
- Look at the project first. If an animation here has no place in the game yet, or something is different from this file, make one list and ask Jeff.
- Every file is one row of frames. Elana looks right, use `flip_h` as before. Filter Nearest, no compression, no mipmaps.
- **The frames have different sizes, but Elana is in the same spot, measured from the middle of the frame.** Keep her sprite centered and do not change scale, offset or collision. Only the wall sprites are different, see below.
- Times are thousandths of a second per frame. For attacks they are only proportions: the game decides how long an attack takes.
- "Hit" is the frame where the hit is seen, counted from 0.
- Files with a name that exists already replace the old ones. Everything else from `elana_and_glint` stays.
- `head_positions.json`: the same as in `elana_and_glint`. How far her head is from its place in the idle, for every frame, looking right. One entry means the same in all frames. Add it to `bob` of her scarf and ponytail. Names are without `elana_`.

## Attacks (folder `attacks`)

| File | Frames | One frame | Times | Hit | Repeats | What |
|---|---|---|---|---|---|---|
| `elana_fist_punch_down` | 5 | 94x75 | 110, 35, 45, 50, 80 | 2 |  | replaces the old one |
| `elana_plunge_fist_start` | 2 | 94x75 | 90, 45 | - |  | fist up, then she tips over |
| `elana_plunge_fist_fall` | 4 | 94x75 | 25 | 0 | until the ground | nose dive, fist first |
| `elana_plunge_fist_land` | 4 | 94x75 | 35, 45, 60, 130 | 0 |  | fist hits the ground |
| `elana_sword_charge` | 4 | 94x67 | 60 | - | yes | charge of `elana_sword_heavy_up`, weak |
| `elana_sword_charge_more` | 2 | 94x67 | 60 | - | yes | stronger |
| `elana_sword_charge_full` | 2 | 94x67 | 60 | - | yes | fully charged |
| `elana_spear_charged_dash` | 4 | 142x59 | 30 | 0 | yes | replaces the old one, the bow goes around her now |
| `elana_claw_air_down_start` | 2 | 94x75 | 80, 40 | - |  | claw up, then swings down |
| `elana_claw_air_down_fall` | 4 | 94x75 | 25 | 0 | until the ground | she dives with the claw in her hands, bow around her |
| `elana_claw_air_down_land` | 4 | 94x75 | 35, 45, 60, 130 | 0 |  | hits the ground |
| `elana_sword_air_attack` | 8 | 46x27 | 55, 45, 24, 30, 40, 45, 50, 50 | 3 |  | normal attack while she is in the air |
| `elana_spear_air_attack` | 6 | 46x27 | 60, 50, 26, 40, 45, 60 | 3 |  | normal attack while she is in the air |
| `elana_hammer_air_attack` | 7 | 46x27 | 90, 130, 32, 45, 80, 90, 90 | 3 |  | normal attack while she is in the air, one swing |
| `elana_claw_air_attack` | 6 | 46x27 | 50, 45, 26, 35, 45, 60 | 2 |  | normal attack while she is in the air |
| `elana_hammer_spin_charge` | 4 | 94x75 | 60 | - | yes | replaces the old one. charge of `elana_hammer_spin`, weak |
| `elana_hammer_spin_charge_more` | 2 | 94x75 | 60 | - | yes | stronger |
| `elana_hammer_spin_charge_full` | 2 | 94x75 | 60 | - | yes | fully charged |
| `elana_claw_charge_spin_slow` | 8 | 94x75 | 40 | - | yes | she swings the claw around on a short chain, one round |
| `elana_claw_charge_spin_fast` | 8 | 94x75 | 25 | - | yes | faster, longer trail |
| `elana_claw_charge_spin_full` | 8 | 94x75 | 17 | - | yes | fully charged, the trail is a ring |
| `elana_claw_shoot` | 2 | 94x75 | 45, 100 | 0 | hold the last | she throws the claw, then holds the chain |
| `claw_projectile_flying` | 4 | 48x21 | 30 | - | yes | only the claw on its way, looking right. the chain is fixed at x 14, y 10 of a frame |
| `elana_claw_pulled_by_chain` | 4 | 78x59 | 35 | - | yes | she flies along the chain |
| `elana_claw_arrive_cut` | 3 | 94x75 | 50, 60, 140 | 0 |  | she is there, the claw is back on her hand and cuts |

- **Charges:** weak, more, full. Use them where the game has these steps. If a charge has only one step, play them one after the other over the charging time and stay on `full`.
- **Sword:** after the charge start `elana_sword_heavy_up` at its frame 2. The first two are the old wind-up.
- **Fist uppercut, no new sprites:** in `elana_fist_uppercut_start` and `_rise` she should **lift off the ground a bit**, about 18 art pixels in 0.2 seconds, then come down with the normal fall. If she already goes up in the game, leave it.
- **Chain claw charged attack:** use the chain the game already draws. If it needs a point to start from, counted from the middle of her frame, looking right: in `elana_claw_shoot` her hand is at x 3, y 2, in `elana_claw_pulled_by_chain` at x 4, y 3. Turn `claw_projectile_flying` into the direction it flies.
- **Air attacks:** the same attack as on the ground, same length and same hit. Only the legs are different. Choose by `is_on_floor()` when the attack starts.

## Movement (folder `movement`)

| File | Frames | One frame | Times | Hit | Repeats | What |
|---|---|---|---|---|---|---|
| `elana_jump` | 2 | 78x59 | 60, 100 | - | hold the last | she goes up |
| `elana_fall_start` | 1 | 78x59 | 70 | - |  | top of the jump, once |
| `elana_fall` | 2 | 78x59 | 80 | - | yes | she falls |
| `elana_jump_sword` | 2 | 78x59 | 60, 100 | - | hold the last | she goes up |
| `elana_fall_sword_start` | 1 | 78x59 | 70 | - |  | top of the jump, once |
| `elana_fall_sword` | 2 | 78x59 | 80 | - | yes | she falls |
| `elana_jump_spear` | 2 | 78x59 | 60, 100 | - | hold the last | she goes up |
| `elana_fall_spear_start` | 3 | 78x59 | 50 | - |  | the spear turns upright, once |
| `elana_fall_spear` | 2 | 78x59 | 80 | - | yes | she falls |
| `elana_jump_hammer` | 2 | 78x59 | 60, 100 | - | hold the last | she goes up |
| `elana_fall_hammer_start` | 1 | 78x59 | 70 | - |  | top of the jump, once |
| `elana_fall_hammer` | 2 | 78x59 | 80 | - | yes | she falls |
| `elana_jump_claw` | 2 | 78x59 | 60, 100 | - | hold the last | she goes up |
| `elana_fall_claw_start` | 1 | 78x59 | 70 | - |  | top of the jump, once |
| `elana_fall_claw` | 2 | 78x59 | 80 | - | yes | she falls |
| `elana_air_dash_sword` | 6 | 78x59 | 33, 33, 33, 83, 83, 70 | - | see below | air dash, no attack |
| `elana_air_dash_spear` | 6 | 78x59 | 33, 33, 33, 83, 83, 70 | - | see below | air dash, no attack |
| `elana_air_dash_hammer` | 6 | 78x59 | 33, 33, 33, 83, 83, 70 | - | see below | air dash, no attack |
| `elana_air_dash_claw` | 6 | 78x59 | 33, 33, 33, 83, 83, 70 | - | see below | air dash, no attack |
| `elana_wall_grab_sword` | 3 | 78x59 | 60, 90, 350 | - | hold the last | holds on to the wall, weapon on her back |
| `elana_wall_slide_sword` | 4 | 78x59 | 71 | - | yes | slides down, weapon on her back |
| `elana_wall_jump_sword` | 3 | 78x59 | 60, 80, 100 | - | hold the last | jumps off, weapon on her back |
| `elana_wall_grab_spear` | 3 | 78x59 | 60, 90, 350 | - | hold the last | holds on to the wall, weapon on her back |
| `elana_wall_slide_spear` | 4 | 78x59 | 71 | - | yes | slides down, weapon on her back |
| `elana_wall_jump_spear` | 3 | 78x59 | 60, 80, 100 | - | hold the last | jumps off, weapon on her back |
| `elana_wall_grab_hammer` | 3 | 78x59 | 60, 90, 350 | - | hold the last | holds on to the wall, weapon on her back |
| `elana_wall_slide_hammer` | 4 | 78x59 | 71 | - | yes | slides down, weapon on her back |
| `elana_wall_jump_hammer` | 3 | 78x59 | 60, 80, 100 | - | hold the last | jumps off, weapon on her back |
| `elana_wall_grab_claw` | 3 | 78x59 | 60, 90, 350 | - | hold the last | holds on to the wall, claw at her waist |
| `elana_wall_slide_claw` | 4 | 78x59 | 71 | - | yes | slides down, claw at her waist |
| `elana_wall_jump_claw` | 3 | 78x59 | 60, 80, 100 | - | hold the last | jumps off, claw at her waist |

- **Jump and fall:** `jump` while she goes up, then `fall_..._start` once, then `fall` until she lands. They replace the one still jump picture. Double jump: start `jump` again. Her legs do not walk in the air.
- **Air dash with a weapon:** frames 0, 1, 2 once, then repeat 3 and 4 until the dash ends, then 5. Like the dash without a weapon. Do not make the dash longer. The ghost trail stays. The dash **attacks** keep their own pictures.
- **Wall:** these replace `wall_grab`, `wall_slide` and `wall_jump` while she has that weapon. Without a weapon the old ones stay. Same rules as before: the wall is on her right and its edge is exactly in the **middle of the frame**, `flip_h` changes in the moment she jumps off.

## Check at the end

1. Every attack to the left and to the right: she does not jump to the side between two animations.
2. Jump, fall, land, and attack in the air with every weapon.
3. Wall with every weapon, on both sides.
4. Scarf and hair stay on her.
