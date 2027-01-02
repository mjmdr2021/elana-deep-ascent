class_name LevelUpEffect
extends Node2D
# Level up on Elana: light flows into her from all sides, then bursts out as a round wave with a beam and a ring on the floor.
# All math. It follows her, works with every pose and weapon, and removes itself.
#   LevelUpEffect.on(elana, elana_sprite, feet)

signal burst                             # the bright moment: good for the sound and the HUD

const WHITE := Color("fffdf0")
const LIGHT := Color("ffeb94")
const GOLD := Color("ffcb3d")
const ORANGE := Color("f29d1c")
const WIND := 0.55                       # until the bright moment
const LIFE := 1.9

var sprite: Node2D                       # Sprite2D or AnimatedSprite2D
var _t := 0.0
var _front := Node2D.new()
var _beam := Node2D.new()                # the light, added to what is behind it
var _shine := Node2D.new()
var _mat := ShaderMaterial.new()
var _rect := Rect2()
var _sparks: Array = []
var _rays: Array = []
var _feet_x := 0.0                       # mirrored when her sprite is flipped
static var _white: ImageTexture

# feet = the spot between her feet, seen from elana while she looks right. pixel_size = how big 1 pixel of the art is there
static func on(elana: Node2D, elana_sprite: Node2D, feet: Vector2, pixel_size := 1.0) -> LevelUpEffect:
	var e := LevelUpEffect.new()
	e.sprite = elana_sprite
	e.position = feet
	e._feet_x = feet.x
	e.scale = Vector2.ONE * pixel_size
	elana.add_child(e)
	return e

func _ready() -> void:
	if _white == null:
		var im := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		im.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(im)
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = glow
	_front.material = glow
	var add := CanvasItemMaterial.new()
	add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_beam.material = add
	_beam.show_behind_parent = true
	add_child(_beam)
	_beam.draw.connect(func(): _light(_beam, _t - WIND))
	show_behind_parent = true            # this node is behind her, _front is in front
	_shine.top_level = true
	_mat.shader = preload("level_up_shine.gdshader")
	_shine.material = _mat
	_shine.z_index = 1
	_front.z_index = 1
	add_child(_shine)
	add_child(_front)
	_shine.draw.connect(func(): _shine.draw_texture_rect(_white, _rect, false))
	_front.draw.connect(func(): _paint(_front, true))
	for x in range(-10, 11):             # the light: thin columns of different height
		var mid := 1.0 - absf(x) / 11.0
		_rays.append([x, (16.0 + 44.0 * pow(mid, 0.8)) * randf_range(0.65, 1.0), mid, randf_range(0.0, 0.12)])
	for i in 26:
		_sparks.append([randf_range(-15, 15), randf_range(-14, 2), randf_range(14, 40), randf_range(0.0, 0.45), randf_range(0.55, 0.9), randf() * TAU, i % 5 == 0])

func _process(delta: float) -> void:
	if _t < WIND and _t + delta >= WIND:
		burst.emit()
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()
	_front.queue_redraw()
	_beam.queue_redraw()
	if sprite is Sprite2D or sprite is AnimatedSprite2D:
		position.x = -_feet_x if sprite.flip_h else _feet_x
	_copy_sprite()

func _draw() -> void:
	_paint(self, false)

func _px(on: Node2D, x: float, y: float, w: float, h: float, c: Color, a := 1.0) -> void:
	on.draw_rect(Rect2(floorf(x), floorf(y), w, h), Color(c, a))

func _paint(on: Node2D, front: bool) -> void:
	_gather(on, front)
	var b := _t - WIND
	if b < 0.0:
		return
	_ring(on, front, b / 0.5, 34.0, 2.6)
	if front:
		_rise(on, b)
	else:
		_pulse(on, b / 0.5, 30.0, 1.6)
		_pulse(on, (b - 0.13) / 0.5, 21.0, 1.0)

func _gold(k: float) -> Color:                # 1 = fresh, 0 = almost gone
	return WHITE if k > 0.8 else (LIGHT if k > 0.5 else (GOLD if k > 0.2 else ORANGE))

# light flows in from all sides in curves
func _gather(on: Node2D, front: bool) -> void:
	for n in 18:
		var late := (n * 7 % 18) / 18.0 * 0.4
		for i in 14:
			var u := (_t / WIND - late) / 0.6 - i * 0.022
			if u < 0.0 or u > 1.0:
				continue
			var a := n * TAU / 18.0 + 1.5 * u * u
			if (sin(a) > 0.0) != front:
				continue
			var d := 36.0 * (1.0 - u * u)
			var p := Vector2(cos(a) * d, -13.0 * minf(1.0, 0.25 + u) + sin(a) * d * 0.42)
			if p.y > 1.0:
				continue
			var k := 1.0 - i / 14.0
			_px(on, p.x, p.y, 2 if i == 0 else 1, 2 if i == 0 else 1, _gold(k))

# a round wave in the air, above the floor
func _pulse(on: Node2D, s: float, size: float, thick: float) -> void:
	if s <= 0.0 or s >= 1.0:
		return
	var r := 6.0 + size * (1.0 - pow(1.0 - s, 2.4))
	for i in int(r * 7.0):
		var a := i / (r * 7.0) * TAU
		var p := Vector2(0, -13) + Vector2(cos(a), sin(a)) * r
		var w := roundf(maxf(1.0, thick * (1.0 - s)))
		if p.y < 0.0 and (s < 0.6 or posmod(i * 7, 11) > int((s - 0.6) * 26.0)):
			_px(on, p.x, p.y, w, w, _gold(1.0 - s * 0.95))

func _light(on: Node2D, b: float) -> void:
	for r in _rays:
		var s: float = (b - r[3]) / 0.75
		if s <= 0.0 or s >= 1.0:
			continue
		var top: float = r[1] * (1.0 - pow(1.0 - minf(s * 3.0, 1.0), 2.0))
		var low: float = r[1] * pow(maxf(s - 0.35, 0.0) / 0.65, 1.6)      # lifts off the floor at the end
		var fade := 1.0 - s * s
		var c := LIGHT if r[2] > 0.7 else (GOLD if r[2] > 0.35 else ORANGE)
		for part in 4:
			var y0 := lerpf(low, top, part / 4.0)
			var y1 := lerpf(low, top, (part + 1) / 4.0)
			if y1 - y0 >= 0.5:
				_px(on, r[0], -y1, 1.0, maxf(floorf(-y0) - floorf(-y1), 1.0), c, (0.8 - 0.19 * part) * fade * (0.4 + 0.6 * r[2]))

func _ring(on: Node2D, front: bool, s: float, size: float, thick: float) -> void:
	if s <= 0.0 or s >= 1.0:
		return
	var r := 5.0 + size * (1.0 - pow(1.0 - s, 2.5))
	var w := thick * (1.0 - s) + 0.5
	var c := WHITE if s < 0.25 else (LIGHT if s < 0.5 else (GOLD if s < 0.78 else ORANGE))
	for x in range(-int(r), int(r) + 1):
		var e := sqrt(maxf(r * r - x * x, 0.0)) * 0.13
		var h := maxf(1.0, roundf(w * (0.35 + 0.65 * (1.0 - absf(x) / r))))
		if s > 0.7 and posmod(x * 7 + int(size), 5) < int((s - 0.7) * 14.0):      # falls apart at the end
			continue
		_px(on, x, e if front else -e, 1.0, h, c)

func _rise(on: Node2D, b: float) -> void:
	for p in _sparks:
		var s: float = (b - p[3]) / p[4]
		if s <= 0.0 or s >= 1.0:
			continue
		var x: float = p[0] + 1.6 * sin(p[5] + s * 5.0)
		var y: float = p[1] - p[2] * (1.0 - pow(1.0 - s, 1.7))
		var c := WHITE if s < 0.3 else (LIGHT if s < 0.6 else (GOLD if s < 0.85 else ORANGE))
		if p[6] and s > 0.12 and s < 0.75:          # a small star
			_px(on, x - 1, y, 3, 1, c)
			_px(on, x, y - 1, 1, 3, c)
			if s > 0.25 and s < 0.5:
				_px(on, x - 2, y, 5, 1, c)
				_px(on, x, y - 2, 1, 5, c)
		else:
			_px(on, x, y, 1, 2 if s < 0.5 else 1, c)

# light that runs over her from the feet to the head, in the shape of the frame she shows
func _copy_sprite() -> void:
	_shine.visible = is_instance_valid(sprite) and sprite.is_visible_in_tree()
	if not _shine.visible:
		return
	var tex: Texture2D
	var region := Rect2()
	if sprite is AnimatedSprite2D:
		tex = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
		region = Rect2(Vector2.ZERO, tex.get_size())
	else:
		tex = sprite.texture
		region = sprite.region_rect if sprite.region_enabled else Rect2(Vector2.ZERO, tex.get_size())
		region.size /= Vector2(sprite.hframes, sprite.vframes)
		region.position += region.size * Vector2(sprite.frame_coords)
	if tex is AtlasTexture:
		region.position += tex.region.position
		tex = tex.atlas
	var at: Vector2 = sprite.offset - (region.size / 2.0 if sprite.centered else Vector2.ZERO)
	_rect = Rect2(at, region.size)
	_shine.global_transform = sprite.global_transform
	var feet: float = sprite.to_local(global_position).y - at.y
	_mat.set_shader_parameter("sheet", tex)
	_mat.set_shader_parameter("region", Vector4(region.position.x, region.position.y, region.size.x, region.size.y))
	_mat.set_shader_parameter("flip", sprite.flip_h)
	_mat.set_shader_parameter("band", feet - 27.0 * (_t / WIND * 1.15 - 0.1))
	var b := _t - WIND
	_mat.set_shader_parameter("flash", 0.0 if b < 0.0 else maxf(0.0, 1.0 - b / 0.35))
	_shine.queue_redraw()
