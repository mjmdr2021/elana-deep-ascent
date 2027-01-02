class_name HollowscaleShell
extends Node2D
# Shell of the Hollowscale buff. It follows Elana's sprite.
# Only the look is here. The game decides when the shell blocks a hit and when it is ready again.

@export var body: Node2D            # Sprite2D or AnimatedSprite2D
@export var swings: Array[Node2D] = []   # her Scarf and Ponytail (swing.gd), so the line goes around them too
@export var shimmer_every := 3.0    # seconds between shimmers

const SHADER := preload("hollowscale.gdshader")
const PAD := 14.0
const SWEEP_TIME := 0.55
const GROW_TIME := 0.45
const PIECE_COLORS: Array[Color] = [Color("ebfff5"), Color("92dec4"), Color("46b09c"), Color("1c6268")]

static var _seen := {}              # shape of each frame: used box, and the outline points
var _mat := ShaderMaterial.new()
var _shell: Quad
var _bits: Pieces
var _on := false
var _grow := 0.0
var _flash := 0.0
var _clock := 0.0
var _box := Rect2()
var _points: PackedVector2Array
var _extra: Image
var _extra_tex: ImageTexture
var _was := PackedInt32Array()

# Ready to block. It grows from her feet up. instant = true shows it at once, for loading a save.
func show_shell(instant := false) -> void:
	if _on:
		return
	_on = true
	_grow = 1.0 if instant else 0.0
	_clock = -GROW_TIME if not instant else 0.0

# It blocked a hit: flash, then the pieces fly off.
func break_shell() -> void:
	if not _on:
		return
	_on = false
	_grow = 1.0
	_flash = 0.07
	_bits.burst(_points, _box.get_center())

# Buff removed. No pieces.
func hide_shell() -> void:
	_on = false
	_grow = 0.0
	_flash = 0.0

func _init() -> void:
	_mat.shader = SHADER
	_mat.set_shader_parameter("pad", PAD)
	_shell = Quad.new()
	_shell.material = _mat
	_bits = Pieces.new()
	add_child(_shell)

func _ready() -> void:
	# The pieces fly in front of her.
	get_parent().add_child.call_deferred(_bits)

func _exit_tree() -> void:
	if is_instance_valid(_bits) and _bits.get_parent() == null:
		_bits.free()

func _process(delta: float) -> void:
	_clock += delta
	if _on:
		_grow = minf(1.0, _grow + delta / GROW_TIME)
	elif _flash > 0.0:
		_flash -= delta
	else:
		_grow = 0.0
	_follow()
	_mat.set_shader_parameter("grow", _grow)
	_mat.set_shader_parameter("flash", 1.0 if _flash > 0.0 and not _on else 0.0)
	# The shimmer runs once right after it is ready, then every few seconds.
	var t := fposmod(_clock, shimmer_every) if _on and _clock >= 0.0 else 99.0
	var from := _box.position.x - 9.0
	var to := _box.end.x + _box.size.y * 0.7 + 12.0
	_mat.set_shader_parameter("sweep", lerpf(from, to, t / SWEEP_TIME) if t < SWEEP_TIME else -999.0)
	var s := t - SWEEP_TIME * 0.75
	_mat.set_shader_parameter("star_size", 0.0 if s < 0.0 or s > 0.4 else (3.6 if s > 0.1 and s < 0.27 else 1.6))

func _follow() -> void:
	var tex: Texture2D = null
	if is_instance_valid(body) and body.is_visible_in_tree():
		if body is AnimatedSprite2D:
			if body.sprite_frames != null and body.sprite_frames.has_animation(body.animation):
				tex = body.sprite_frames.get_frame_texture(body.animation, body.frame)
		elif body is Sprite2D:
			tex = body.texture
	_shell.visible = tex != null
	if tex == null:
		return
	var full := tex.get_size()
	var region := Rect2(Vector2.ZERO, full)
	if body is Sprite2D:
		if body.region_enabled:
			region = body.region_rect
		region.size /= Vector2(body.hframes, body.vframes)
		region.position += region.size * Vector2(body.frame_coords)
		full = region.size
	var shift := Vector2.ZERO
	if tex is AtlasTexture:
		var a := tex as AtlasTexture
		region.position += a.region.position
		if body is AnimatedSprite2D:
			region.size = a.region.size
			shift = a.margin.position
		tex = a.atlas
	var look: Array = _shape(tex, region)
	_box = look[0]
	_box.position += shift
	if body.flip_h:
		_box.position.x = full.x - _box.end.x
	if body.flip_v:
		_box.position.y = full.y - _box.end.y
	_points = PackedVector2Array()
	for q: Vector2 in look[1]:
		q += shift
		_points.append(Vector2(full.x - 1.0 - q.x if body.flip_h else q.x, full.y - 1.0 - q.y if body.flip_v else q.y))
	var mid := _box.get_center()
	_mat.set_shader_parameter("sheet", tex)
	_mat.set_shader_parameter("region", Vector4(region.position.x, region.position.y, region.size.x, region.size.y))
	_mat.set_shader_parameter("shift", shift)
	_mat.set_shader_parameter("frame_size", full)
	_mat.set_shader_parameter("box", Vector4(mid.x, mid.y, _box.size.x / 2.0, _box.size.y / 2.0))
	_mat.set_shader_parameter("flip", Vector2(body.flip_h, body.flip_v))
	# The sparkle sits on the right side of her head.
	var best := Vector2(-99, -99)
	for q in _points:
		if absf(q.y - (_box.position.y + 3.0)) < 0.5 and q.x > best.x:
			best = q
	_mat.set_shader_parameter("star", best.floor())
	var at: Vector2 = body.offset - (full / 2.0 if body.centered else Vector2.ZERO)
	_put_swings(at, full)
	_shell.global_transform = body.global_transform
	_shell.set_rect(Rect2(at - Vector2(PAD, PAD), full + Vector2(PAD, PAD) * 2.0))
	if _bits.is_inside_tree() and not _bits.busy():
		_bits.global_transform = body.global_transform
		_bits.origin = at

# Marks the pixels of the scarf and ponytail in a small picture, which the shader adds to her shape.
func _put_swings(at: Vector2, full: Vector2) -> void:
	if swings.is_empty():
		return
	var size := Vector2i(full + Vector2(PAD, PAD) * 2.0)
	var from_world := body.global_transform.affine_inverse()
	var now := PackedInt32Array([size.x, size.y])
	for s in swings:
		if is_instance_valid(s) and s.is_visible_in_tree():
			for w in s.covered():
				var c := Vector2i((from_world * w - at + Vector2(PAD + 0.01, PAD + 0.01)).floor())
				if c.x >= 0 and c.y >= 0 and c.x < size.x and c.y < size.y:
					now.append(c.y * size.x + c.x)
					if now.size() % 2 == 0:
						_points.append(Vector2(c) - Vector2(PAD, PAD))     # pieces fly off here too when it breaks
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
		_mat.set_shader_parameter("extra", _extra_tex)
		_mat.set_shader_parameter("has_extra", true)
	else:
		_extra_tex.update(_extra)

# The part of the frame that has something drawn in it, and points just outside its left and right side.
func _shape(tex: Texture2D, region: Rect2) -> Array:
	var key := [tex.get_rid(), region]
	if not _seen.has(key):
		var used := Rect2(Vector2.ZERO, region.size)
		var pts := PackedVector2Array()
		var im := tex.get_image()
		if im != null:
			if im.is_compressed():
				im.decompress()
			im = im.get_region(Rect2i(region))
			used = Rect2(im.get_used_rect())
			for y in range(int(used.position.y), int(used.end.y)):
				var l := -1
				var r := -1
				for x in range(int(used.position.x), int(used.end.x)):
					if im.get_pixel(x, y).a > 0.5:
						if l < 0:
							l = x
						r = x
				if l >= 0:
					pts.append(Vector2(l - 1, y))
					pts.append(Vector2(r + 1, y))
			for x in range(int(used.position.x), int(used.end.x), 2):
				pts.append(Vector2(x, used.position.y - 1))
		_seen[key] = [used, pts]
	return _seen[key]


class Quad extends Node2D:
	static var white: ImageTexture
	var rect := Rect2()

	func _init() -> void:
		if white == null:
			var im := Image.create(1, 1, false, Image.FORMAT_RGBA8)
			im.fill(Color.WHITE)
			white = ImageTexture.create_from_image(im)

	func set_rect(r: Rect2) -> void:
		if r != rect:
			rect = r
			queue_redraw()

	func _draw() -> void:
		draw_texture_rect(white, rect, false)


class Pieces extends Node2D:
	var origin := Vector2.ZERO
	var _list := []
	var _t := 0.0

	func busy() -> bool:
		return not _list.is_empty()

	func burst(points: PackedVector2Array, mid: Vector2) -> void:
		_list.clear()
		_t = 0.0
		for i in points.size():
			if i % 2 == 1 and randf() < 0.35:
				continue
			var q := points[i]
			var way := (q - mid) * Vector2(3.4, 1.9) + Vector2(randf_range(-12, 12), randf_range(-22, 4))
			_list.append([q, way, randf_range(0.3, 0.7), PIECE_COLORS[randi() % 4], Vector2(1 + randi() % 2, 1 + randi() % 2)])
		queue_redraw()

	func _process(delta: float) -> void:
		if _list.is_empty():
			return
		_t += delta
		if _t > 0.75:
			_list.clear()
		queue_redraw()

	func _draw() -> void:
		var k := _t - 0.06
		if k < 0.0:
			return
		for b in _list:
			if k > b[2]:
				continue
			var at: Vector2 = (b[0] + b[1] * k + Vector2(0, 60.0 * k * k)).floor()
			draw_rect(Rect2(origin + at, b[4] if k < b[2] * 0.6 else Vector2.ONE), PIECE_COLORS[0] if k < 0.08 else b[3])
