# Level up effect on Elana

1. Put the `level_up` folder in `res://assets/`.
2. Paste this into Claude Code:

> Read the readme in assets/level_up and do it.

Everything below is for Claude Code.

---

## Task

Play this effect on Elana when she levels up. The script is finished and tested in Godot 4.3. **Only connect it.** Do not change the look and do not touch her sprites.

**Look at the project first**: where a level up happens, and how her sprite, flipping and feet position work. Tell me in a few lines what you will connect. **If there is already a level up effect, ask me before you replace it.**

## What it is

Gold light flows into her from all sides (0.55 seconds), she flashes, then it bursts out as a round wave with a beam of light, a ring on the floor and small stars. 1.9 seconds in all. It is all code. It follows her, copies the frame she shows, glows in the dark, and removes itself.

## Connect

```gdscript
var fx := LevelUpEffect.on(elana, elana_sprite, feet)
```

- `elana`: the node that moves. `elana_sprite`: her Sprite2D or AnimatedSprite2D.
- `feet`: the spot on the floor between her feet, seen from `elana`, while she looks right. **She is not in the middle of her frames**: in the normal 46 x 27 frames she stands 7.5 pixels left of the middle and her feet are 10.5 below it. So with a centered sprite at (0, 0) it is `Vector2(-7.5, 10.5)`, times the scale of the sprite. Check it with the real node setup.
- When her sprite uses `flip_h`, the effect mirrors `feet.x` by itself. If the project turns her by a negative scale on a parent, that works too. If her frames are shifted when she turns, use the value that fits both sides.
- `pixel_size` (last value, normally 1): how big 1 pixel of the art is inside `elana`.
- She keeps full control. Do not stop her or the game for it.
- Several levels at once: play it once.
- If the level up happens while a menu is open or the game is paused, play it when the game goes on.
- `fx.burst` fires at the bright moment, 0.55 seconds in. Good for the sound later.

If other scripts draw over her (rage, life barrier, herb aura, ghost trail), keep them as they are. Both can be on at the same time.

## Check when done

- The light ends in her chest and the ring is at her feet, looking left and right.
- It works standing, running and in the air, with every weapon.
- It is gone after 2 seconds and no nodes are left.
