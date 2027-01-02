class_name GlintTransform
extends Node2D
# Glint becomes light, flies into Elana, she glows, and then she holds the weapon. And the other way round.
# Everything is math. It reads the sprites Elana shows at that moment, so it works with every weapon and every pose.

signal finished

enum Kind { NONE, TO_WEAPON, TO_GLINT, SWAP }

@export var elana_sprites: Array[Node2D] = []      # every Sprite2D or AnimatedSprite2D that shows Elana and her weapon
@export var elana_swings: Array[Swing] = []        # assets/elana_new -- her scarf and ponytail, so they glow with her
@export var glint_sprite: CanvasItem               # hidden while he is light
@export var elana_middle := Vector2(0, -11)        # from Elana's origin to her chest, in art pixels
@export var glint_middle := Vector2.ZERO           # from Glint's origin to the middle of his face, in art pixels
@export var pixel_size := 1.0                      # size of one art pixel in the world. 3 if the sprites are scaled by 3
@export_range(0.25, 3.0, 0.05) var speed := 1.0    # 2 = twice as fast
@export var fly_speed := 420.0                     # art pixels per second. Only matters when he is far away
@export var fly_longest := 0.6                     # seconds, even from the other end of the map
@export var color := Color("43dbee")               # set this to Glint's color of the moment
@export_range(0.0, 3.0, 0.05) var brightness := 1.0

const WHITE_HOT := Color("ecffff")
const GLOW_IN := 0.07
const GLOW_HOLD := 0.05
const GLOW_OUT := 0.16
const FLY_SHORTEST := 0.13
const BALL := 6.0
const FLASH := preload("glint_flash.gdshader")
const RINGS := [Vector2(1.0, 0.14), Vector2(0.7, 0.2), Vector2(0.45, 0.26)]
const LIGHT_SIZE := 30

static var _light_texture: ImageTexture

var kind := Kind.NONE
var _t := 0.0
var _fly := 0.0
var _from := Vector2.ZERO
var _elana: Node2D
var _glint: Node2D
var _swap := Callable()
var _swapped := true
var _trail: PackedVector2Array = []
var _burst := 9.0
var _edge: Node2D
var _tint: Node2D
var _fx: Node2D
var _light: PointLight2D

func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO
	z_as_relative = false
	process_priority = 90                          # after Elana and Glint moved
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var shape := ShaderMaterial.new()
	shape.shader = FLASH
	var plain := CanvasItemMaterial.new()
	plain.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_edge = _layer(_draw_edge, shape)
	_tint = _layer(_draw_tint, shape)
	_fx = _layer(_draw_fx, plain)
	_light = PointLight2D.new()
	_light.texture = _make_light()
	_light.texture_scale = pixel_size
	_light.visible = false
	add_child(_light)
	set_process(false)

# --- what the game calls ---

# from: where he starts, in world coordinates. swap: gives Elana the weapon. It is called once, while the glow hides her.
func to_weapon(elana: Node2D, from: Vector2, swap: Callable) -> void:
	_begin(Kind.TO_WEAPON, elana, null, swap)
	_from = from
	_fly = clampf(from.distance_to(_chest()) / pixel_size / fly_speed, FLY_SHORTEST, fly_longest)
	if glint_sprite:
		glint_sprite.visible = false
		# assets/elana_and_glint -- never leaves a turn/fall smear frozen on
		# him mid-flight the instant he becomes a weapon.
		glint_sprite.stop_smear()

# swap: takes the weapon away. Glint can already move, the light flies to wherever he is.
func to_glint(elana: Node2D, glint: Node2D, swap: Callable) -> void:
	_begin(Kind.TO_GLINT, elana, glint, swap)
	_fly = clampf(glint.global_position.distance_to(_chest()) / pixel_size / fly_speed, FLY_SHORTEST, fly_longest)
	if glint_sprite:
		glint_sprite.visible = false
		glint_sprite.stop_smear()

# from one weapon to another: only the glow
func swap_weapon(elana: Node2D, swap: Callable) -> void:
	_begin(Kind.SWAP, elana, null, swap)
	_fly = 0.0

# She has to attack or gets hit: the swap happens now, the rest is only for show.
func hurry() -> void:
	_do_swap()

# Stops at once. The swap still happens, so the game is never stuck between two states.
func cancel() -> void:
	if kind != Kind.NONE:
		_end()

func is_running() -> bool:
	return kind != Kind.NONE

# --- the rest ---

func _begin(k: Kind, elana: Node2D, glint: Node2D, swap: Callable) -> void:
	cancel()
	kind = k
	_elana = elana
	_glint = glint
	_swap = swap
	_swapped = false
	_t = 0.0
	_burst = 9.0
	_trail.clear()
	_light.visible = true
	set_process(true)

func _do_swap() -> void:
	if _swapped:
		return
	_swapped = true
	if _swap.is_valid():
		_swap.call()

func _end() -> void:
	_do_swap()
	if glint_sprite and kind == Kind.TO_GLINT:
		glint_sprite.visible = true
	for s in elana_swings:
		s.glow = 0.0
	kind = Kind.NONE
	_light.visible = false
	set_process(false)
	for layer in [_edge, _tint, _fx]:
		layer.queue_redraw()
	finished.emit()

func _process(delta: float) -> void:
	if not is_instance_valid(_elana) or (kind == Kind.TO_GLINT and not is_instance_valid(_glint)):
		_end()
		return
	_t += delta * speed
	_burst += delta * speed
	if not _swapped and _t >= _glow_start() + GLOW_IN + GLOW_HOLD * 0.5:
		_do_swap()
		if kind != Kind.TO_GLINT:
			_burst = 0.0
	if _t >= _length():
		_end()
		return
	var g := _glow()
	for s in elana_swings:
		s.glow = g
		s.glow_color = color.lerp(WHITE_HOT, 0.4 + 0.6 * g)
	var ball := _ball()
	if ball.z > 0.0:
		_trail.append(Vector2(ball.x, ball.y))
		if _trail.size() > 7:
			_trail.remove_at(0)
	elif _trail.size() > 0:
		_trail.remove_at(0)
	var at := Vector2(ball.x, ball.y) if ball.z > 0.0 and g < 0.5 else _chest()
	_light.global_position = _snap(at)
	_light.color = Color(color.r * 0.5, color.g * 1.1, color.b * 1.3)
	_light.energy = brightness * maxf(g * 1.5, 1.0 if ball.z > 0.0 else 0.0)
	_place_layers()
	for layer in [_edge, _tint, _fx]:
		layer.queue_redraw()

func _glow_start() -> float:
	return maxf(0.0, _fly - 0.04) if kind == Kind.TO_WEAPON else 0.0

func _ball_start() -> float:
	return 0.0 if kind == Kind.TO_WEAPON else GLOW_IN + GLOW_HOLD

func _length() -> float:
	var glow_end := _glow_start() + GLOW_IN + GLOW_HOLD + GLOW_OUT
	return maxf(glow_end, _ball_start() + _fly + 0.02) + (0.12 if kind != Kind.TO_GLINT else 0.0)

# 0 to 1: how much Elana glows
func _glow() -> float:
	var t := _t - _glow_start()
	return smoothstep(0.0, GLOW_IN, t) * (1.0 - smoothstep(GLOW_IN + GLOW_HOLD, GLOW_IN + GLOW_HOLD + GLOW_OUT, t))

# where the ball of light is (x, y) and how big (z). z is 0 when there is none
func _ball() -> Vector3:
	var u := (_t - _ball_start()) / maxf(_fly, 0.001)
	if kind == Kind.SWAP or u < 0.0 or u > 1.0:
		return Vector3.ZERO
	var a := _from if kind == Kind.TO_WEAPON else _chest()
	var b := _chest() if kind == Kind.TO_WEAPON else _face()
	var k := u * u * (3.0 - 2.0 * u)
	var p := a.lerp(b, k)
	p.y -= sin(k * PI) * (7.0 + minf(a.distance_to(b) / pixel_size * 0.08, 24.0)) * pixel_size
	var far := k if kind == Kind.TO_WEAPON else 1.0 - k
	return Vector3(p.x, p.y, maxf(1.5, BALL * (1.0 - smoothstep(0.0, 0.6, far) * 0.72)))

func _chest() -> Vector2:
	return _elana.global_position + elana_middle * pixel_size

func _face() -> Vector2:
	return _glint.global_position + glint_middle * pixel_size

func _snap(p: Vector2) -> Vector2:
	return (p / pixel_size).round() * pixel_size

func _dot(p: Vector2, c: Color) -> void:
	_fx.draw_rect(Rect2((p / pixel_size).floor() * pixel_size, Vector2.ONE * pixel_size), c)

func _draw_fx() -> void:
	if kind == Kind.NONE:
		return
	for i in _trail.size():
		var age := _trail.size() - i
		if age > 1:
			var wobble := Vector2(sin(i * 2.1 + _t * 9.0), cos(i * 1.7 + _t * 7.0)) * pixel_size
			_dot(_trail[i] + wobble, WHITE_HOT if age < 4 else color)
	var ball := _ball()
	if ball.z > 0.0:
		var c := _snap(Vector2(ball.x, ball.y)) / pixel_size
		var n := int(ceil(ball.z)) + 1
		for y in range(-n, n + 1):
			for x in range(-n, n + 1):
				var d := Vector2(x, y).length()
				if d <= ball.z:
					_dot((c + Vector2(x, y)) * pixel_size, WHITE_HOT if d <= ball.z - 1.0 else color)
	var v := _burst / 0.24
	if v < 1.0:
		var c := (_chest() / pixel_size).round()
		if v < 0.75:                                           # the ring
			var r := 9.0 + v * 13.0
			for i in 96:
				var a := i / 96.0 * TAU
				_dot((c + Vector2(cos(a), sin(a)) * r) * pixel_size, Color(color, 0.7 * (1.0 - v)))
		for i in 8:                                            # the sparks
			var a := i * PI / 4.0 + 0.3
			var d := 6.0 + 13.0 * (1.0 - (1.0 - v) * (1.0 - v))
			if v < 0.55 + 0.09 * (i % 5):
				_dot((c + Vector2(cos(a) * d, sin(a) * d * 0.95 - 3.0 * v)) * pixel_size, WHITE_HOT if v < 0.4 else color)

func _draw_edge() -> void:
	var g := _glow() if kind != Kind.NONE else 0.0
	if g < 0.05:
		return
	for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		_shape(_edge, d * pixel_size, Color(color, g))

func _draw_tint() -> void:
	var g := _glow() if kind != Kind.NONE else 0.0
	g = roundf(g * 6.0) / 6.0
	if g > 0.0:
		_shape(_tint, Vector2.ZERO, Color(color.lerp(WHITE_HOT, 0.4 + 0.6 * g), g * 0.94))

# draws what Elana's sprites show right now, moved a little, in one color
func _shape(on: Node2D, shift: Vector2, c: Color) -> void:
	for s in elana_sprites:
		if not is_instance_valid(s) or not s.is_visible_in_tree():
			continue
		var tex: Texture2D
		var region := Rect2()
		var centered := true
		var off := Vector2.ZERO
		var flip := Vector2.ONE
		if s is Sprite2D:
			tex = s.texture
			if tex == null:
				continue
			region = s.region_rect if s.region_enabled else Rect2(Vector2.ZERO, tex.get_size())
			var cell := region.size / Vector2(s.hframes, s.vframes)
			region = Rect2(region.position + Vector2(s.frame_coords) * cell, cell)
		elif s is AnimatedSprite2D:
			if s.sprite_frames == null or not s.sprite_frames.has_animation(s.animation):
				continue
			tex = s.sprite_frames.get_frame_texture(s.animation, s.frame)
			if tex == null:
				continue
			region = Rect2(Vector2.ZERO, tex.get_size())
		else:
			continue
		centered = s.centered
		off = s.offset
		flip = Vector2(-1 if s.flip_h else 1, -1 if s.flip_v else 1)
		var at := off - (region.size * 0.5 if centered else Vector2.ZERO)
		var x := s.global_transform
		x.origin += shift
		if flip != Vector2.ONE:                                # mirror inside its own box
			var mid := at + region.size * 0.5
			x = x * Transform2D(Vector2(flip.x, 0), Vector2(0, flip.y), mid - mid * flip)
		on.draw_set_transform_matrix(x)
		on.draw_texture_rect_region(tex, Rect2(at, region.size), region, c)
	on.draw_set_transform_matrix(Transform2D.IDENTITY)

func _layer(draw: Callable, mat: Material) -> Node2D:
	var n := Node2D.new()
	n.material = mat
	n.z_as_relative = false
	n.draw.connect(draw)
	add_child(n)
	return n

# the edge goes right behind Elana, the tint and the light right in front of her
func _place_layers() -> void:
	var low := 4096
	var high := -4096
	for s in elana_sprites:
		if is_instance_valid(s):
			var z := _real_z(s)
			low = mini(low, z)
			high = maxi(high, z)
	_edge.z_index = clampi(low - 1, -4096, 4096)
	_tint.z_index = clampi(high + 1, -4096, 4096)
	_fx.z_index = clampi(high + 2, -4096, 4096)

func _real_z(n: CanvasItem) -> int:
	var z := 0
	var at: Node = n
	while at is CanvasItem:
		z += at.z_index
		if not at.z_as_relative:
			break
		at = at.get_parent()
	return z

static func _make_light() -> ImageTexture:
	if _light_texture == null:
		var img := Image.create(LIGHT_SIZE * 2, LIGHT_SIZE * 2, false, Image.FORMAT_RGBA8)
		for y in LIGHT_SIZE * 2:
			for x in LIGHT_SIZE * 2:
				var d := Vector2(x + 0.5 - LIGHT_SIZE, y + 0.5 - LIGHT_SIZE).length()
				var a := 0.0
				for ring: Vector2 in RINGS:
					var r := ring.x * LIGHT_SIZE
					if d < r - 2.0 or (d < r and (x + y) % 2 == 0):
						a += ring.y
				img.set_pixel(x, y, Color(1, 1, 1, a))
		_light_texture = ImageTexture.create_from_image(img)
	return _light_texture
