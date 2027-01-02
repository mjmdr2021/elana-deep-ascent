class_name StoryPower
extends Node2D
# The Stone Being gives Elana and Glint his power. All math.
# It builds up, then stays at full strength until burst() is called, however long the player reads.
#   var fx := StoryPower.start(elana, elana_sprite, glint, face, body, floor_y)
#   ... the line "Wait, what's happening?!" ...
#   fx.burst()        # together with the white flash
# It lifts her sprite (not her body) and moves Glint around her. Both are back in place when it is done.

signal finished

const WHITE := Color("fffdf0")
const LIGHT := Color("ffeb94")
const GOLD := Color("ffcb3d")
const PINK := Color("f0457e")
const ROCK := Color("8e5128")
const ROCK_TOP := Color("c98850")
const STEP := 0.09

var elana_sprite: Node2D
var glint: Node2D
var face: StoneFace
var feet := 11.0                     # from the middle of her body down to the floor, in art pixels
var lift := 0.0
var _home := 0.0
var _glint_home := Vector2.ZERO
var _from := Vector2.ZERO            # the middle of the stone, in art pixels from her
var _t := 0.0
var _end := -1.0
var _end_lift := 0.0
var _end_glint := Vector2.ZERO
var _turn := PI
var _lines: Array = []
var _sparks: Array = []
var _front := Node2D.new()
var _beam := Node2D.new()

# body = the middle of her body in the world. floor_y = the floor in the world. pixel = size of an art pixel in the world
static func start(elana: Node2D, sprite: Node2D, glint_node: Node2D, stone_face: StoneFace, body: Vector2, floor_y: float, pixel := 1.0) -> StoryPower:
	var e := StoryPower.new()
	e.elana_sprite = sprite
	e.glint = glint_node
	e.face = stone_face
	elana.get_parent().add_child(e)
	e.global_position = body
	e.global_scale = Vector2.ONE * pixel
	e.z_index = elana.z_index
	elana.get_parent().move_child(e, elana.get_index())           # behind her
	e.feet = (floor_y - body.y) / pixel
	e._home = sprite.position.y
	e._glint_home = glint_node.global_position
	e._from = e.to_local(stone_face.global_position)
	return e

func _ready() -> void:
	process_priority = 100                                        # after the scripts that move Glint
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = glow
	_front.material = glow
	_front.z_index = 2
	var add := CanvasItemMaterial.new()
	add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_beam.material = add
	add_child(_beam)
	add_child(_front)
	_front.draw.connect(_draw_front)
	_beam.draw.connect(_draw_beam)
	for i in 44:
		_lines.append([randf_range(-11, 11), randf_range(-14, 16), randf_range(-26, 26), randf(), i % 10 < 3])
	for i in 60:
		_sparks.append([randf() * TAU, randf_range(30, 105), randf_range(0.7, 1.6), i])

func power() -> float:
	return minf(_t / (46.0 * STEP), 1.0)

func burst() -> void:
	if _end < 0.0:
		_end = 0.0
		_end_lift = lift
		_end_glint = glint.global_position

func _process(delta: float) -> void:
	_t += delta
	var f := _t / STEP
	if _end < 0.0:
		lift = 16.0 * pow(clampf((f - 12.0) / 34.0, 0.0, 1.0), 1.5) + (0.9 * sin(f * 0.5) if f > 30.0 else 0.0)
		_turn += delta * (1.5 + 5.0 * power() * power())
		var near := minf(f / 16.0, 1.0)
		var spot := Vector2(cos(_turn) * 26.0 * (1.0 - 0.25 * power()), -lift * 0.9 - 8.0 + sin(_turn) * 7.0 * near)
		glint.global_position = _glint_home.lerp(to_global(spot), near)
	else:
		_end += delta
		lift = _end_lift * pow(maxf(0.0, 1.0 - _end / 1.45), 0.7)
		glint.global_position = _end_glint.lerp(_glint_home, smoothstep(0.0, 1.0, _end / 1.4))
		face.cracks = maxf(0.0, 1.0 - _end / 1.8)
		if _end > 2.4:
			elana_sprite.position.y = _home
			finished.emit()
			queue_free()
			return
	elana_sprite.position.y = _home - roundf(lift) * absf(elana_sprite.scale.y)
	queue_redraw()
	_front.queue_redraw()
	_beam.queue_redraw()

func _px(on: Node2D, x: float, y: float, w: float, h: float, c: Color, a := 1.0) -> void:
	on.draw_rect(Rect2(roundf(x), roundf(y), w, h), Color(c, a))

func _fade() -> float:
	return 1.0 if _end < 0.0 else maxf(0.0, 1.0 - _end / 2.1)

func _draw_beam() -> void:
	var on := _beam
	var p := power() * _fade()
	for r in [[52.0, 0.10], [36.0, 0.13], [22.0, 0.20]]:
		var big: float = r[0] * power() * (1.0 + 0.05 * sin(_t * 22.0))
		for y in range(-int(big), int(big) + 1):
			if y - lift < feet + 9.0:
				var w := floorf(sqrt(big * big - y * y))
				_px(on, -w, y - lift, w * 2.0 + 1.0, 1, GOLD, r[1] * p)
	var k := p if _end < 0.0 else maxf(0.0, 1.0 - _end / 1.0)
	for x in range(-13, 14):
		var e := 1.0 - absf(x) / 14.0
		var h := (40.0 * (0.35 + 0.65 * absf(sin(x * 1.7 + _t * 10.0))) + 18.0) * k
		for part in 6:
			_px(on, x, feet - h * (part + 1) / 6.0, 1, ceilf(h / 6.0), LIGHT, 0.5 * e * k * (1.0 - part / 6.0))

func _draw() -> void:
	_ribbons(self, false)
	_ring(self, false)
	if _end < 0.0:
		for j in 12:                                                  # stones lift off the floor
			var x := -52.0 + j * 9.3
			if power() > 0.2 and absf(x) > 9.0:
				var h := (6.0 + (j * 7) % 17) * (power() - 0.2) + sin(_t * 14.0 + j)
				_px(self, x, feet - 2.0 - h, 3, 2, ROCK)
				_px(self, x, feet - 2.0 - h, 2, 1, ROCK_TOP)
	else:
		_wave(_end, 95.0)
		_wave(_end - 0.17, 62.0)

func _draw_front() -> void:
	_ribbons(_front, true)
	_ring(_front, true)
	if _end < 0.0:
		_streams()
	else:
		_burst_sparks()

func _streams() -> void:
	var f := _t / STEP
	var to_g := to_local(glint.global_position)
	for l in _lines:
		if f < 4.0 + l[3] * 10.0:
			continue
		var head := fposmod(l[3] + f * 0.075, 1.0)
		for i in 26:
			var u := head - i * 0.01
			if u < 0.0:
				break
			var p: Vector2 = (_from + Vector2(l[0], l[1])).lerp(to_g if l[4] else Vector2(0, -lift), u)
			p.y -= sin(u * PI) * l[2] * (1.1 if l[2] > 0.0 else 0.5)
			if p.y < feet:
				var k := 1.0 - i / 26.0
				_px(_front, p.x, p.y, 2 if k > 0.5 else 1, 2 if k > 0.7 else 1, WHITE if k > 0.75 else (LIGHT if k > 0.4 else GOLD))
	for i in 40:                                                      # one thin thread has the wrong color
		var u := fposmod(f * 0.045, 1.0) - i * 0.006
		if u > 0.0 and f > 16.0:
			var p := _from.lerp(Vector2(0, -lift), u)
			_px(_front, p.x, p.y + 5.0 * sin(u * 9.0), 1, 1, PINK)

func _ribbons(on: Node2D, front: bool) -> void:
	if _end >= 0.0 or power() < 0.3:
		return
	var f := _t / STEP
	for s in 2:
		for i in 60:
			var q := f * 0.5 - i * 0.04 + s * PI
			if (cos(q) > 0.0) == front:
				_px(on, sin(q) * 13.0, 14.0 - lift - fposmod(f * 1.6 + s * 15 - i * 0.26, 34.0), 2 if i < 30 else 1, 1, WHITE if i < 12 else (LIGHT if i < 30 else GOLD))

func _wave(s: float, size: float) -> void:
	var u := s / 0.66
	if u <= 0.0 or u >= 1.0:
		return
	var r := 8.0 + size * (1.0 - pow(1.0 - u, 2.3))
	var w := ceilf(4.0 * (1.0 - u) + 1.0)
	var c := WHITE if u < 0.3 else (LIGHT if u < 0.6 else GOLD)
	for i in int(r * 7.0):
		var a := i / (r * 7.0) * TAU
		var p := Vector2(cos(a), sin(a)) * r - Vector2(0, _end_lift)
		if p.y < feet:
			_px(self, p.x - w / 2.0, p.y - w / 2.0, w, w, c)

func _ring(on: Node2D, front: bool) -> void:
	var u := _end / 0.8
	if u <= 0.0 or u >= 1.0:
		return
	var r := 8.0 + 105.0 * (1.0 - pow(1.0 - u, 2.3))
	for x in range(-int(r), int(r) + 1):
		var e := sqrt(maxf(r * r - x * x, 0.0)) * 0.11
		_px(on, x, feet + (e if front else -e), 1, maxf(1.0, roundf(3.0 * (1.0 - u))), WHITE if u < 0.3 else (LIGHT if u < 0.65 else GOLD))

func _burst_sparks() -> void:
	for s in _sparks:
		var u: float = _end * 0.9 / s[2]
		if u >= 1.0:
			continue
		var go := 1.0 - (1.0 - u) * (1.0 - u)
		var p: Vector2 = Vector2(cos(s[0]), sin(s[0]) * 0.7) * s[1] * go + Vector2(0, 10.0 * u * u - _end_lift)
		if p.y > feet:
			continue
		var c := WHITE if u < 0.35 else (LIGHT if u < 0.65 else GOLD)
		if s[3] % 6 == 0 and u < 0.7:
			_px(_front, p.x - 2, p.y, 5, 1, c)
			_px(_front, p.x, p.y - 2, 1, 5, c)
		else:
			_px(_front, p.x, p.y, 2 if u < 0.5 and s[3] % 3 == 0 else 1, 2 if u < 0.4 else 1, c)
