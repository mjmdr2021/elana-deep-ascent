# Hollowfang turns to golden dust after his death

For Claude Code. His dead body should not stay in the room. After his death animation he lies still for a moment, then turns to golden dust from his head to his tail, and the room is empty.

The code below is finished and tested in Godot 4.3 on his real last death frame, looking left and right. **Copy it exactly, do not redesign it.** His death animation itself stays as it is.

**Look first** at how his death works now (`hollowfang.gd`, `HollowfangDeathArt`), and what happens after it: drops, exit, saving, music. Then do the steps. If something does not fit, ask me before you change it.

## 1. Make two files

Both in `res://assets/turn_to_dust/`.

### `turn_to_dust.gdshader`

```glsl
shader_type canvas_item;
// Dissolves one frame of a sprite sheet from one end to the other, with a golden edge.
uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0);   // the frame on the sheet, in pixels: x, y, width, height
uniform vec2 ends = vec2(0.0, 1.0);               // where the body starts and ends inside the frame, in pixels
uniform float front = -1.0;                       // 0 to 1: how far it is dissolved
uniform bool from_right = true;
uniform vec3 gold : source_color = vec3(1.0, 0.84, 0.5);

float hash(vec2 p) {
	vec3 a = fract(vec3(p.xyx) * 0.1031);
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

void fragment() {
	vec2 p = floor(UV / TEXTURE_PIXEL_SIZE - region.xy);
	float along = (p.x - ends.x) / max(ends.y - ends.x, 1.0);
	along = from_right ? 1.0 - along : along;
	float left = along * 0.8 + hash(p) * 0.14 + hash(floor(p / 5.0)) * 0.06 - front;
	if (left < 0.0) {
		COLOR.a = 0.0;
	} else {
		COLOR.rgb = mix(COLOR.rgb, gold, 0.85 * clamp(1.0 - left / 0.05, 0.0, 1.0));
	}
}
```

### `turn_to_dust.gd`

```gdscript
class_name TurnToDust
extends Node2D
# Turns the frame a Sprite2D shows into golden dust. All math.
#   await TurnToDust.start(sprite, 3.0).finished

signal finished

const RISE := 1.5                     # how long the longest speck flies, in seconds
const MAX_SPECKS := 1100
const COLORS: Array[Color] = [Color("fff0c0"), Color("ffd27a"), Color("f0b26e"), Color("c98850")]

var _mat := ShaderMaterial.new()
var _seconds := 3.0
var _t := 0.0
var _specks: Array = []

static func start(sprite: Sprite2D, seconds := 3.0, from_right := true) -> TurnToDust:
	var d := TurnToDust.new()
	d._seconds = seconds
	d._prepare(sprite, from_right)
	sprite.add_child(d)
	return d

func _prepare(sprite: Sprite2D, from_right: bool) -> void:
	var size := Vector2i(sprite.texture.get_width() / sprite.hframes, sprite.texture.get_height() / sprite.vframes)
	var corner := sprite.frame_coords * size
	var image := sprite.texture.get_image()
	if image.is_compressed():
		image.decompress()
	image = image.get_region(Rect2i(corner, size))
	var used := image.get_used_rect()
	_mat.shader = preload("turn_to_dust.gdshader")
	_mat.set_shader_parameter("region", Vector4(corner.x, corner.y, size.x, size.y))
	_mat.set_shader_parameter("ends", Vector2(used.position.x, used.end.x))
	_mat.set_shader_parameter("from_right", from_right)
	_mat.set_shader_parameter("front", -1.0)
	sprite.material = _mat
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = glow
	var at := sprite.offset - (Vector2(size) / 2.0 if sprite.centered else Vector2.ZERO)
	var tries := 0
	while _specks.size() < MAX_SPECKS and tries < MAX_SPECKS * 12:
		tries += 1
		var p := Vector2i(randi_range(used.position.x, used.end.x - 1), randi_range(used.position.y, used.end.y - 1))
		if image.get_pixelv(p).a < 0.5:
			continue
		var along := float(p.x - used.position.x) / used.size.x
		if from_right:
			along = 1.0 - along
		var x := float(size.x - 1 - p.x) if sprite.flip_h else float(p.x)
		_specks.append({
			p = at + Vector2(x, p.y), born = (along * 0.8 + randf() * 0.2) * _seconds,
			life = randf_range(0.5, RISE), up = randf_range(18.0, 52.0), side = randf_range(-8.0, 16.0),
			ph = randf() * TAU, big = randf() < 0.22})

func _process(delta: float) -> void:
	_t += delta
	_mat.set_shader_parameter("front", _t / _seconds)
	queue_redraw()
	if _t >= _seconds + RISE:
		finished.emit()
		queue_free()

func _draw() -> void:
	for s in _specks:
		var u: float = (_t - s.born) / s.life
		if u <= 0.0 or u >= 1.0:
			continue
		var p: Vector2 = s.p + Vector2(s.side * u + 2.5 * sin(u * 6.0 + s.ph), -s.up * (0.35 * u + 0.65 * u * u) * s.life)
		var c := COLORS[mini(int(u * 4.0), 3)]
		c.a = 1.0 if u < 0.6 else 1.0 - (u - 0.6) / 0.4
		var w := 2.0 if s.big and u < 0.5 else 1.0
		draw_rect(Rect2(p.floor(), Vector2(w, w)), c)
```

## 2. Use it on Hollowfang

`death_art` is the `HollowfangDeathArt` node. It is a `Sprite2D` and the tail is already in its pictures.

```gdscript
death_art.die()
await death_art.died
await get_tree().create_timer(1.2, false).timeout      # he lies still
await TurnToDust.start(death_art, 3.0).finished        # about 4.5 seconds until the last speck is gone
# now remove Hollowfang completely
```

- Call it on the node that really shows the last death frame. If he is mirrored with `flip_h` or a negative scale, it still starts at his head.
- At `died`, turn off everything of him that can still touch Elana: hurtbox, attacks, collision.
- Drops, opening the exit and saving "Hollowfang is dead" happen at `died`, or where they happen now if that is earlier. **Do not wait for the dust with them**, so nothing is lost if the player leaves or quits early.
- The player can move while he turns to dust.
- After the dust: `queue_free()` all of him, body, tail and helpers.

## 3. When she comes back later

If he is dead in the save, the room is empty from the start. Remove every use of `lie_dead()` and anything else that puts his body back. The function itself can stay.

## Check when done

1. Kill him looking left and looking right: the dust starts at his head both times.
2. Nothing of him is left: no tail, no invisible wall, no damage.
3. Drops and exit work, also when she leaves during the dust.
4. Leave and come back, and load a save: the room is empty.
5. No errors in the output.

It also works on any other `Sprite2D`. Do not add it to other monsters unless I ask.
