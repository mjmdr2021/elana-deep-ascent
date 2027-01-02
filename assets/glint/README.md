# Glint: new look, idle animations and the change into a weapon

Put this whole `glint` folder in the project at `res://assets/glint/`. Then type in Claude Code: `read the readme in assets/glint and do it`

Everything below is for Claude Code.

---

## Rules

- **Look at the project first.** Find how Glint is shown, how he becomes a weapon and back, how the weapon timer works, and how scouting (X) works.
- This only changes how things look. Do not change the weapons, how long a weapon lasts, the ore or herb rules, scouting itself, the controls or the camera.
- Everything here is finished and tested in Godot 4.3. Connect it, do not redraw or rewrite it. Keep the filter on Nearest.
- If something in the project works differently from what this file expects, ask Jeff before changing it.

## 1. Glint's new look

`glint_sprite.tscn` replaces his old sprite. His head is 12x12, the same size as before. The frames are 20x20 because there is room for his ears and for puffing up. The head is in the middle of the frame, so put the scene where his old sprite was.

- He faces right. For left use `flip_h`, as before.
- If the old sprite was scaled, scale this one the same way.
- `float_pixels`: he floats up and down by 1 pixel. If the game already moves him up and down, set it to 0.
- If he had other animations (flying, hurt and so on), show him with `breathe` there and tell Jeff which ones they were.

He plays the idle animations by himself: he breathes and blinks, and every 5 to 10 seconds he flicks his ears, tilts his head, puffs up, or boops a speck of dust. Two things to connect:

- `busy = true` while he is scouting or doing anything else, `false` when he is just following Elana.
- `still_time`: how many seconds Elana has been standing still. Set it every frame, 0 when she moves. After 25 seconds he falls asleep, and he jumps awake when she moves.

## 2. His light and herb colors

Skip this if `res://assets/glint_light/` is not in the project.

1. Replace `res://assets/glint_light/glint_color.gdshader` with the `glint_color.gdshader` from this folder. The old one was made for his old sprite. With the new one his eyes stay dark and his cheeks stay pink in every herb color.
2. Make `GlintLight` a child of `GlintSprite`, and set its `body` to `GlintSprite`. Then his light goes off together with him.

## 3. The change into a weapon

Add one `glint_transform.tscn` to the level or to Elana. It is all math, there are no frames. Set in it:

- `elana_sprites`: every Sprite2D or AnimatedSprite2D that shows Elana and her weapon. It copies the frame they show, so it works with every weapon and pose.
- `glint_sprite`: the `GlintSprite`.
- `elana_middle`: from Elana's origin to her chest, in art pixels. (0, -11) is right if her origin is at her feet.
- `pixel_size`: 1 if the sprites are not scaled, 3 if they are scaled by 3.

What it looks like: Glint turns into a ball of light and flies into Elana. She glows, and when the glow fades she is holding the weapon. The other way round, she glows, the weapon is gone, and the light flies out and becomes Glint.

```gdscript
# to a weapon. from = where Glint is right now
glint_transform.to_weapon(elana, glint.global_position, func(): _show_weapon())

# back to Glint
glint_transform.to_glint(elana, glint, func(): _hide_weapon())

# from one weapon to another: only the glow
glint_transform.swap_weapon(elana, func(): _show_other_weapon())
```

- **The function you pass is where her sprite changes.** Move the code that changes how she looks into it. It is called exactly once, while the glow covers her.
- **The rest of the game does not wait.** Start and stop the weapon, its timer and the controls at the same moment as now.
- `hurry()`: call it when she attacks before the glow is done. Her sprite changes at once.
- `cancel()`: call it when she dies, respawns, changes rooms or a save is loaded. After a respawn or load, set `glint_sprite.visible` to match: hidden if she has a weapon, visible if not.
- `color`: set it to Glint's color of the moment. Teal `43dbee`, or with a herb the `line` color of that herb in `GlintLight.HERBS`.
- The transform hides `GlintSprite` when he becomes light and shows him again when he arrives. Remove any code that shows or hides him at those moments, so that he is not visible twice.

Use it everywhere Glint changes: when an ore gives her a weapon, when she changes to another weapon, and when the weapon runs out.

## 4. Scouting with X

**X while she has a weapon:** call `to_glint`. The weapon turns to light and becomes Glint, and scouting starts from there. He can be moved right away, the light flies to wherever he is.

**X again to go back to Elana:**

- **The weapon still has time left:** call `to_weapon` with the spot where Glint is at the moment X is pressed. The light flies from that spot to Elana, also through walls, and she has the weapon again. She may move, the light follows her. It never takes longer than 0.6 seconds.
- **No time left:** he comes back as he does now, without the animation.

Read his position **before** the game moves him back to Elana:

```gdscript
var from: Vector2 = glint.global_position
# ...the code that ends scouting...
if weapon_time_left > 0.0:
	glint_transform.to_weapon(elana, from, func(): _show_weapon())
```

The camera goes back to Elana as it does now.

**The weapon timer:** leave it as it is, whether it stops during scouting or keeps running. If X with a weapon does nothing in the project now, or ends the weapon for good, ask Jeff whether the timer should stop or keep running while he scouts. Then keep the weapon type and the time left, so that she gets the same weapon back.

If the weapon runs out while he is scouting, nothing is shown. He just stays Glint.

If scouting ends in another way, like Elana getting hit, do the same as for X.

## Check before you finish

1. Glint has the right size and place, and faces the right way on both sides.
2. Stand still for 30 seconds: he does his little animations, then falls asleep. Walk: he wakes up.
3. Use an ore of each weapon. Glint becomes light, Elana glows, the weapon is there. It works facing left and right, on the ground and in the air.
4. Attack right after using the ore: the attack is not delayed.
5. Let the weapon run out: the light flies out and becomes Glint. There is never a second Glint, and never none.
6. With a weapon, press X, fly far away, press X: the light starts at that spot and Elana has the same weapon back.
7. Do it again, but wait until the weapon has no time left: he comes back as he does without a weapon.
8. Press X many times quickly. Nothing gets stuck.
9. Eat each herb: his color, his light and the change have the same color, and his eyes stay dark.
10. Die and load a save with a weapon and without one.
11. Run with no errors. Then tell Jeff what you connected and what you could not.

`preview.gif` shows the change, then scouting and coming back. It is only for comparing.
