# Intro scene: Elana, Glint and the Stone Being

1. Put the `intro_scene` folder in `res://assets/`.
2. Paste this into Claude Code:

> Read the readme in assets/intro_scene and do it.

Everything below is for Claude Code.

---

## Task

The story scenes at the start get new dialogue and new animations. Everything is written and tested in Godot 4.3: `intro_scene.gd` holds **every line in order and the move that goes with it**. Connect it to the systems the project already has (dialogue box, cutscene lock, Glint, flash, abilities). Do not draw, retime or rewrite anything.

**Look first** at `stone_being.gd`, the first scene where Elana wakes up, the dialogue box, and how cutscenes lock the player and Glint. Then tell me in a few lines: what you will replace, and anything that does not fit. **Ask me before you remove a beat that is not in the new script**, for example waking up or bumping into the wall. What comes before "Where am I?" stays as it is.

## The three scenes

| Scene | When | Before |
|---|---|---|
| `IntroScene.WALL_AND_GLINT` | the first scene, after she wakes up | Elana stands at the left wall, close enough to touch it |
| `IntroScene.STONE_BEING` | the one-shot trigger of the Stone Being that is there now | replaces all old beats, 1 to 6 |
| `IntroScene.DEEP_HOLE` | new one-shot Area2D at the edge of the deep hole | only after `STONE_BEING` was played |

Between the scenes the player walks. Each one plays once and is saved like the other story triggers.

- If Glint is already with her before the first scene, ask me. **She meets and names him in it.** Before that, his name must not be shown anywhere.
- The deep hole talk was in the old beat 5. It is now its own scene.
- Make the trigger of the Stone Being a bit wider to the side she comes from, so she is about 60 art pixels away when it starts. If she starts closer it still works.

## Connect

```gdscript
var intro := IntroScene.new()
intro.elana = elana
intro.sprite = elana_sprite          # her AnimatedSprite2D. The poses are added to its SpriteFrames by themselves
intro.glint = glint_sprite           # the node with glint_sprite.gd
intro.stone = stone_sprite           # for STONE_BEING and DEEP_HOLE
intro.idle_anim = &"idle"            # the project's names, without a weapon
intro.walk_anim = &"walk"
intro.pixel_size = 1.0               # size of one art pixel in the world
intro.turn = func(dir: int): ...     # the project's own way to turn her (-1 left, 1 right), so sprite, scarf and hair turn right
intro.say = func(who: String, text: String): ...   # shows the line, returns after the player went on
intro.flash = func(): HUD.flash_screen(0.3)
intro.grant.connect(_on_grant)       # "power", "weapon", "air_dash"
add_child(intro)
await intro.run(IntroScene.STONE_BEING)
```

- **Lock:** use the cutscene lock there is. While a scene runs, no other script may choose her animation or move her (input, gravity, state machine). `intro_scene.gd` moves her itself. Give control back after `run` is over.
- **Glint:** his follow script has to pause during a scene. `intro_scene.gd` places him every frame. It also pauses `glint_sprite.gd` for the three special faces and starts it again. The fixed spot (18, -20) is not used in these scenes. His light stays on him.
- **`say`** is the dialogue box of the project, with its typing and click. Speakers are `"Elana"` and `"Stone Being"`. Long lines may be split over two boxes if the box is too small, in the same call, without changing words.
- **`grant`** comes at the right line: `power` after the flash, `weapon` when Glint turned into the sword, `air_dash` after that line. Do what the old beats did there, with the same popups if there are any. If `power` or `weapon` has nothing to unlock in the game, ignore it.
- **Translation:** the lines are in `intro_scene.gd`. If the project has translation keys, move them there and keep the words.
- **Story glow:** turn on the gold outline (`glow_outline_alpha`) on both from the start of the line "Wait, what's happening?!" until the flash. Everything else of the power moment is in `story_power.gd`. Remove the old flat pulse only there.
- **Weapon:** she has no weapon in these scenes. If she already holds one, put it away first.
- **Scarf and ponytail:** add `elana/head_positions.json` to `bob`, like in the earlier packs (x and y of her head in every frame, looking right). When she floats up, her sprite moves, so they come along.

## What is in it

- `intro_scene.gd`: the lines and the acting
- `story_power.gd`: the energy, the floating and the burst. It waits at full strength until the player clicks on
- `stone/stone_face.gd`: his eyes and glowing cracks, on top of his picture. Made for the 34x48 picture
- `elana/`: 15 poses, 46x27 a frame, in the same place as her idle
- `glint/`: shocked, scared, asleep while she pets him, and a sword for the short flicker. If the game has a picture of his sword form, use that one instead

Filter Nearest, no mipmaps, no compression.

**Keep this:** the thin pink thread in the energy and the moment his eyes turn pink behind her back are on purpose. Do not explain them in the game.

## Check when done

1. Play all three scenes reading slowly, and again clicking as fast as possible.
2. Her feet stay on the floor, also kneeling, and she does not jump to the side when she turns.
3. Her hand touches the wall, Glint's head and the stone.
4. After each scene: normal idle, Glint follows again, she can move.
5. Save and load after each scene: it does not play again, and she keeps the air dash.
