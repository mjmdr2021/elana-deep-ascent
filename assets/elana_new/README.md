# Elana: new look, weapons, scarf, ponytail, dust and air dash

Put this whole `elana_new` folder in the project at `res://assets/elana_new/`. Then type in Claude Code: `read the readme in assets/elana_new and do it`

Everything below is for Claude Code.

---

## Rules

- **Look at the project first.** Find how Elana's animations are set up, how they are chosen, and how attacks, attack speed, cooldowns, hitboxes and the air dash work.
- This only changes how she looks. Do not change movement, damage, hitboxes, attack speed, cooldowns, dash speed, dash distance or controls.
- The art and the scripts are finished and tested in Godot 4.3. Connect them, do not redraw or rewrite them. Keep the filter on Nearest.
- Keep the old sprite files until Jeff says they can go.
- If something works differently from what this file expects, ask Jeff before changing it.

## 1. The sprites

Every file in `sprites` is one row of frames. **Each frame is 46x27, the same as the old files, and she stands in the same spot.** Offsets, scale and collision stay as they are. She faces right, as before.

| Animation | Frames | Replaces | Loop |
|---|---|---|---|
| `elana_idle` | 24 | `normal_idle` | yes |
| `elana_walk` | 10 | `walk_normal` | yes |
| `elana_idle_fist` | 24 | `idle_fist` | yes |
| `elana_idle_sword`, `_claw`, `_spear`, `_hammer` | 24 | the same names | yes |
| `elana_attack_fist1` | 6 | `attack_fist1`, the first punch | no |
| `elana_attack_fist2` | 6 | `attack_fist2`, the other arm | no |
| `elana_attack_sword` | 8 | `attack_sword` | no |
| `elana_attack_claw` | 6 | `attack_claw` | no |
| `elana_attack_spear` | 6 | `attack_spear` | no |
| `elana_attack_hammer` | 10 | `attack_hammer` | no |
| `elana_walk_sword`, `_claw`, `_spear`, `_hammer` | 10 | new | yes |
| `elana_jump`, and with each weapon | 1 | new | one still pose |
| `elana_dash` | 4 | new, only for the air dash without a weapon | see step 3 |

- Keep the animation names the project already uses, and put the new frames into them. Only make new names for what is new.
- Idle: 8 frames per second. Walk: keep the speed the project uses now. If the walk speed changes in the game, keep that too.
- Walking with a weapon: use `walk_` of that weapon in the same places where she walks without one.
- In the air she shows `jump`, going up and falling. Her legs do not move. If the project already has other jump or fall sprites, ask Jeff.
- If she has other sprites that are not in this table (hurt, death, wall jump, dodge roll, eating, casting), leave them and give Jeff the list.

## 2. Attacks: the game decides the speed

**There is no fixed speed for attacks.** The game has attack speed and cooldowns, and they stay exactly as they are. All frames of an attack must fit into the time that attack takes in the game at that moment:

```gdscript
# attack_time = how long this attack takes now, with her attack speed
var frames := sprite.sprite_frames.get_frame_count(anim)
var fps := sprite.sprite_frames.get_animation_speed(anim)
sprite.play(anim, frames / (fps * attack_time))
```

If the project already changes `speed_scale` for attack speed, keep using that and only make sure that the whole attack takes as long as before. Take care that it is not applied twice, and that it goes back to normal for idle and walk.

- **The damage happens at the same moment as now.** If the code waits for a frame number, that number must change, because there are more frames now. These are the frames where the hit is shown, counted from 0:

| Attack | Hit frame |
|---|---|
| `attack_fist1`, `attack_fist2` | 2 |
| `attack_sword` | 3 |
| `attack_claw` | 2 |
| `attack_spear` | 3 |
| `attack_hammer` | not changed, it has the same 10 frames with the same numbers |

- **One punch per press.** `attack_fist1` and `attack_fist2` are two attacks. Never play both for one press. Which one is used stays as it is now.
- **Hammer:** if the project splits the 10 frames into more than one swing, split the new ones at the same numbers.
- The slashes are part of the sprites, as before. If the project draws its own slash on top, ask Jeff which one to keep.

## 3. Scarf, ponytail, dust and dash trail

These are all math. The end of her scarf and her ponytail are **not** in the sprites, so without this step she has neither. Order in the scene tree, next to each other, all with the same parent:

```
ElanaFx      (a Node2D with elana_fx.gd)
Scarf        (scarf.tscn)
Ponytail     (ponytail.tscn)
her sprite   (last, so she is drawn in front)
```

Set `sprite` on the first three to her Sprite2D or AnimatedSprite2D. They read its place, scale and direction by themselves. Give them the same `light_mask` and z index as her sprite.

**`bob`** in `scarf.tscn` and `ponytail.tscn` says how far her head moves in every frame. Its keys are the file names without `elana_`. **Rename the keys to the animation names of the project**, or the scarf and hair will not follow her head. With a Sprite2D, set `shift` on both instead, every time the frame changes.

There is no wind underground, so `breeze` is 0 and they only move when she moves. Do not change that. They must also move when time is normal and she is standing on something that moves. Call `reset()` on both after a respawn or a room change.

**Dust**
- `elana_fx.jump_dust()` when she leaves the ground with a jump.
- `elana_fx.land_dust(power)` when she touches the ground. Take the falling speed just before landing: `clampf(fall_speed / jump_speed, 0.5, 1.6)`. Not when she only walks over a small edge.
- `dust_light` and `dust_dark` are the colors for the brown cave. Leave them unless Jeff asks.

**Air dash and dash attacks**
- Air dash without a weapon: `elana_dash`. Frame 0 is the start, frames 1 and 2 repeat for as long as the dash lasts (12 per second), frame 3 is the end.
- **With a weapon there is no dash pose.** She keeps the sprite she would show anyway: `jump` of that weapon in an air dash, and the attack animation in a dash attack. Only the ghost trail is added. Do not use `elana_dash` there, because her hands are empty in it.
- The ghost trail is the same for every dash and every dash attack. It copies the sprite she shows at that moment, so nothing else is needed.
- `elana_fx.start_dash()` when any dash or dash attack starts, `stop_dash()` when it ends or is interrupted.
- The dash itself stays as it is. If there is already a trail, ask Jeff which one to keep.

## 4. Things in the project that may still use the old look

- **Colors.** The weapons were green (`00cc63`) with an olive handle (`787a00`). Now they are teal like Glint. If a shader or script looks for the old colors, for example to color the weapon with a herb, it will miss them. The new ones, from dark to light: `0e3b4c 1d6f8a 1c7f9c 3199b4 3cc6da 6fe0ee 8fe6f2 b4f3fa f2feff`, and one pink gem `ff9dba`. Herbs must look the same as before on the new weapons. Tell Jeff what you found.
- **Herb aura.** If it copies her sprite, it still works. It does not need to go around the scarf.
- **Glint's change into a weapon**, only if `res://assets/glint/` is in the project. Let the scarf and hair glow with her. In `glint_transform.gd`:

```gdscript
@export var elana_swings: Array[Swing] = []      # Scarf and Ponytail

# in _process(), right after   var g := _glow()
	for s in elana_swings:
		s.glow = g
		s.glow_color = color.lerp(WHITE_HOT, 0.4 + 0.6 * g)

# in _end(), right after   kind = Kind.NONE
	for s in elana_swings:
		s.glow = 0.0
```

- **Portraits and small pictures of her** in menus are not changed by this. Tell Jeff where they are.

## Check before you finish

1. Every animation in the table, facing left and right. She does not jump to the side or sink into the ground when the animation changes.
2. The scarf and hair are attached to her in every frame, also in the spear attack, the hammer attack and the air dash.
3. Attack with each weapon at the lowest and highest attack speed. The whole animation is shown, the damage comes at the same moment as before, and the cooldown is the same.
4. Press attack once without a weapon: one punch.
5. Walk and jump with each weapon and without one. Air dash without a weapon: the dash pose. Air dash and dash attack with each weapon: her normal sprite with the ghost trail, and the weapon never disappears.
6. Stand still: the scarf hangs. Jump: her legs do not move, dust at the start and at the landing.
7. Dash and get hit in the middle: the trail stops.
8. Change rooms and respawn: the scarf does not fly across the screen.
9. Run with no errors. Then tell Jeff what you connected, what you could not, and which sprites are still in the old look.

The pictures in `preview` are only for comparing.
