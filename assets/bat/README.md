# Bat

A small bat that sleeps on the ceiling, dashes at Elana when she comes close, bites her, and goes back to sleep.

Everything below is for Claude Code.

---

## Rules

- **Look at the project first.** Find how the other monsters are built: health, taking damage, drops, collision layers, groups, spawning, saving.
- The art and `bat.gd` are finished and tested in Godot 4.3. Connect them, do not redraw or rewrite them. Keep the filter on Nearest.
- Only add the bat. Do not change Elana, her attacks or the other monsters.
- If the project has a base class or shared scene for monsters, the bat must use the project's health, damage and drops from there. Keep the states and the movement of `bat.gd`. If that does not fit together, ask Jeff before changing either.

## What is in the folder

| File | Use |
|---|---|
| `bat.tscn` | the bat, ready to place in a room |
| `bat.gd` | everything it does |
| `bat_frames.tres` | all its animations |
| `bite_effect.tscn` | two fangs that show on Elana when she is bitten. `bat.gd` makes and removes it by itself |

Every frame is 32x24 and it faces right. `flip_h` is set by the script.

## Connect it

1. **`target`**: set it to Elana when the bat is spawned or the room is loaded.
2. **`target_middle` and `target_half`**: the middle of her body and half her size, in art pixels. (0, -11) is right if her origin is at her feet. Check it.
3. **`walls`**: the physics layers of floors and walls. Set the `collision_mask` of the bat to the same layers, and its `collision_layer` to the layer of the other monsters, so that her attacks can hit it.
4. **`pixel_size`**: 1 if the sprites are not scaled, 3 if they are scaled by 3. All distances and speeds follow it. Do not scale the bat itself.
5. **The bite:** connect the signal `bit(target)` and give Elana one hit of damage there, the same way other monsters do it. It is sent once per dash. If she cannot be hurt at that moment, she takes no damage, as with every other monster. **Only the bite hurts.** Touching a bat that is flying or sleeping does nothing.
6. **Taking damage:** use the health of the project. If it is hit while it sleeps, call `wake_up()`. When its health is 0, call `die()`. There is no hurt animation, use what the other monsters use when they are hit.
7. **`died`** is sent once. Drops belong there. The bat falls down, lies on the ground, fades and removes itself, so do not remove it earlier.

Health, damage and drops are not decided here. Ask Jeff for the numbers, or start with the weakest monster of the project and tell him.

## Place it

Put `bat.tscn` anywhere below a ceiling. When the room starts it moves up to the ceiling by itself and hangs there. That spot is its home. It needs a flat piece of ceiling and some free space below. If there is no ceiling above, it writes a warning.

Do not put bats into rooms yourself. Place one in a test room, and ask Jeff where he wants them.

## What it does

1. **Sleeps** until Elana is within `notice_range` (110) and no wall is between them.
2. **Wakes up** and flies near her.
3. When she is within `dash_range` (75) it pulls back with its mouth open for `windup_time` (0.4 s). This is the warning.
4. **Dashes** in a straight line to where she was. It does not turn, so she can dodge it.
5. If it touches her it **bites** and backs off. If it misses or hits a wall, it just goes on.
6. Waits `pause` (1.3 s), then dashes again.
7. If it has not seen her for `forget_after` (2.5 s), it **flies home and goes to sleep**. If she comes close on the way, it attacks again.

All these numbers can be changed in the inspector. Start with them as they are.

## Check before you finish

1. It hangs right at the ceiling, with its feet touching it.
2. It does not wake up when a wall is between them.
3. Elana gets damage once per bite, and none when she dodges the dash.
4. The fangs show on her body, not next to her.
5. Run away: it goes back to its spot and sleeps.
6. Hit it while it sleeps, and kill it while it sleeps, in the air and close to a wall. It always falls and lies on the ground, not in it.
7. Every weapon can hit it.
8. Run with no errors. Then tell Jeff what you connected and which numbers you chose.

`preview.gif` is only for comparing.
