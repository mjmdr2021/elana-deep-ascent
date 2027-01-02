# Elemental Golem — Sprite/Animation Specs

Mini-boss. In-game description: "A construct that shifts its attacks between
whatever element suits the moment."

## Stats
- HP: 1000
- Defense: 90
- Attack damage: 22 (melee)
- XP reward: 180
- Speed: 15 (idle/patrol) / 25 (chasing) — deliberately slow, lumbering
- Attack speed multiplier: 0.5 (slow puncher)
- On death: grants Elana a permanent +10% resistance to ALL elements
  (`GameData.elemental_golem_defeated`)

Extends the standard chase/melee enemy base — walks toward Elana, punches in
melee range, starts facing left by default when idle.

## Dimensions / Collision

| Part | Shape | Size |
|---|---|---|
| Body (solid) | Rectangle | 48 × 72 |
| Hurtbox | Rectangle | 52 × 76 |
| AttackZone (melee reach) | Rectangle | 40 × 40, offset 30px in front of facing |
| AggroZone | Rectangle | 400 × 200, centered 150px ahead |
| HP bar | — | positioned at (-30, -48) relative to origin |

Current placeholder visual: flat `ColorRect`, 48×72, centered on the node,
color `(0.4, 0.38, 0.35)` (dark stone-gray). **Sprite canvas: 48w × 72h**,
origin centered on the collision box.

## Behavior: melee + 4 specials

Ordinary melee punches trigger whenever Elana is inside the 40×40 AttackZone.

The 4 specials below only fire when she's aggro'd but OUTSIDE melee range,
in a **fixed repeating sequence** (never randomized):

> Ground Slam → Shock Coat → Overheat → Winter Slumber → Overheat → Shock Coat → *(repeat)*

1.5s cooldown gap between each special. She's rooted in place (no horizontal
movement) for the full telegraph + execution of whichever special is
playing, and can't throw ordinary punches mid-special.

Each special currently just tints her whole body a flat color while active —
the only visual cue that exists right now:

| Attack | Placeholder tint | Color name |
|---|---|---|
| Ground Slam | `(0.55, 0.4, 0.25)` | earthy brown |
| Shock Coat | `(1.0, 0.95, 0.3)` | bright yellow |
| Overheat | `(1.0, 0.35, 0.15)` | hot orange-red |
| Winter Slumber | `(0.5, 0.8, 1.0)` | icy blue |

### 1. Ground Slam (earth)
- 0.6s windup (tinted brown), then a camera shake.
- Spawns 5 earth mounds in a line, stepping outward in the direction she's
  facing, 26px apart, each starting 0.15s after the previous one started
  (overlapping ripple, not sequential one-at-a-time).
- Each mound: 18px-radius circular hitbox, sprite reused from the ore pickup
  node (`ore-node.png`) — good reference for a "small rock mound" silhouette.
  Rises from 20px below rest over 0.15s, holds 0.2s, sinks back over 0.15s,
  then frees itself (~0.5s total life per mound).
- Mound hit: 15 damage, 0.5s stun, knockback (80 horizontal, -220 knockup).
- **Animation need:** rising rock-spike/mound sprite with a short
  rise→hold→recede cycle, plus the golem's own slam pose during the 0.6s
  windup.

### 2. Shock Coat (electric)
- 1.0s charge (tinted yellow), then becomes "active" for 9s.
- While active, every melee punch also applies elec damage + a shock-stun
  to Elana instead of a plain hit — a buffed punch, not a separate attack
  shape.
- Stays yellow-tinted for the whole 9s buff window (not just the charge).
- **Animation need:** a charging-up pose, sustained electric crackle/aura
  over her whole body for 9s, ideally a punch-specific "zap" effect layered
  on each melee hit while active.

### 3. Overheat (fire — AOE blast)
- 2.0s telegraph tinted orange-red — deliberately no other warning visual
  (explicit past design choice: only the explosion itself gets art).
- At trigger: camera shake, then a 150px-radius circular blast from her
  center hits everyone inside it — 25 fire damage + burn (4 dmg/tick, 2
  ticks), radial knockback + knockup away from her.
- Visual is currently a radial gradient sprite (300×300 `Sprite2D`,
  orange→red→transparent, fanned from her center) that flashes to full
  alpha then fades over 0.4s.
- **Animation need:** highest-value gap in the whole kit — a real fire
  explosion/burst sprite (currently a flat gradient blob). Telegraph stays
  intentionally bare per the design call above.

### 4. Winter Slumber (frost — self-heal/defensive)
- Kneels for 5s, tinted icy blue, with a persistent 150px-radius glow
  visible the whole time (matches her real aura radius — static gradient
  sprite, same 300×300 size/style as Overheat's but blue, not a flash).
- Heals 5% max HP per second while kneeling (her vulnerable window).
- Anyone standing in the 150px aura gets slowed (50% speed, frost-element,
  continuously refreshed).
- **Animation need:** kneeling/curling-up "regenerating" pose, plus the
  frost aura itself (currently just a flat blue radial gradient).

## Quick reference

| Attack | Element | Windup/Telegraph | Duration | Hitbox |
|---|---|---|---|---|
| Melee punch | plain (elec if Shock Coat active) | instant | — | 40×40, 30px ahead |
| Ground Slam | Earth | 0.6s | 5 mounds × ~0.5s each, staggered 0.15s | 18px circle per mound |
| Shock Coat | Electric | 1.0s charge | 9s buff | applies on melee hits only |
| Overheat | Fire | 2.0s (no visual) | instant blast + 0.4s flash fade | 150px radius circle |
| Winter Slumber | Frost | none (immediate kneel) | 5s | 150px radius aura |
