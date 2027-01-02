# Hollowfang Arena Entrance — Scene Reference

Two separate scripted cutscenes, back to back, that get Elana into the Hollowfang
arena and seal her in. Both are triggered by `DialogMarker` (`dialog_marker.gd`)
zones placed in `full_map.tscn` under the `Boss 1` node, and both route into
`hollowfang.gd`'s own Drop Push mechanic for the actual "push" motion.

## World positions (Boss 1 room — no parent offset, these are literal coords)

| What | Node name | Position |
|---|---|---|
| Hollowfang herself (resting spot) | `Hollowfang` | (-600, -80) |
| 1st trigger — pan + toss-in | `Boss1NormalEntranceCutscene` | (-29, -200) |
| 2nd trigger — the real Drop Push | `Boss1HoleEntranceCutscene` | (-448, -245) |
| Entrance gate (seals behind her) | `ENTRANCE_GATE_POS` constant | (-57, -200), -8 on Y |

Elana crosses in around x=-29 → gets tossed → lands → gate seals just behind her
at x=-57. She then has to walk ~400px deeper (left) to x=-448 before the second
trigger fires, by which point she's much closer to Hollowfang at x=-600.

---

## Beat 1 — First contact (`Boss1NormalEntrance`)

1. Elana freezes (`GameData.in_cutscene = true`).
2. Camera pans **left 400px** over **1.5s**.
3. Holds **2s**. "The snake roars" fires here via `play_roar_shake()` — camera shake (trauma 0.7) + Hollowfang's head jitters.
   - **`play_roar_shake()` detail (hollowfang.gd:1467-1495):** pure positional jitter, no animation call. For **0.5s**, every 0.04s it randomizes `_head.position` to `_head_home_pos ± 8px` on both X and Y, then snaps back home.
   - **Gap:** `HeadVisual` is still a bare `ColorRect` placeholder, so right now this plays as an invisible box jittering — only the camera shake actually reads. **This needs a real roar animation (~0.5s, mouth open/snarl/head-shake) to sit under the jitter once head art exists** — it's the one piece of Beat 1 with zero visual coverage today.
4. Camera eases back to center over **1.5s**.
5. The instant the pan-back finishes — **"the cave shakes"**:
   - Elana is launched: forward `220px * her current facing direction`, up `-320px`, over **0.4s**.
   - Camera shake, trauma 0.8.
   - This is a toss/arc (`apply_knockback`), not aimed at Hollowfang — just whichever way Elana happens to be facing.
6. Waits for her to land (gravity decides, capped at 3s timeout).
7. **Entrance gate spawns** at (-57, -200ish) — invulnerable to everything (even Warhammer) while Hollowfang is alive. This is what stops her from retreating out mid-fight.
8. Boss camera-lock / HP bar reveal.

**Visual read:** camera swings away to build dread, roar shakes the screen, then Elana gets violently flung up and forward into the room as the camera snaps back — like something just shoved her from off-screen/behind.

---

## Beat 2 — The Drop Push (`BossCameraLock` → `start_drop_push_sequence`)

Fires once Elana's walked further into the arena (2nd trigger, x=-448). **This is the one you're animating.**

1. **2s pause** — nothing visible yet.
2. **3s of violent camera shake** — re-applied every 0.1s so it reads as sustained shaking, not one shake that fades out. This is Hollowfang's "coiling to strike" tell.
3. At the **5s mark total**, the push itself plays:
   - **Windup (0.5s):** Hollowfang's whole body recoils backward 220px, away from Elana. Collision is turned OFF during this so she can't get dragged.
   - **Hold (0.6s):** full recoil, frozen there.
   - **Thrust (0.15s):** snaps forward hard, back to resting position. Collision re-enabled the instant the thrust starts.
   - **On contact** (synced to the start of the thrust): Elana takes 20 damage and gets knocked back.
4. Only after the whole push finishes does the camera lock fully into boss-fight mode (zoom 3.5x, HP bar shown).

### The actual push vector (for timing your "shove" animation against):
```
push_dir = normalize(Elana.position - Hollowfang.position)   // captured BEFORE the recoil starts
knockback = apply_knockback(push_dir * (220px / 0.15s), duration 0.15s)
```
Since Elana (x=-448) is to Hollowfang's (x=-600) right, `push_dir` points mostly **+X** — away from Hollowfang, deeper into the arena. Not a fixed landing spot — it's a physics impulse, so where she actually lands depends on gravity/terrain after.

**Visual read:**
- *Windup* — Hollowfang's front half pulls back/coils away from Elana (no mouth/bite animation involved — this reuses her whole root body position, not the head lunge her Bite attack uses).
- *Hold* — the coiled pose sits still while the screen shakes.
- *Thrust* — her whole body surges forward through where Elana was standing.
- *Contact* — Elana goes flying backward/away, deeper into the arena.

---

## Animation states to cover

| State | Duration | Notes |
|---|---|---|
| Idle / roar (beat 1, step 3) | ~instant hit | Head-shake while camera is panned away |
| Toss reaction (Elana, beat 1) | 0.4s | Not Hollowfang's animation — Elana's body during the arc |
| Drop Push windup (recoil) | 0.5s | Collision off, body pulls back |
| Drop Push hold | 0.6s | Static coiled pose |
| Drop Push thrust (the shove) | 0.15s | Fast — collision re-enabled right as it starts |
| Return to resting | — | Same as windup reversed, back to home position |

No dedicated bite/jaw animation needed for this sequence specifically — her mouth/head lunge is a separate attack (`BITE`/`CHARGE_BITE`) with its own hitbox, not reused here.
