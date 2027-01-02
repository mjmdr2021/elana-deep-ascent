# Effects update

1. Put the `effects_update` folder at `res://assets/effects_update/`.
2. Paste this into Claude Code:

> Read the readme in assets/effects_update and do it.

Everything below is for Claude Code.

---

## Rules

- Look at the project first. This pack only adds effects. Keep the game's own code for health, damage, loot, collisions, skill points, saving and input.
- Ask Jeff before you change or remove anything that works differently from what is written here.
- Everything except the damaged rocks is drawn by code. Do not make sprite sheets for it.
- One art pixel must stay the same size as in the rest of the game. Texture filter: Nearest.
- All names starting with `class_name` are global. If the project already has one of them (`Shatter`, `Sparkles`, `DeathScreen`, `LifeBarrier`, `RageOverlay`, `AuraBoost`, `CritHit`), tell Jeff and rename the new one.

## 1. Breaking things: `shatter.gd`

It takes the picture the sprite shows right now, so it works with any `Sprite2D` or `AnimatedSprite2D`. It removes itself and it stays when the broken thing is freed.

```gdscript
Shatter.chips(sprite, "rock", hit_point, hit_direction, floor_y)   # hit, but still there: small debris
Shatter.destroy(sprite, "rock", floor_y, hit_direction)            # destroyed: pieces, debris, smoke
```

`hit_point` and `floor_y` are in the world. Call `destroy` first, then hide or free the thing. Without `floor_y`, `destroy` uses the bottom of the picture, and the debris of `chips` just falls.

| Thing | When hit | When destroyed |
|---|---|---|
| Big rock | `chips` with `"rock"` | `destroy` with `"rock"` |
| Wooden blockage | `chips` with `"wood"` | `destroy` with `"wood"` |
| Ice wall | `chips` with `"ice"` | `destroy` with `"ice"`, also when its time is over |
| Ore in the mine | `chips` with `"ore"` | never. It does not break, debris only |

**Big rock, damaged versions:** `big_rock/rock_damaged_1.png` (cracked) and `rock_damaged_2.png` (almost broken). Same size (34x64) and same place as the whole rock, so only the texture changes. `rock_gray_damaged_*` is for the gray rock. Change to 1 at about 2/3 of its health and to 2 at about 1/3. If the rock breaks after a fixed number of hits, spread them over the hits. The collision stays the same.

## 2. Sparkles and the running glow: `sparkles.gd`

Add a `Sparkles` node as a child of the thing, above its picture. It does not take mouse clicks.

| Where | Settings |
|---|---|
| Elana and Glint skill tree buttons on the HUD | `glow = true`, `amount = 4`, yellow (default), `area = Rect2(0, 0, 14, 14)` |
| Skills that can take a point, in both skill trees | `glow = true`, `amount = 2`, blue: `color = Color("4fb4ff")`, `bright = Color("e6f6ff")`, `area = Rect2(5, 5, 16, 16)`. Big ability frames: `Rect2(3, 3, 20, 20)` |
| Ritual node | `on = false`, yellow, `area` = the stone, for a centered 16x32 sprite `Rect2(-8, -16, 16, 30)` |

- `area` is in art pixels. `pixel_size` is the size of one art pixel for that node. HUD and skill tree pictures are 4 times bigger than the art, so there it is `4`. If a button shows its picture at another size, change it to fit.
- **Buttons:** `on` is only true while there are skill points to spend. Elana's button looks at Elana's points, Glint's at Glint's. If they share the points, both use the same number. Update it when points are gained or spent.
- **Skill tree:** `on` is only true for skills that can really take a point now: enough points, everything before it learned, not at the highest rank. Update it after every point.
- **Ritual node:** call `burst(22)` once, at the moment it is activated. After that it has no sparkles, it just **stays lit**. A node that was activated before also shows lit after loading, without the burst. Use the lit picture the game already has.
- The first ore has sparkles in the game already. Leave those as they are.

## 3. Death screen: `death_screen.tscn`

Replaces how the old death screen looks. In the old one the text was on top of Glint and the damage numbers. Keep the code that decides when Elana is dead and what happens after the key.

```gdscript
death_screen.open()     # when she died
if death_screen.ready_for_key: ...   # then a key may be used
death_screen.close()    # after the respawn
```

- It is a CanvasLayer on layer 100. Hide the HUD while it is open, if the HUD is on a higher layer.
- It is made for a 1920x1080 UI like the other windows.
- Fonts: `cave_pixel.tres` and `NotoSans-SemiBold.ttf` in `res://assets/ui_windows/shared/`. If they are somewhere else, fix the two paths in the scene.
- All text goes through `tr()`. Add these to the translation file the game already uses:

| Key | English |
|---|---|
| `DEATH_TITLE` | YOU DIED |
| `DEATH_HINT` | Hint |
| `DEATH_CONTINUE` | Press any key to return to the last ritual node |
| `DEATH_HINT_GLINT_HP` | Glint loses HP while he is transformed into a weapon. |
| `DEATH_HINT_SKILL_POINTS` | Use skill points to gain new abilities or to make Glint stronger. |

**Write more hints.** You know the game well, so make about 10 to 15 important ones and add their keys to `hints` in `death_screen.tscn`:

- Only things that are true in the code right now. Check each one, also the two above.
- Help the player survive: Glint's HP and how he gets it back, skill points, what the herbs do, dodging, weapons and their strong attacks, ritual nodes, weak spots and habits of enemies.
- One short sentence, easy words. No spoilers for bosses or places the player has not found.
- If a hint names a key, use the player's own key setting, the same way the system tips do it.
- Show Jeff the list before you finish.

Hints come in random order. Every hint is shown once before one is shown again.

## 4. Life barrier, rage, critical hit: `elana_effects/`

`aura` is her `HerbAura` node in all of them. The aura grows while the effect is on and goes back by itself.

**Life barrier** (`life_barrier.gd`), the bubble of the life herb skill. A child of Elana, in front of her sprite, in the middle of her body.

```gdscript
barrier.start()                  # the barrier is up
barrier.take_hit(enemy_position) # it took a hit: ripple on that side
barrier.weak = 1.0 - time_left / time_all   # only near the end, or use its health
barrier.break_it()               # used up or destroyed
```

**Rage** (`rage_overlay.gd`), the power shroom skill. Put it right after Elana's sprite in the scene tree, at the same place. Set `sprite` to her sprite, and `also` to her scarf and ponytail. She gets darker and more purple, with a pink eye. Then `rage.start()` and `rage.stop()`. Do not change her sprite itself.

**Critical hit** (`crit_hit.gd`), the same for all weapons:

```gdscript
CritHit.at(level, hit_point, attack_direction, pixel_size)
```

Call it where the game already knows that a hit is critical. Keep the normal damage numbers. If there are no critical hits in the game yet, ask Jeff first.

## Check at the end

- Big rock: whole, cracked, almost broken, destroyed. Debris on every hit.
- Ore in the mine can be hit forever and never breaks.
- Buttons and skills stop glowing when the last point is spent.
- Ritual node: one burst, then lit, also after loading.
- Death screen: nothing is on top of the text.
