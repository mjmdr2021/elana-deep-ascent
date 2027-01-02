# Glow decor, bone floor, Hollowfang's death, warning zone

1. Put the `glow_decor_bone_floor_hollowfang_death` folder into `res://assets/`.
2. Paste this into Claude Code:

> Read the readme in assets/glow_decor_bone_floor_hollowfang_death and do it.

Everything below is for Claude Code.

---

## Rules

- Look at the project first. This pack only adds looks. Damage, hitboxes, timers, loot, collisions and saving stay in the game's own code.
- Ask Jeff before you change or remove anything that is different from what is written here.
- Do the parts in order and let him test after each one.
- Art is 1x. Use the same scale as the other sprites. Texture filter: Nearest.
- Needed from earlier packs: `effects_update` (`Shatter`) for part 2, `hollowfang` with the last `hollowfang_update` for parts 3 and 4. If one is missing, do the other parts and tell Jeff.
- New global names: `GlowDecor`, `GlowBugs`, `BoneFloor`, `HollowfangDeathArt`, `DangerZone`. If a name is taken, rename the new one and tell Jeff.

## 1. Glow decor: `glow_decor/`

Small things that glow. One sheet per area: `cave` (cave and mine), `ant_infested`, `ant_colony`, `hollowfang_nest`, `magma`.

**`GlowDecor`** (`glow_decor.gd`): one thing. Pick `area` and `kind` in the inspector, it shows in the editor.

| Kinds | Put the node |
|---|---|
| `CRYSTAL_FLOOR_*`, `MUSHROOM_*` (small, medium, large) | on the floor line |
| `CRYSTAL_CEILING_*`, `HANGING_THREADS` | on the line of the ceiling |
| `CRYSTAL_WALL_*`, `WALL_FUNGUS` | on the line of the wall. `flip` for a wall on the right side |

**`GlowBugs`** (`glow_bugs.gd`): a few bugs that fly around and blink. `area`, `amount`, and `space` = where they fly around the node.

- They are only decor: no collision. Put them behind Elana and the monsters, in front of the back wall.
- The glow is a soft additive picture, so there can be many of them. Leave `room_light` off. Only if a room is really dark (`CanvasModulate`), turn it on for two or three big ones per room, because Godot can only put a limited number of lights on one thing.
- If the glow can be seen on the black rock outside the room, put the decor before the tile layer in the scene tree.
- Place some in the rooms that already exist: about 3 to 6 per screen, uneven, more in corners and near secrets, none where they hide a monster, an item or a hazard. Use the colors of the area the room belongs to. Do one room of each area first and show Jeff before you do the rest.

## 2. Breakable bone floor: `bone_floor/`

Replaces the plain brown block in Hollowfang's nest. Only its look: the collision, and what breaks it, stay like they are.

- Use `bone_floor.png` (176x56) in a `Sprite2D`. The floor itself is the part at **x 24, y 12, size 128x32**. The rest hangs over the sides and the bottom and lies on top. So with `centered = false` the sprite sits at the top left corner of the old block minus (24, 12).
- **Measure the old block first.** It should be 128x32 (8 by 2 tiles). If it is not, stop and tell Jeff the size. Do not stretch the picture.
- Draw it in front of the stone tiles, behind Elana.
- When it breaks:

```gdscript
BoneFloor.smash(sprite, hit_point, Vector2(shaft_left, shaft_right))
# then hide or free the block like before
```

`hit_point` is in the world. `shaft_left` and `shaft_right` are the world x of the opening below the floor. Without it, no bones stay on the ledges. The camera may shake a little if the game already has a shake for this.

If a hit does not break it yet: `Shatter.chips(sprite, "rock", hit_point, hit_direction)`.

## 3. Hollowfang's death: `hollowfang_death/`

`hollowfang_death.png` (31 pictures, 560x224, 6 across) and `hollowfang_death_art.gd`. Same place and same top left corner as his other pictures. The first picture is his resting pose, so it follows from any attack after `cancel()`.

Move both files into `res://assets/hollowfang/`, then in `hollowfang_art.gd`:

```gdscript
var death: HollowfangDeathArt

# in _ready(), with the others
death = _add(HollowfangDeathArt.new(), "hollowfang_death.png", 0)
death.fx = fx
death.shake = shake
death.visible = false

func die() -> void:
	_show_death()
	death.die()

func lie_dead() -> void:                 # she comes back to the room later
	_show_death()
	death.lie_dead()

func _show_death() -> void:
	cancel()
	for s in get_children():             # every other picture of him, the tail too
		if s is Sprite2D:
			s.visible = s == death
```

- Look at how `_use()` and `cancel()` work in the project now. After `die()` nothing may show his other pictures again: no `rest()`, no idle, no attack that ends late.
- Call `die()` where the game decides that he is dead. From then on: no attacks, no hitboxes, no damage from touching him, no flashing zone. His eggs, spikes and Swarmers that are still there disappear or die, if the game does not do that already.
- Loot, doors and music: keep them where they are now. If they should wait for the animation, use `death.died` (about 3.8 seconds).
- **His body stays.** It has no collision, Elana walks in front of it. Save that he is dead, the same way other things are saved, and call `lie_dead()` when the room loads again. No entrance scene then.

## 4. Warning zone for the Tail Slam: `danger_zone/`

Replaces the see-through rectangle. It flashes red with a word and two warning signs.

```gdscript
zone.start(seconds)   # where the rectangle appears now. seconds = time until the tail hits
zone.stop()           # when it hits (far_tail.hit_ground), when the attack is cancelled, when he dies
```

- Put the node on the floor at the **left end** of the area. `size` = the **real hit area** of the Tail Slam, in art pixels. What is red must be what hurts. Take the size and time from the game, do not change them.
- Draw it behind Hollowfang and Elana, in front of the back wall.
- `font` = `cave_pixel.tres` from `res://assets/ui_windows/shared/`.
- `word` is a translation key. Add `WARNING` = "WARNING" to the translation file, or use the style of keys the game has and change `word`.
- `word_at` moves the word: the middle of the part that his body does not cover.
- Keep `per_second` at 3. Faster flashing can be dangerous for some players.

## Check at the end

- Decor glows in every area and never hides something important.
- Bone floor: no gap at the sides, she walks at the same height as on the stone, bones fly when it breaks, she falls through.
- Hollowfang dies in the middle of each attack: never two of him, never two tails.
- Leave his room, come back, load the save: he lies there dead.
- The zone flashes only as long as the warning, and the red area is the area that hurts.
