# Wall ore

1. Put this whole `ore_vein` folder in your Godot project at `res://assets/ore_vein/`.
2. Paste this into Claude Code:

> Read res://assets/ore_vein/README.md and replace the plain block of the wall ore as it describes.

Everything below is for Claude Code.

---

## Task

The wall ore already works: it never runs out, and each ore takes more hits than the last one. Right now it shows as a plain 16x32 block. **Replace only that picture.** Do not change the hit area, the hits, the drops or anything else.

**Look at the project first.** Find the wall ore scene and how it knows which ore it drops. Tell me in a few lines what you will change before you start.

## Files

Each image is 28x34 pixels.

| File | Ore |
|---|---|
| `ore_vein_sword.png` | Sword Ore, yellow |
| `ore_vein_chain_claw.png` | Chain Claw Ore, brown orange |
| `ore_vein_spear.png` | Spear Ore, blue |
| `ore_vein_warhammer.png` | Warhammer Ore, red |

Use the image that matches the ore the node drops. If the node can drop more than one ore, stop and ask me which image to use.

## Placing it

The images are made for a wall on the **right**: the rocky side faces left, to the open cave.

- Same scale as Elana's sprite, texture filter Nearest, no color tint.
- The bottom of the image sits on the floor, at the bottom of the old block.
- The right side goes 5 art pixels past the right side of the old block, into the wall. The rest sticks out to the left.
- With a centered Sprite2D, that is 1 pixel to the left and 1 pixel up from the middle of the old block, in art pixels.
- Wall on the **left**: turn on `flip_h`, and move it 1 pixel to the right instead of to the left.
- Draw it in front of the terrain and behind Elana.
- Let the level lights shine on it like on the terrain. The colors are a bit dark on purpose, because the lights brighten them.
- Flip and move only the sprite, not the hit area.

## Check before you finish

1. It stands on the floor with no gap, and its dark side goes into the wall, for walls on both sides.
2. Hits and drops work as before.
3. Every wall ore in the game shows the color of the ore it drops.
4. Run with no errors, then tell me what you could not connect.
