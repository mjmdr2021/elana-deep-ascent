# Hollowscale shell

1. Put this whole `hollowscale` folder in your Godot project at `res://assets/hollowscale/`.
2. Paste this into Claude Code:

> Read res://assets/hollowscale/README.md and replace the look of the Hollowscale buff as it describes.

Everything below is for Claude Code.

---

## Task

The Hollowscale buff already works: it blocks one hit of any size, then goes on cooldown, then comes back. Right now it shows as a yellow outline around Elana. **Replace only that yellow outline** with this finished effect.

- Do not change the blocking, the cooldown time, the damage code or any other buff.
- Do not redraw Elana or change her sprites.
- If the yellow outline shader is also used for something else, keep it there. Only stop using it for Hollowscale.

**Look at the project first.** Find where the buff becomes ready, where it blocks a hit and where the outline is turned on. Tell me in a few lines how you will connect it before you start.

`preview.gif` shows it alone, taking a hit, and with each herb. It is only for comparing. In the game the shell comes back when the real cooldown ends, not as fast as in the gif.

## Files

| File | What it is |
|---|---|
| `hollowscale.gd` | The node to add to Elana, class name `HollowscaleShell` |
| `hollowscale.gdshader` | Draws the line. The script uses it by itself |

## Setup

1. In Elana's scene, add a Node2D named `Hollowscale` with `hollowscale.gd`.
2. Put it as a child of the same parent as her sprite, in this order from top to bottom:
   - `HerbAura` (if it is in the project)
   - `Hollowscale`
   - Elana's sprite
   - weapon
3. Set `body` to her sprite. It can be a Sprite2D or an AnimatedSprite2D.

The line is made from the frame that is showing, so it follows every animation, flip, position, scale and rotation. The script adds one more node by itself for the pieces that fly off. Do not add it by hand.

If the line cannot be seen, check `z_index`: it must be above the cave walls and not above Elana.

If Elana is made of several sprites instead of one, stop and tell me.

## Connecting it

```gdscript
shell.show_shell()        # the buff is ready: it grows from her feet up
shell.break_shell()       # it just blocked a hit: flash, then pieces
shell.hide_shell()        # the buff is removed: it disappears without pieces
shell.show_shell(true)    # shows it at once, without growing
```

- Call `show_shell()` when the cooldown ends, not before. When the line is visible, she is protected.
- Call `break_shell()` only when it really blocks a hit.
- After loading a save, respawning or changing rooms, set it to match the buff: `show_shell(true)` if it is ready, `hide_shell()` if it is on cooldown or she does not have it.
- The shimmer runs by itself.

## Changing the look

| What | Where | Now |
|---|---|---|
| Seconds between shimmers | `shimmer_every` in the inspector | 3 |
| Speed of growing back | `GROW_TIME` in `hollowscale.gd` | 0.45 |
| Color of the line | `light` in the shader | teal, same as the Hollowscale icon |
| Color of the shimmer | `shine` in the shader | almost white |
| Thickness, 1 or 2 pixels | `thick` in the shader | 1 |

Do not change these unless I ask.

## Check before you finish

1. Idle, walk, jump, attack, and turn left and right. The line must touch her all around in every pose.
2. Take a hit with the shell on: no damage, it flashes and breaks. Take another hit during the cooldown: normal damage, no shell.
3. Wait for the cooldown: it grows back, then shimmers every 3 seconds.
4. Use a herb while the shell is on. The herb aura must show outside the line.
5. Die and respawn, change rooms and load a save, both when it is ready and during the cooldown.
6. The old yellow outline must not show anymore.
7. Run with no errors, then tell me what you could not connect.
