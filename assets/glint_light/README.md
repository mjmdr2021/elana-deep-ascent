# Glint's light and herb colors

1. Put this whole `glint_light` folder in your Godot project at `res://assets/glint_light/`. If you have the older one, replace it.
2. Paste this into Claude Code:

> Read res://assets/glint_light/README.md and add Glint's light and herb colors as it describes.

To make the light stronger or weaker, change `brightness` in `glint_light.tscn`. Do not change `energy`, because the script sets it from `brightness`.

Everything below is for Claude Code.

---

## If an older version is already in the project

Keep the light where it is and only do what is new:

- The 4 sizes and `level` are gone. The light has one size. Remove any code that sets `level`, and delete the old `sprites` folder inside `glint_light`.
- New: `body` and `set_herb()`. Do steps 2 and 3 below.

## Task

Give Glint a soft light made of dotted pixel rings, in the same style as the lantern from `mine_decor`. When Elana eats a herb, Glint and his light change to the color of that herb. Everything is finished and tested in Godot 4.3. Connect it. Do not redraw Glint, and do not change the lanterns, the herb aura, the light around Elana, or the darkness of the rooms.

**Look at the project first.** If Glint already has a light or a glow of his own, or code that already changes his color, tell me what it is, then replace it with this one so that there are not two.

## Steps

1. Add `glint_light.tscn` as a child of Glint. If his origin is not the middle of his body, set `offset_pixels`. Set `pixel_size` to how big 1 pixel of the art is in the level: 1 if the sprites are not scaled, 3 if they are scaled by 3. The dots must be the same size as the pixels of the walls.
2. Set `body` to Glint's Sprite2D or AnimatedSprite2D. The light puts `glint_color.gdshader` on it by itself. If that sprite already has a material, stop and tell me.
3. Call `set_herb()` in the same places where the project calls `set_herb()` of the herb aura, with the same ids:

```gdscript
glint_light.set_herb("fire_bloom")   # herb becomes active
glint_light.set_herb("")             # herb runs out or is removed
```

Ids: `fire_bloom`, `frost_fruits`, `elec_coral`, `power_shroom`, `heal_herb`, `agility_puffball`. Set it again after loading a save, respawning or changing rooms.

4. Keep the way the light follows him. It moves only in whole pixels, and only in steps that keep the dots in place. Without that the dots flicker when he flies. Keep the texture filter on Nearest.

The colors are in `HERBS` at the top of `glint_light.gd`. Do not change them unless I ask. The light colors look strange as numbers, some are above 1. That is on purpose, because the walls are brown.

## Who it lights

- It lights the walls, terrain, decor and monsters.
- **It must not tint Elana, Glint or the weapon.** The herb light in `herb_aura` already has this: their sprites are on light mask layer 2, and the light only uses layer 1. This light also only uses layer 1. If those sprites are still on layer 1 in this project, move them to layer 2 and add layer 2 to the item cull mask of the lights that must still reach them, like the lanterns and the light around Elana. Those must look the same as before.

## Luminosity

**Do not make the light bigger.** I will handle the skill `luminosity_plus` myself with the strength of a light. If I ask for it later, change only `brightness`.

## When Glint is a weapon

The light turns off by itself when Glint is hidden. If he hides while he is a weapon, tell me what happens to the light now, and ask me if I want it to stay on the weapon. Do not decide it yourself. The colors are only for Glint. The weapon gets its herb look from `herb_aura`.

`preview.png` shows all 6 herbs. It is only for comparing.

## Check before you finish

1. Eat each of the 6 herbs. Glint, his light and Elana's aura have the same color.
2. Let a herb run out: he goes back to his normal color. Eat another one while one is active: he changes straight to the new color.
3. All of Glint's animations keep their shape and face in every color.
4. He flies around: the dots do not flicker and the light does not lag behind him.
5. Elana and the weapon keep their normal colors, and lanterns are still stronger than Glint.
6. Load a save and respawn with a herb active.
7. Run with no errors, then tell me what you could not connect.
