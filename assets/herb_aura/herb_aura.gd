class_name HerbAura
extends Node2D
# Pixel aura that follows Elana's sprite, and her weapon once the skill is unlocked.
# Must be drawn before (behind) both sprites, so keep it above them in the scene tree.
# Wind and electricity also pass in front of her. The script adds that layer after the sprites by itself.

@export var body: Node2D      # Sprite2D or AnimatedSprite2D
@export var weapon: Node2D    # Sprite2D or AnimatedSprite2D
@export var light: PointLight2D   # optional
@export var swings: Array[Node2D] = []   # her Scarf and Ponytail (swing.gd), so the aura goes around them too

const SHADER := preload("herb_aura.gdshader")
const PAD := 16.0

# Change numbers here to tune a herb. What they do is explained in the shader.
const HERBS := {
	"fire_bloom": {style = 0, outer = "9e2810", middle = "e45c18", inner = "ffbe40", up = 0.66, rough = 0.62, fps = 8.0, bits = 0.006},
	"frost_fruits": {style = 1, outer = "2c5fae", middle = "6fb4ee", inner = "e6f8ff", up = 0.95, rough = 0.95, grain = 2.8, fps = 9.0, rise = 0.07, bits = 0.009, bit_rise = -1.0},
	"elec_coral": {style = 2, outer = "a87410", middle = "ffd93c", inner = "fffbd0", thick = 0.62, up = 0.9, rough = 0.25, fps = 10.0, bits = 0.0},
	"power_shroom": {style = 3, outer = "3f2068", middle = "6f3fa8", inner = "a673dc", thick = 1.0, up = 0.36, rough = 0.85, grain = 5.5, fps = 6.0, bits = 0.0},
	"heal_herb": {style = 4, outer = "2a6a24", middle = "5cb83c", inner = "d4f89c", up = 0.85, rough = 0.2, fps = 10.0, rise = 0.5, bits = 0.0},
	"agility_puffball": {style = 5, outer = "4a9cc0", middle = "9fe0f4", inner = "f4fdff", thick = 0.5, up = 0.95, rough = 0.12, fps = 15.0, rise = 0.12, bits = 0.0},
}
const DEFAULTS := {thick = 1.0, up = 0.7, rough = 0.6, grain = 5.0, fps = 7.0, rise = 1.0, bits = 0.004, bit_rise = 1.0}

var herb := ""
var integrated := false
var _strength := 0.0
var _goal := 0.0
var _level := 1.0
var _parts: Array[AuraPart] = []

# id is one of the names in HERBS. "" turns the aura off.
func set_herb(id: String) -> void:
	if id != "" and not HERBS.has(id):
		push_warning("HerbAura: unknown herb " + id)
		id = ""
	_goal = 1.0 if id != "" else 0.0
	herb = id
	if id == "":
		return
	var h: Dictionary = DEFAULTS.merged(HERBS[id], true)
	for p in _parts:
		for k in h:
			var v = h[k]
			for m in [p.mat, p.front_mat]:
				m.set_shader_parameter(k, Color(v) if v is String else v)
	if light:
		light.color = Color(h.middle)

# true when the skill that puts the herb into the weapon is unlocked.
func set_integrated(on: bool) -> void:
	integrated = on

# Call it when Elana switches weapon and the new one is a different node. null = no weapon.
func set_weapon(node: Node2D) -> void:
	weapon = node
	if _parts.size() == 2:
		_parts[1].target = node

# How much of the herb is left, 0 to 1. The aura gets thinner as it runs out.
func set_level(level: float) -> void:
	_level = clampf(level, 0.0, 1.0)

func _ready() -> void:
	for t in [body, weapon]:
		var p := AuraPart.new()
		p.target = t
		if _parts.is_empty():
			p.swings = swings
		add_child(p)
		_parts.append(p)
		get_parent().add_child.call_deferred(p.front)

func _process(delta: float) -> void:
	_strength = move_toward(_strength, _goal, delta * 4.0)
	var s := _strength * lerpf(0.6, 1.0, _level)
	for i in 2:
		_parts[i].follow(s if i == 0 or integrated else 0.0)
	if light:
		light.enabled = _strength > 0.0
		light.energy = light.get_meta("full_energy", 0.7) * s


func _exit_tree() -> void:
	for p in _parts:
		if is_instance_valid(p.front) and p.front.get_parent() == null:
			p.front.free()


# Draws one rectangle that the shader fills.
class Layer extends Node2D:
	static var white: ImageTexture
	var rect := Rect2()

	func _init(m: ShaderMaterial) -> void:
		material = m
		if white == null:
			var im := Image.create(1, 1, false, Image.FORMAT_RGBA8)
			im.fill(Color.WHITE)
			white = ImageTexture.create_from_image(im)

	func _draw() -> void:
		draw_texture_rect(white, rect, false)


class AuraPart extends Node2D:
	static var _boxes := {}          # remembers the shape of each frame
	var target: Node2D
	var swings: Array[Node2D] = []
	var _extra: Image
	var _extra_tex: ImageTexture
	var _was := PackedInt32Array()
	var mat := ShaderMaterial.new()
	var front_mat := ShaderMaterial.new()
	var back: Layer
	var front: Layer

	func _init() -> void:
		for m in [mat, front_mat]:
			m.shader = SHADER
			m.set_shader_parameter("pad", PAD)
		front_mat.set_shader_parameter("front", true)
		back = Layer.new(mat)
		front = Layer.new(front_mat)
		front.name = "HerbAuraFront"
		front.visible = false
		add_child(back)

	func _put(key: String, value: Variant) -> void:
		mat.set_shader_parameter(key, value)
		front_mat.set_shader_parameter(key, value)

	func follow(strength: float) -> void:
		var on := strength > 0.01 and is_instance_valid(target) and target.is_visible_in_tree()
		var tex: Texture2D = null
		if on and target is AnimatedSprite2D:
			if target.sprite_frames != null and target.sprite_frames.has_animation(target.animation):
				tex = target.sprite_frames.get_frame_texture(target.animation, target.frame)
		elif on and target is Sprite2D:
			tex = target.texture
		visible = tex != null
		front.visible = visible
		if tex == null:
			return
		var full := tex.get_size()
		var region := Rect2(Vector2.ZERO, full)
		if target is Sprite2D:
			if target.region_enabled:
				region = target.region_rect
			region.size /= Vector2(target.hframes, target.vframes)
			region.position += region.size * Vector2(target.frame_coords)
			full = region.size
		var shift := Vector2.ZERO
		if tex is AtlasTexture:
			var a := tex as AtlasTexture
			region.position += a.region.position
			if target is AnimatedSprite2D:
				region.size = a.region.size
				shift = a.margin.position
			tex = a.atlas
		var b := _box(tex, region)
		var mid := b.get_center() + shift
		if target.flip_h:
			mid.x = full.x - mid.x
		if target.flip_v:
			mid.y = full.y - mid.y
		_put("sheet", tex)
		_put("region", Vector4(region.position.x, region.position.y, region.size.x, region.size.y))
		_put("shift", shift)
		_put("frame_size", full)
		_put("box", Vector4(mid.x, mid.y, b.size.x / 2.0, b.size.y / 2.0))
		_put("flip", Vector2(target.flip_h, target.flip_v))
		_put("strength", strength)
		var at: Vector2 = target.offset - (full / 2.0 if target.centered else Vector2.ZERO)
		_put_swings(at, full)
		var r := Rect2(at - Vector2(PAD, PAD), full + Vector2(PAD, PAD) * 2.0)
		for l in [back, front]:
			l.global_transform = target.global_transform
			if l.rect != r:
				l.rect = r
				l.queue_redraw()

	# Marks the pixels of the scarf and ponytail in a small picture, which the shader adds to her shape.
	func _put_swings(at: Vector2, full: Vector2) -> void:
		if swings.is_empty():
			return
		var size := Vector2i(full + Vector2(PAD, PAD) * 2.0)
		var from_world := target.global_transform.affine_inverse()
		var now := PackedInt32Array([size.x, size.y])
		for s in swings:
			if is_instance_valid(s) and s.is_visible_in_tree():
				for w in s.covered():
					var c := Vector2i((from_world * w - at + Vector2(PAD + 0.01, PAD + 0.01)).floor())
					if c.x >= 0 and c.y >= 0 and c.x < size.x and c.y < size.y:
						now.append(c.y * size.x + c.x)
		if now == _was:
			return
		_was = now
		if _extra == null or _extra.get_size() != size:
			_extra = Image.create(size.x, size.y, false, Image.FORMAT_R8)
			_extra_tex = null
		_extra.fill(Color.BLACK)
		for i in range(2, now.size()):
			_extra.set_pixel(now[i] % size.x, now[i] / size.x, Color.WHITE)
		if _extra_tex == null:
			_extra_tex = ImageTexture.create_from_image(_extra)
			_put("extra", _extra_tex)
			_put("has_extra", true)
		else:
			_extra_tex.update(_extra)

	# The part of the frame that has something drawn in it.
	func _box(tex: Texture2D, region: Rect2) -> Rect2:
		var key := [tex.get_rid(), region]
		if not _boxes.has(key):
			var im := tex.get_image()
			var used := Rect2(Vector2.ZERO, region.size)
			if im != null:
				if im.is_compressed():
					im.decompress()
				used = Rect2(im.get_region(Rect2i(region)).get_used_rect())
			_boxes[key] = used
		return _boxes[key]
