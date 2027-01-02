# Elana: new air dash

This replaces the air dash of `res://assets/elana_new/`. **Do the readme of `elana_new` first.** If that folder is not in the project, stop and tell Jeff.

Everything below is for Claude Code. This only changes how the air dash without a weapon looks. Dash speed, distance, cooldown and controls stay as they are. Nothing else of Elana changes.

---

1. Replace `res://assets/elana_new/sprites/elana_dash.png` with the `elana_dash.png` from this folder. It now has **6 frames** instead of 4. Each is 46x27, in the same place as before.

2. Change the dash animation to the new frames:

| Frame | What | How long |
|---|---|---|
| 0 | kicks off | 1/30 second |
| 1 | big smear, she is stretched long | 1/30 second |
| 2 | small smear | 1/30 second |
| 3, 4 | the dash pose | repeat, 12 per second, until the dash ends |
| 5 | straightens up | about 0.07 second, when the dash ends |

If the dash is very short, play 0, 1, 2 and then 3. Do not skip the smears and do not make the dash longer.

3. In `scarf.tscn` and `ponytail.tscn` of `elana_new`, change the dash entry in `bob`. The key may have been renamed to the animation name of the project:

```
"dash": [Vector2(3, 0), Vector2(9, 4), Vector2(6, 4), Vector2(3, 4), Vector2(3, 4), Vector2(3, 0)]
```

If the project sets `shift` by hand for a Sprite2D, use the same values there.

4. The ghost trail stays as it is. With a weapon nothing changes: she keeps her normal sprite with the ghost trail.

## Check before you finish

1. Air dash to the left and to the right: kick off, smear, pose, and then her normal sprite again. She does not jump to the side at the end.
2. The scarf and hair stay attached in every frame.
3. The dash is as long and as fast as before.
4. Dash and get hit in the middle, and dash into a wall: she does not stay in the dash pose.
5. Air dash with a weapon looks the same as before.

`preview.gif` is only for comparing.
