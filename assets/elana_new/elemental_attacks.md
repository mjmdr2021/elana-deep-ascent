# Elana's Elemental Attacks — Sprite Reference

Elana's elemental kit comes from 3 herbs: Fire, Frost, Elec. Each grants a **basic
cast** (tap attack while that herb is active) and a **charged skill** (hold-and-
release, requires the matching skill unlocked). All logic lives in `elana.gd`;
the shared basic-cast projectile is `elemental_projectile.gd`.

---

## 🔥 Fire Herb

### Fireball (basic cast)
- **Trigger:** tap attack while Fire Herb active, gated by `ELEMENTAL_COOLDOWN`
- **Aim:** toward mouse cursor
- **Motion:** spinning fireball sprite (3-frame spin loop), speed 350, 3s lifetime
- **Trail:** spawns a fading afterimage every 0.05s, each fades over 0.35s
- **On hit:** radial impact glow burst (0.25s), then despawns
- **Art:** real — `fire_ball.png`, `fire_ball2.png`, `fire_ball3.png` (spin frames) + `fire_ball_trail.png` (trail) + procedural radial glow

### Fire Blast (charged skill)
- **Trigger:** hold then release; must be on the ground when released (airborne release is held until landing)
- **Behavior:** instant AOE centered on Elana, 40px radius, hits every enemy in range with fire damage + knockback (away from her + slight upward)
- **Camera:** trauma 0.6
- **Art:** real — 8-frame `fire_charged_attack/F0.png`–`F7.png`, plays once (non-looping, speed 14), plus a larger procedural radial explosion glow

---

## ❄️ Frost Herb

### Frost Bolt (basic cast)
- **Trigger:** tap attack while Frost Herb active
- **Aim:** toward mouse cursor
- **Motion:** slow (speed 90), spins in place at 1.2 rad/s, glow pulses between min/max brightness
- **Range:** despawns after traveling **100px total** (distance-based, not lifetime-based)
- **Pierces:** does NOT despawn on first hit — ticks damage every 0.2s to anything it's still overlapping as it continues traveling
- **Art:** real — 3-frame shimmer (`frost_0000...png`, `frost_0001...png`, `frost_0002...png`)

### Ice Wall (charged skill)
- **Trigger:** hold then release; must be on the ground when released (same as Fire Blast)
- **Behavior:** spawns a solid wall 16px in front of Elana (in her facing direction)
- **Stats:** HP = 2× her magic damage; blocks enemies/projectiles until destroyed or 30s passes
- **On hit:** flashes white briefly (0.1s)
- **Art:** real — `ice-node.png`, 12×32 collision/visual size

---

## ⚡ Elec Herb

### Elec Bolt (basic cast)
- **Trigger:** tap attack while Elec Herb active
- **Behavior:** **instant hitscan** — no travel time, auto-targets the nearest enemy within range (125px + 41.67px per Chain Lightning level)
- **Visual:** `electric_bolt1-3.png` strip tiled end-to-end at native size (24×16) in a straight line from Elana to the target — never stretched/squashed, a cropped partial segment covers leftover distance
- **Chaining:** if Chain Lightning is leveled, arcs to additional nearby enemies (30% damage falloff per jump), drawing one more bolt segment per arc
- **Art:** real — `electric_bolt1.png`, `electric_bolt2.png`, `electric_bolt3.png`

### Storm (charged skill)
- **Trigger:** hold-and-channel (not release-triggered like Fire/Frost) — fires continuously while held
- **Behavior:** casts a full Elec Bolt (including chains) every 0.2s for as long as held; drains herb timer 3× faster than normal
- **Art:** reuses Elec Bolt's bolt sprite — no unique visual of its own

---

## Shared / reused elsewhere

- **Glint's Chain skill** (a separate passive, melee hits arcing to nearby enemies) reuses the exact same `_draw_elec_bolt()` art as Elec Bolt — redoing that sprite updates both.

## Quick reference table

| Element | Basic Cast | Charged Skill | Basic Art | Charged Art |
|---|---|---|---|---|
| Fire | Fireball — straight shot, 350 spd, 3s life | Fire Blast — 40px AOE pulse | Real (spin + trail) | Real (8-frame blast) |
| Frost | Frost Bolt — 90 spd, pierces, 100px range | Ice Wall — static blocker | Real (3-frame shimmer) | Real (ice-node sprite) |
| Elec | Elec Bolt — instant hitscan + chains | Storm — repeated hitscan | Real (tiled bolt strip) | Reuses Elec Bolt art |
