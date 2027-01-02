# Herb aura

1. Put this whole `herb_aura` folder in your Godot project at `res://assets/herb_aura/`.
2. Paste this into Claude Code:

> Read res://assets/herb_aura/README.md and add the herb aura to Elana as it describes.

Everything below is for Claude Code.

---

## If an older version is already in the project

Replace `herb_aura.gd` and `herb_aura.gdshader`. The functions and the setup are the same, so nothing else has to change.

## Task

Show which herb is active with a pixel aura around Elana, in the color of the herb. The aura and all 6 herb looks are finished. Connect them. Do not redraw Elana or change her sprites.

- **Herb active, skill not unlocked:** aura around Elana's body only.
- **Herb active, and the skill that puts herb power into the weapon is unlocked:** aura around her body and her weapon. In the Glint skill tree this is probably the skill called Herb Integration. Check it in the project.

**Look at the project first.** Use the game's own herb, skill and weapon logic. Tell me in a few lines how you will connect it before you start.

`preview.gif` shows all 6 herbs. It is only for comparing.

## Files

| File | What it is |
|---|---|
| `herb_aura.gd` | The node to add to Elana, class name `HerbAura` |
| `herb_aura.gdshader` | Draws the aura. The script uses it by itself |
| `pixel_light.png` | Light texture with flat steps and dotted edges, for the glow on the walls |

## Setup

1. In Elana's scene, add a Node2D named `HerbAura` with `herb_aura.gd`.
2. Put it **above** her sprite and weapon in the scene tree, as a child of the same parent, so it is drawn behind both.
3. Set `body` to her sprite. Set `weapon` to the weapon's sprite. Both can be a Sprite2D or an AnimatedSprite2D.
4. If the weapon is a different node for each weapon, call `set_weapon(node)` when she switches. If there is no weapon, use `null`.

The aura copies the current frame, flip, position, scale and rotation of the sprites every frame, so it follows every animation.

Wind and electricity also pass in front of her. The script adds that layer (`HerbAuraFront`) after the sprites by itself. Do not add it by hand.

If the aura cannot be seen, check `z_index`: it must be above the cave walls and not above Elana.

If the weapon is drawn in another way, such as a mesh, a line or as part of Elana's own sprite, stop and tell me.

## Connecting it

```gdscript
aura.set_herb("fire_bloom")      # herb becomes active
aura.set_herb("")                # herb runs out or is removed
aura.set_integrated(true)        # the skill is unlocked
aura.set_level(0.4)              # how much is left, 0 to 1
```

- Ids: `fire_bloom`, `frost_fruits`, `elec_coral`, `power_shroom`, `heal_herb`, `agility_puffball`. Match them to the project's own herb ids.
- Use `set_level` with the same value as the herb box on the bottom bar. The aura gets a little thinner as the herb runs out.
- Set all of them again after loading a save, respawning, changing rooms or resetting skills.
- If a herb works at once and is not active over time, do not make up a duration. Tell me which herb it is.

## The glow on the walls

There is already a smooth orange light for the fire herb. Change it like this:

1. Set its texture to `pixel_light.png`, texture filter Nearest. Set `texture_scale` so that one pixel of the light is as big as one pixel of Elana on screen.
2. Put it in the `light` slot of `HerbAura`. The script sets its color for each herb, and turns it on and off.
3. Remove the old code that changes this light's color or energy. The full energy is 0.7. To change it, set the metadata `full_energy` on the light.
4. **It must not tint Elana, Glint or her weapon**, because now it turns her orange. Put her sprites, Glint's and the weapon's on light mask layer 2 instead of 1. Add layer 2 to the item cull mask of every other light that should still light them. Leave the herb light on layer 1 only. Check that they look the same as before when no herb is active.

If there is no such light for the other herbs, use the same one light for all 6.

## Changing the look

Each herb moves in its own way:

| Herb | Look |
|---|---|
| Fire Bloom | low, steady flame |
| Frost Fruits | ice edge that slowly shifts and glitters, with a little snow |
| Elec Coral | lightning that runs around her |
| Power Shroom | smoke that rises and leans |
| Heal Herb | calm outline, light running up from her feet, small plus signs |
| Agility Puffball | slow, smooth wind that circles her, below her face |

Every herb has its own line in `HERBS`, at the top of `herb_aura.gd`. The most useful numbers:

| Name | What it does |
|---|---|
| `thick` | Thickness of the aura |
| `up` | Smaller makes it taller above her head |
| `rough` | How uneven the edge is |
| `fps` | Speed |
| `bits` | How many loose pixels float around her. 0 is none. Not used by every herb |
| `outer`, `middle`, `inner` | The 3 colors |

Do not change these unless I ask.

## Check before you finish

1. Try all 6 herbs without the skill, then with it.
2. Idle, walk, jump, attack and turn left and right. The aura must stay behind her. Only the thin lines of wind and electricity may pass in front.
3. Switch weapons while a herb is active.
4. Let a herb run out, die and respawn, and load a save.
5. Run with no errors, then tell me what you could not connect.
