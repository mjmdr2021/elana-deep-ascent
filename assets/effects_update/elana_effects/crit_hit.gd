class_name CritHit
extends Node2D
# One effect for critical hits of every weapon. It is all math and removes itself.
#   CritHit.at(level, hit_point, attack_direction, pixel_size)

const WHITE := Color("fffdf0")
const GOLD := Color("ffd84a")
const ORANGE := Color("ff8a24")
const RED := Color("d8301c")
const LIFE := 0.34

var _t := 0.0
var _dir := Vector2.RIGHT
var _bits: Array = []

static func at(parent: Node, point: Vector2, direction := Vector2.RIGHT, pixel_size := 1.0, z := 50) -> CritHit:
	var c := CritHit.new()
	c._dir = direction.normalized() if direction != Vector2.ZERO else Vector2.RIGHT
	c.scale = Vector2.ONE * pixel_size
	c.z_index = z
	parent.add_child(c)
	c.global_position = (point / pixel_size).round() * pixel_size
	return c

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for i in 11:                                             # splinters, most of them fly on in the direction of the hit
		var a := _dir.angle() + randf_range(-0.75, 0.75) + (PI if i % 4 == 3 else 0.0)
		_bits.append([Vector2.from_angle(a), randf_range(18, 40), randf_range(3, 8), randf_range(0.6, 1.0)])

func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
	queue_redraw()

func _dot(p: Vector2, c: Color) -> void:
	draw_rect(Rect2(p.round() - Vector2(0.5, 0.5), Vector2.ONE), c)

# a long thin star arm through the middle
func _blade(way: Vector2, long: float, thick: float, c0: Color, c1: Color) -> void:
	var side := way.orthogonal()
	for i in range(-int(long * 1.4), int(long * 1.4) + 1):
		var u := i / 1.4 / long
		var w := thick * pow(1.0 - absf(u), 1.6)
		for j in range(-int(w * 1.4 + 0.5), int(w * 1.4 + 0.5) + 1):
			_dot(way * u * long + side * j / 1.4, c0 if absf(j / 1.4) < w * 0.55 else c1)

func _draw() -> void:
	var k := _t / LIFE
	var cut := _dir.rotated(-0.9)
	if k < 0.12:                                             # the first moment: everything is white
		_blade(cut, 30, 5.0, WHITE, WHITE)
		_blade(cut.orthogonal(), 17, 4.0, WHITE, WHITE)
	elif k < 0.62:
		var s := (k - 0.12) / 0.5
		_blade(cut, 34.0 + 6.0 * s, 4.4 * (1.0 - s) + 0.3, WHITE if s < 0.6 else GOLD, GOLD if s < 0.45 else ORANGE)
		_blade(cut.orthogonal(), 19.0 * (1.0 - s * 0.55), 3.2 * (1.0 - s) + 0.2, WHITE if s < 0.5 else GOLD, ORANGE)
	var r := 6.0 + 21.0 * (1.0 - pow(1.0 - k, 2.2))         # a torn ring
	if k > 0.08 and k < 0.8:
		for i in 120:
			var a := i / 120.0 * TAU
			if fmod(a * 2.55 + 0.7, 1.0) < 0.68 - k * 0.6:
				var way := Vector2.from_angle(a)
				_dot(way * r, GOLD if k < 0.35 else ORANGE if k < 0.6 else RED)
				if k < 0.35:
					_dot(way * (r - 1.0), ORANGE)
	for b in _bits:
		if k > b[3]:
			continue
		var go: float = 1.0 - pow(1.0 - k, 2.0)
		var long: float = b[2] * (1.0 - k)
		for q in int(long) + 1:
			_dot(b[0] * (4.0 + b[1] * go - q), WHITE if q < 1 else GOLD if k < 0.4 else ORANGE if k < 0.7 else RED)
