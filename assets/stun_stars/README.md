# Stun stars

1. Put this whole `stun_stars` folder in your Godot project at `res://assets/stun_stars/`.
2. Paste this into Claude Code:

> Read res://assets/stun_stars/README.md and replace my stun effect as it describes.

Everything below is for Claude Code.

---

## Task

Stunned enemies now show 3 big yellow stars in a row. Replace them with `stun_stars.gd`: small stars with trails that circle above the head. The script draws everything, so there is no image to import.

`preview.gif` shows the look. It is only for comparing.

**Look at the project first.** Keep the stun itself: when it starts, how long it lasts and what it stops the enemy from doing. Change only the effect. Remove the old star images and code after the new effect works.

## Setup

1. Add a Node2D with `stun_stars.gd` to the enemy. If enemies share a base scene or script, add it there once.
2. Set `sprite` to the enemy's Sprite2D or AnimatedSprite2D.
3. Keep it below the sprite in the scene tree, so it is drawn on top.

```gdscript
stars.start(stun_seconds)
stars.stop()
```

- `start` hides the stars by itself when the time is over. If the enemy is stunned again, call `start` again.
- Call `stop` when the stun ends early or the enemy dies.
- If the stun has no known length, call `start(9999.0)` and `stop()` when it ends.

The script finds the top of the head and the size of the enemy, and follows its position, scale and turning. The stars ignore the light, so they can be seen in the dark.

## For enemies whose head is not the highest point

Set these on that enemy, for example on a long boss:

- `move`: how far to move the stars, in pixels of the enemy's art. It turns with the enemy.
- `width`: half the width of the circle. 0 means by itself.

Try every enemy and set these where the stars are not above the head.

## Other settings

- `gap`: space between the head and the stars.
- `turn_time`: seconds for one circle. Higher is slower.
- `count_down`: off. If I ask for it, turn it on and a star goes out as the stun runs down: 3, 2, 1.

## Damage numbers

The number now sits on the enemy's head, where the stars are. While an enemy is stunned, start its damage numbers above the stars, about 16 art pixels higher. Change nothing else about them.

## Check before you finish

1. Stun a small, a flying and a big enemy, facing left and right.
2. Hit a stunned enemy and check that the number can be read.
3. Stun it again before the first stun ends, and kill it while stunned.
4. Run with no errors, then tell me which enemies needed `move` or `width`.
