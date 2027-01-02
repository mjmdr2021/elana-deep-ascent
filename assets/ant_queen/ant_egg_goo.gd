class_name AntEggGoo
extends Node2D
# The gooey splash of an egg, all math. ant_egg_art.gd makes it and it removes itself.
# Heavy blobs fly out on strings that stretch and snap, and end as flat splats. (0, 0) is on the floor under the egg.

const PULL := 300.0                      # how fast the blobs fall
const AREA := Rect2(-80, -90, 160, 90)
const MOST := 64                         # the same number is in the shader

var _blobs: Array[Dictionary] = []
var _time := 0.0
var _a := PackedVector4Array()
var _b := PackedVector4Array()
var _n := 0

func splash(egg: Vector2, drops: int, power: float) -> void:
	for i in mini(drops, 12):
		var side := -1.0 if i % 2 else 1.0
		var a := deg_to_rad(-90.0 + side * (8.0 + 70.0 * (floorf(i / 2.0) + 0.5) / (drops / 2.0) + randf_range(-7, 7)))
		var v := randf_range(50, 122) * power
		var b := {
			at = Vector2(side * randf_range(0.05, 0.4) * egg.x, -egg.y * randf_range(0.45, 0.8)),
			go = Vector2(cos(a) * v * 0.8, sin(a) * v),
			r = [1.0, 1.3, 1.7, 2.3].pick_random() * (0.74 + 0.009 * egg.y),
			snap = randf_range(0.2, 0.36), lands = 0.0}
		# the time when it comes back down to the floor
		b.lands = (-b.go.y + sqrt(b.go.y * b.go.y + 2.0 * PULL * maxf(-1.2 - b.at.y, 0.0))) / PULL
		_blobs.append(b)
	var m := ShaderMaterial.new()
	m.shader = preload("ant_egg_goo.gdshader")
	material = m
	_fill()

func _place(b: Dictionary, t: float) -> Vector2:
	return Vector2(b.at.x + b.go.x * (1.0 - exp(-1.6 * t)) / 1.6, b.at.y + b.go.y * t + 0.5 * PULL * t * t)

func _add(p: Vector2, q: Vector2, r1: float, r2: float, wide := 1.0, high := 1.0) -> void:
	if _n < MOST and maxf(r1, r2) > 0.05:
		_a[_n] = Vector4(p.x, p.y, q.x, q.y)
		_b[_n] = Vector4(r1, r2, wide, high)
		_n += 1

func _fill() -> bool:
	_a.resize(MOST)
	_b.resize(MOST)
	_n = 0
	for b in _blobs:
		var t := _time
		if t < b.lands:
			var p := _place(b, t)
			_add(p, p, b.r, b.r)
			for k in [[0.028, 0.66], [0.056, 0.42]]:                    # the tail
				var q := _place(b, maxf(t - k[0], 0.0))
				_add(q, q, b.r * k[1], b.r * k[1])
			if t < b.snap:                                             # the string to the shell gets thin and snaps
				var k: float = t / b.snap
				var root := Vector2(b.at.x, b.at.y * 0.55)
				var mid: Vector2 = (root + p) / 2.0 + Vector2(0, 3.5 * k)
				var thin := pow(1.0 - k, 0.35)
				_add(root, mid, 1.0 * thin, 0.64 * thin)
				_add(mid, p, 0.64 * thin, 1.0 * thin)
			elif t < b.snap + 0.16:                                    # its torn end hangs under the blob
				var k: float = (t - b.snap) / 0.16
				var q := Vector2(p.x * 0.96, p.y + b.r * 1.5 * (1.0 - k) + 1.0)
				_add(q, q, b.r * 0.42, b.r * 0.42, 1.0, 1.5)
		else:
			var u: float = t - b.lands
			var x := _place(b, b.lands).x
			var s := minf(u / 0.12, 1.0)
			var dry := maxf(1.0 - maxf(u - 0.8, 0.0) / 0.9, 0.0)
			if dry > 0.0:
				var r := maxf(b.r, 1.35)
				_add(Vector2(x, -0.7), Vector2(x, -0.7), r, r, (1.0 + 1.15 * s + 0.35 * minf(u, 1.0)) * dry, (0.55 + 0.45 * dry) * (1.0 - 0.2 * s))
			if u < 0.16:                                               # two little drops jump up where it lands
				var k := u / 0.16
				for d in [-1.0, 1.0]:
					var q := Vector2(x + d * b.r * (1.0 + 2.2 * k), -1.4 - 3.6 * sin(k * PI))
					_add(q, q, b.r * 0.36 * (1.0 - k * 0.6), b.r * 0.36 * (1.0 - k * 0.6))
	material.set_shader_parameter("a", _a)
	material.set_shader_parameter("b", _b)
	material.set_shader_parameter("count", _n)
	return _n > 0

func _process(delta: float) -> void:
	if _blobs.is_empty():
		return
	_time += delta
	if not _fill():
		queue_free()

func _draw() -> void:
	draw_rect(AREA, Color.WHITE)
