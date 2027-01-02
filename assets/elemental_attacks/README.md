# Elana's elemental attacks: new pictures

New pictures for Fireball, Fire Blast, Frost Bolt, Ice Wall, Elec Bolt and Storm, in the colors of her herb auras. `preview.gif` shows how they look in action. It is only for comparing.

**Rules for this job**
- Look first at `elana.gd`, `elemental_projectile.gd`, the projectile and ice wall scenes, and where the old pictures are used. Then tell Jeff in a few lines what you will change.
- **Only the look changes.** Damage, cooldowns, speed, range, knockback, collision sizes, chaining, herb drain and controls stay like they are.
- If something is different from what this file says, ask before you change it.
- Do not add other effects. Keep the old picture files until Jeff says they can go.

Put the folder at `res://assets/elemental_attacks/`. Texture filter Nearest, no mipmaps, no compression.

## Files

Every png is one row of frames. `element_art.gd` cuts them and knows the times:

```gdscript
ElementArt.setup($AnimatedSprite2D, "fireball")                  # a sprite that stays and repeats
ElementArt.once(get_parent(), global_position, "fireball_hit")   # plays one time, then removes itself
```

It also sets the sprite's `offset`, so the node's position is the spot named here:

| File | Frames | Size | Time | Position of the node |
|---|---|---|---|---|
| `fireball` | 6, repeats | 38x12 | 45 ms each | the hot head |
| `fireball_trail` | 5 | 12x12 | 0.35 s | middle |
| `fireball_hit` | 11 | 48x48 | 0.72 s | point of impact |
| `fire_blast` | 14 | 120x80 | 0.91 s | the **floor** under Elana's feet |
| `frost_orb` | 10, repeats | 45x45 | 80 ms each | middle |
| `frost_trail_a`, `frost_trail_b` | 9 | 22x22 | 0.81 s | middle |
| `ice_wall_form` | 10 | 40x48 | 0.45 s | the floor, middle of the wall |
| `ice_wall` | 16, repeats | 40x48 | 90 ms each | the floor, middle of the wall |
| `elec_bolt` | 4 pieces | 24x16 | 50 ms | see step 5 |
| `small_explosion` | 11 | 72x48 | 0.72 s | the floor |
| `enemy_shot` | 4, repeats | 24x10 | 60 ms each | the head |

Fog and smoke have see-through pixels. That is right, do not change them to solid.

## Steps

### 1. Fireball
- Use `fireball` instead of `fire_ball.png`, `fire_ball2.png`, `fire_ball3.png`. It looks to the right, so turn it to the flying direction. **Do not spin it.** If the code spins it, turn that off for fire.
- **Trail:** still one every 0.05 s, but use `ElementArt.once(..., "fireball_trail")` about 18 px behind the head, moved 1 px up, down or not at all by turns. It burns down by itself, so remove the old fade. Do not turn it. It must not move with the fireball.
- **Hit:** `ElementArt.once(..., "fireball_hit")` where it hits, in front of the enemies. It replaces the old round glow picture.

### 2. Fire Blast
- When the blast happens: `ElementArt.once(..., "fire_blast", z)` at Elana's feet, instead of `F0` to `F7` and the old round glow picture.
- **It is drawn in front of Elana, her aura and the enemies.** The fire covers her at first, then it opens from the middle and she is seen again. Pick a z index that does this.
- It stays where it was cast. It does not follow her.
- Damage, knockback, the 40 px radius and the camera shake happen at the start, like now. Do not wait for the animation.

### 3. Frost Bolt
- Use `frost_orb` instead of the 3 `frost_...` pictures. **Turn off the spinning** (1.2 rad/s) and do not turn it to the flying direction. The light must always come from the upper left.
- If the brightness of the picture pulses in code, turn that off too. The fog already moves.
- **New trail:** every 0.075 s put one `frost_trail_a` or `frost_trail_b` (by turns) 4 px behind the middle of the orb, moved up or down by -2, 2, 0, 3, -3 px in this order. Draw them behind the orb. They stay in place and must not be removed when the orb ends.

### 4. Ice Wall
- When the wall is made, play `ice_wall_form` once, then `ice_wall` until the wall is gone.
- **It blocks from the first moment, like now**, also while the ice still grows. The collision stays 12x32. The picture is a bit bigger because of the fog and the ice dust.
- The picture stands on the floor, in the middle of the collision box.
- The white flash when it is hit stays.
- It has no breaking animation. It disappears like now.

### 5. Elec Bolt, Storm and Glint's Chain
- Use `elec_bolt` in `_draw_elec_bolt()` instead of `electric_bolt1-3.png`. The size is still 24x16 per piece, and every piece starts and ends in the middle of its side, so they join without a gap. There are **4** pieces now, not 3.
- For the piece number `j` in the line use frame `(n + j * 3) % 4`, and raise `n` by 1 every 50 ms while the bolt is seen.
- Still tiled at real size, never stretched, and the last piece is cut.
- Storm and Glint's Chain use the same function, so they change too. Check both.

### 6. Lights, if there are any
If an attack has a `PointLight2D`, keep it and only change its color: fire `e45c18`, frost `6fb4ee`, elec `ffd93c`.

### 7. Two more pictures: ask Jeff
- `enemy_shot` is the new look of `enemy_projectile_v1.png`. Search where that is used and replace it there. It is bone colored on purpose.
- `small_explosion` is the new look of `explosion1.png` to `explosion6.png` (57x34, flat at the bottom). Search where they are used and **tell Jeff before you replace them**. If nothing uses them, leave `small_explosion` in the folder.

## Test

- Fireball in all directions, also to the left and straight up: the head is in front, the trail stays behind.
- Fire Blast: enemies are hit and pushed at the same moment as before. Elana is covered, then seen again from the middle.
- Frost Bolt: the orb does not turn, still hits every 0.2 s, still ends after 100 px, and the trail melts away after it.
- Ice Wall on both sides of her: it grows out of the floor and does not float. An enemy cannot walk through it while it grows. Let it run for 30 s.
- Elec Bolt near, far and with chains: no gaps, no stretching. Storm and Glint's Chain too.
- Use each attack 20 times quickly: no pictures stay behind on the screen.
