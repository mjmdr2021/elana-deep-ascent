# Ant Queen: look and animations

This is **art plus the code that plays it**. It is not a new boss. The game's own Ant Queen script keeps its brain: egg timer, 250 px and 120 px ranges, 10 egg limit, armor HP, regen, reinforcements at 50% and 25%, death reward. Only the placeholder look (and the yellow tint) is replaced. Her eggs get a new look too: they grow, hatch and break.

If an older version of this folder is already in the project, replace the files with the same names, keep what is already connected, and do only the steps that are new (step 4 is all new).

**Rules for this job**
- Read the game's Ant Queen script, its scene and the `ant_egg` first. Then tell Jeff in a few lines how you will connect it.
- Only add and connect. Do not change numbers (damage, HP, timers, ranges), except what is under "Ask Jeff".
- If something in the project is different from what this file expects, ask before you change it.
- Do the steps in order, and let Jeff test after each one.
- Do not add poses, effects or animations that are not in here.

Put this folder at `res://assets/ant_queen/`. If it goes somewhere else, change `DIR` in `ant_queen_art.gd` and `ant_egg_art.gd`. Texture filter Nearest, no mipmaps. 1 art pixel = 1 game pixel.

## Files

| File | What |
|---|---|
| `ant_queen_art.gd` | `AntQueenArt`, a Sprite2D. **The one node to use** |
| `ant_queen_fx.gd` | `AntQueenFx`, a Node2D. Gold pieces and sparks, all math |
| `queen_idle.png`, `queen_lay.png`, `queen_hit.png`, `queen_death.png` | normal |
| `queen_idle_flutter.png`, `queen_idle_flutter_armor.png` | her old wings flutter. The script plays them by itself now and then |
| `queen_harden.png`, `queen_armor_break.png` | the change to gold and back |
| `queen_idle_armor.png`, `queen_lay_armor.png`, `queen_hit_armor.png` | while the armor is up |
| `ant_egg_art.gd` | `AntEggArt`, a Sprite2D. The look of one egg |
| `ant_egg_goo.gd`, `ant_egg_goo.gdshader` | the gooey splash, all math. The egg makes it by itself |
| `egg_grow.png`, `egg_hatch.png`, `egg_broken.png` | the egg. Cells of 64x56 |

Every frame of the queen is 212x120, 6 in a row. The times are in `TIMES` in the script. You do not need an AnimatedSprite2D.

## Step 1: put her in

1. In the queen's scene, add a Sprite2D with `ant_queen_art.gd` and next to it a Node2D with `ant_queen_fx.gd`. Put the second one in the `fx` slot of the first. The fx must be drawn in front of her.
2. Place: the picture's top left corner is the node's position. **The floor is at y = 116 in the picture.** She looks to the left. For looking right use `scale.x = -1` on the Sprite2D.
3. Hide the placeholder, and take out the yellow tint for Harden. She idles by herself.
4. Hitbox: see "Ask Jeff".

## Step 2: connect it

| Call | When |
|---|---|
| `art.lay()` | every time she lays an egg. See step 3 |
| `art.harden()` | she gets her armor |
| `art.break_armor()` | the armor HP reaches 0 |
| `art.hit(where)` | every hit, with and without armor. The script knows which one to show |
| `art.die()` | she dies |
| `art.reset(with_armor)` | she starts again, for example after the player respawns |

Signals: `egg_out(where)`, `hardened`, `armor_broken`, `died`.

- The game's armor counts from the moment it is granted. Do not wait for `hardened`.
- If a new Harden comes while the old armor is still up, nothing plays. That is right.
- `hit()` never stops the laying. A harden waits until the egg is out (about 1 second), then plays.
- If the armor breaks while the harden still waits for the egg, call `break_armor()` like always. Then she does not turn gold at all.
- Regen is not a hit. Only call `hit()` for real hits.
- The stunned or knocked back look is not needed, she is immune.

**`where` is the place of the hit in the world**, for the sparks on her armor. Take the real place: the point of her hurtbox that is closest to the middle of the weapon's hitbox, or the projectile's position. Do not use her own position or Elana's. If there is no place, leave it out: she still reacts, without sparks.

## Step 3: the egg

The egg comes out of her rear at the end of the laying. The game now makes the egg at once on the ground. Change only the moment and the way there:

1. The timer fires and all of the game's checks are fine: choose the spot like before, remember it, call `art.lay()`.
2. On `egg_out(where)`: make the `ant_egg` at `where + Vector2(0, 5)` (its position is its foot, see step 4) and let it fly in an arc to the spot, about 0.55 seconds:
```gdscript
# t goes from 0 to 1
egg.global_position = from.lerp(to, t) + Vector2(0, -46.0 * 4.0 * t * (1.0 - t))
```
3. While it flies it is drawn in front of her, it cannot hatch and its hatch timer does not count. When it lands it works like before.

`egg_out` comes exactly once for every `lay()` that plays, also when the armor breaks in the middle. It does not come if she dies. If `lay()` is called while she hardens, it plays after that. An egg that is still on its way counts for the 10 egg limit.

## Step 4: how the ants are born

Put a Sprite2D with `ant_egg_art.gd` into the `ant_egg` scene and hide its old picture. The art's position is **the middle of the egg's foot, on the floor**.

| When | Call |
|---|---|
| the egg flies | nothing, it shows the small egg |
| it touches the floor | `land()` |
| every frame while the hatch timer runs | `grow(part)`, part = time that is over / hatch time (now 10 s), 0 to 1 |
| the timer is over **and** the game's own checks are fine (Elana within 120 px) | `hatch()` instead of making the monster at once |
| its HP reach 0 | `break_egg()` |

**What the player sees**
1. **It grows** in 6 steps, from 12x10 to 26x31. From the third size on, a curled up ant shows inside.
2. **Timer over but Elana is far away:** it stays at full size and beats. That is right. It hatches when she comes close.
3. **`hatch()`:** it shakes and tears for about 0.4 seconds, then it bursts and sends `born(where)`. This is the moment to make the ant.
4. **The ant hops out:** make it at `where`, in front of the shell, and let it hop to the side Elana is on: 17 px sideways, about 16 px high, 0.4 seconds. If there is a wall on that side, use the other side. While it hops it does not attack and does not hurt by touch. When it lands, its normal AI starts.
5. **The empty shell** sinks, fades after `shell_stays` seconds, and sends `gone`. Free the egg then, not earlier.

**Rules**
- `born` comes once, and only after `hatch()`. Never make an ant from `gone` or from `break_egg()`.
- The egg can still be destroyed while it shakes. Then no ant comes out. After `born` it can not be destroyed any more: turn off its hitbox at `born` and at `break_egg()`.
- A broken egg and an empty shell do not count for the 10 egg limit any more. Whether the ants count for a limit stays like it is now.
- If the queen dies, call `break_egg()` on her eggs instead of removing them at once, and free them on `gone`.
- Keep the egg's HP, the timers and the ranges.
- The goo falls on a flat floor at the height of the egg's foot. It is only a picture, without collision.

## Step 5: death

`art.die()`: she cries out, the glow of the eggs goes out, the belly gets flat. About 1.6 seconds. The last picture stays. Give the reward and stop her timers when the game does it now. Turn off her collision at once. If the game removes her after death, wait for `died`, then ask Jeff if the body should stay.

## Ask Jeff

1. **Hitbox.** It is 128x64 now, but she is bigger. Boxes that fit, in the picture's pixels: belly x 58 to 198, y 33 to 116 (140x83), head x 2 to 42, y 84 to 116 (40x32). Bigger boxes make her easier to hit. With the old box some sparks show inside her body. The spikes of the armor do not need a hitbox.
2. **What comes out of the eggs.** The new egg shows an ant inside, and Jeff wants ants to be born from it. Look at what `ant_egg` makes now. If it already makes an ant, keep that one. If it makes a Swarmer (the small snake), tell Jeff, and ask which ant scene to use and if it should always be that ant. Do not change it before he answers.
3. **The egg's hitbox.** `size()` on the egg gives how big it is right now, with the foot in the middle. Ask him if the hitbox should grow with the egg, or stay like it is.

## Test

- Idle: she breathes, the eggs glow softly, and now and then her old wings flutter.
- An egg, without and with armor. It flies from her rear to its spot.
- Hit her on the head, the belly and the back, without and with armor. The sparks are where the weapon hits.
- An egg from start to end: it lands, grows to full size, shakes, bursts, one ant hops out, the shell fades.
- Stay far away until the timer is over: the egg waits at full size. Come close: it hatches.
- Break a small egg, a big egg, and one that already shakes: goo, and no ant.
- Kill her while eggs lie around: they all break, no ants.
- Harden while she lays: the egg comes first.
- Break the armor while she lays: the egg still comes, only once.
- Kill her while she lays: no egg comes out any more.
- Die and come back: she starts new, in the right look.
- Both directions, if the room has her looking right.
