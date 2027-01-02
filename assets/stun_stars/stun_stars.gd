class_name StunStars
extends Node2D
# Small stars with trails that circle above a stunned enemy.
#   stars.start(2.0)   # seconds. Calling it again starts the time over
#   stars.stop()

@export var sprite: Node2D          # the enemy's Sprite2D or AnimatedSprite2D
@export var gap := 4.0              # pixels between the head and the stars
@export var move := Vector2.ZERO    # moves the stars, in pixels of the enemy's art. For heads that are not on top
@export var width := 0.0            # half the width of the circle. 0 = by the size of the enemy
@export var turn_time := 3.6        # seconds for one full circle
@export var count_down := false     # true: a star goes out as the stun runs down

const BIG := ["..y..", "yywyy", ".yyy.", ".y.y."]
const SMALL := [".d.", "ddd", ".d."]
const COLORS := {"d": Color("a86c1c"), "y": Color("ffce40"), "w": Color("ffface")}
const EDGE := Color("1c100a")
const TRAIL: Array[Color] = [Color("c88c28"), Color("82521e"), Color("5c381a")]

static var _boxes := {}

var _left := 0.0
var _full := 1.0
var _angle := 0.0
var _step := -1
var _mid := Vector2.ZERO            # in pixels of the enemy's own art
var _wide := 9.0

func _ready() -> void:
	hide()
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED   # stays bright in the dark
	material = m

func start(seconds: float) -> void:
	_full = maxf(seconds, 0.01)
	_left = _full
	_find_head()
	show()
	queue_redraw()

func stop() -> void:
	_left = 0.0
	hide()

func _process(delta: float) -> void:
	if not visible:
		return
	_left -= delta
	if _left <= 0.0 or not is_instance_valid(sprite):
		stop()
		return
	# Same place, size and turn as the enemy's sprite, so the pixels match.
	global_transform = sprite.global_transform
	_angle = fposmod(_angle + delta * TAU / turn_time, TAU)
	var step := int(_angle * 40.0)
	if step != _step:
		_step = step
		queue_redraw()

func _draw() -> void:
	var stars := 3
	if count_down:
		stars = clampi(ceili(_left / _full * 3.0), 1, 3)
	var high := clampf(_wide * 0.27, 2.0, 5.0)
	var order: Array[float] = []
	for i in stars:
		order.append(_angle + i * TAU / 3.0)
	order.sort_custom(func(a, b): return sin(a) < sin(b))   # the ones behind first
	for a in order:
		var steps := int(_wide * 1.6)
		for q in range(steps, 0, -1):
			_dot(_spot(a - q * 0.86 / _wide, high), TRAIL[mini(q * 3 / (steps + 1), 2)])
	for a in order:
		if sin(a) > -0.25:
			_star(BIG, _spot(a, high) - Vector2(2, 2), true)
		else:
			_star(SMALL, _spot(a, high) - Vector2(1, 1), false)

func _spot(a: float, high: float) -> Vector2:
	return (_mid + Vector2(cos(a) * _wide, sin(a) * high)).round()

func _dot(p: Vector2, c: Color) -> void:
	draw_rect(Rect2(p, Vector2.ONE), c)

func _star(art: Array, at: Vector2, edge: bool) -> void:
	for pass_i in 2:
		for y in art.size():
			for x in art[y].length():
				var k: String = art[y][x]
				if k == ".":
					continue
				if pass_i == 1:
					_dot(at + Vector2(x, y), COLORS[k])
				elif edge:
					for n in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
						_dot(at + Vector2(x, y) + n, EDGE)

# Looks at the current picture of the enemy to find the top of its head and its size.
func _find_head() -> void:
	var tex: Texture2D = null
	if sprite is AnimatedSprite2D and sprite.sprite_frames != null:
		tex = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	elif sprite is Sprite2D:
		tex = sprite.texture
	if tex == null:
		push_warning("StunStars: set 'sprite' to the enemy's Sprite2D or AnimatedSprite2D")
		return
	var full := tex.get_size()
	var region := Rect2(Vector2.ZERO, full)
	if sprite is Sprite2D:
		if sprite.region_enabled:
			region = sprite.region_rect
		region.size /= Vector2(sprite.hframes, sprite.vframes)
		region.position += region.size * Vector2(sprite.frame_coords)
		full = region.size
	var shift := Vector2.ZERO
	if tex is AtlasTexture:
		region.position += tex.region.position
		if sprite is AnimatedSprite2D:
			region.size = tex.region.size
			shift = tex.margin.position
		tex = tex.atlas
	var key := [tex.get_rid(), region]
	if not _boxes.has(key):
		var im := tex.get_image()
		if im == null:
			return
		if im.is_compressed():
			im.decompress()
		im = im.get_region(Rect2i(region))
		var used := Rect2(im.get_used_rect())
		# The head is the top part: take the middle of the top quarter.
		var top := Rect2(im.get_region(Rect2i(0, int(used.position.y), im.get_width(), maxi(int(used.size.y * 0.25), 1))).get_used_rect())
		_boxes[key] = [used, top.get_center().x]
	var box: Rect2 = _boxes[key][0]
	var x: float = _boxes[key][1] + shift.x
	var y: float = box.position.y + shift.y
	if sprite.flip_h:
		x = full.x - x
	var origin: Vector2 = sprite.offset - (full / 2.0 if sprite.centered else Vector2.ZERO)
	_wide = width if width > 0.0 else clampf(box.size.x * 0.32, 7.0, 20.0)
	var by := Vector2(-move.x if sprite.flip_h else move.x, move.y)
	_mid = origin + by + Vector2(x - 0.5, y - gap - clampf(_wide * 0.27, 2.0, 5.0))
