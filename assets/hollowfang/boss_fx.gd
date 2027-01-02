class_name BossFx
extends Node2D
# Smoke on the ground and flying debris, all math. The debris uses pieces of the nest decor.
# Works for any big hit: call slam(where), and roar(where, seconds) for small stones falling from the ceiling.

const DECOR := "res://assets/hollowfang_nest/decor/"
const PIECES := ["rock_small", "rock_small", "scales_loose_b", "shell_piece_a", "shell_piece_b", "shell_piece_c", "skull"]

@export_range(0.0, 3.0, 0.1) var smoke_amount := 1.0
@export_range(0.0, 3.0, 0.1) var debris_amount := 1.0
@export var smoke_light := Color("b59b78")
@export var smoke_middle := Color("8d7658")
@export var smoke_dark := Color("66543e")
@export var stone_light := Color("9c8262")
@export var stone_dark := Color("5b4633")
@export var ceiling := 210.0                       # how high above the ground the small stones start
@export var pixel_size := 1.0

const GRAVITY := 620.0

var _smoke: Array[Dictionary] = []
var _parts: Array[Dictionary] = []
var _tex: Array[Texture2D] = []
var _shells: Array[Texture2D] = []
var _disc := {}
var _rain := 0.0
var _rain_at := Vector2.ZERO
var _rain_wait := 0.0

func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for p in PIECES:
		if ResourceLoader.exists(DECOR + p + ".png"):
			_tex.append(load(DECOR + p + ".png"))
			if p.begins_with("shell"):
				_shells.append(_tex[-1])
	for r in range(1, 21):
		_disc[r] = _make_disc(r)

# where = the point on the ground, in world coordinates
func slam(where: Vector2, power := 1.0) -> void:
	var at := where / pixel_size
	for i in int(46 * smoke_amount * power):               # rolls away to both sides, low over the ground
		var side := -1.0 if i % 2 == 0 else 1.0
		var far := randf()
		_smoke.append({at = at + Vector2(side * randf_range(8, 46), randf_range(-3, 0)), v = Vector2(side * lerpf(40, 330, far * far), -randf_range(4, 46) * (1.2 - far)),
			size = randf_range(7, 18) * (1.1 - far * 0.35), life = randf_range(0.7, 1.5), age = -randf() * 0.05, tone = randi() % 3, ground = at.y})
	for i in int(14 * smoke_amount * power):                # and a few puffs go up around his head
		_smoke.append({at = at + Vector2(randf_range(-40, 46), -4), v = Vector2(randf_range(-26, 26), -randf_range(80, 210)),
			size = randf_range(4, 10), life = randf_range(0.5, 0.9), age = 0.0, tone = randi() % 2, ground = at.y})
	for i in int(20 * debris_amount * power):
		_piece(at + Vector2(randf_range(-44, 48), -3), Vector2(randf_range(-210, 210), -randf_range(170, 430)), at.y, true)
	for i in int(44 * debris_amount * power):
		_piece(at + Vector2(randf_range(-46, 50), -2), Vector2(randf_range(-270, 270), -randf_range(80, 400)), at.y, false)

# an egg shell bursts
func shells(where: Vector2) -> void:
	var at := where / pixel_size
	for i in 5:
		_piece(at + Vector2(randf_range(-4, 4), -4), Vector2(randf_range(-95, 95), -randf_range(90, 200)), at.y, false)
		if _shells.size() > 0:
			_parts[-1].tex = _shells.pick_random()
	for i in 5:
		_smoke.append({at = at + Vector2(randf_range(-4, 4), -2), v = Vector2(randf_range(-50, 50), -randf_range(4, 26)), size = randf_range(2, 5), life = randf_range(0.3, 0.6), age = 0.0, tone = randi() % 3, ground = at.y})

# a short burst in one direction, where something is shot out
func shot(where: Vector2, dir: Vector2, count := 7) -> void:
	var at := where / pixel_size
	for i in count:
		_smoke.append({at = at, v = dir.rotated(randf_range(-0.5, 0.5)) * randf_range(40, 230), size = randf_range(2, 5), life = randf_range(0.18, 0.4), age = 0.0, tone = 0, ground = at.y + 400.0})

# a bit of dust and a pebble from one spot of the ceiling
func trickle(where: Vector2) -> void:
	var at := where / pixel_size + Vector2(randf_range(-5, 5), 2)
	_smoke.append({at = at, v = Vector2(randf_range(-4, 4), randf_range(20, 45)), size = randf_range(1.5, 3.0), life = randf_range(0.4, 0.7), age = 0.0, tone = 1 + randi() % 2, ground = ground / pixel_size if ground != 0.0 else at.y + 400.0})
	_piece(at, Vector2(randf_range(-5, 5), 20), ground / pixel_size if ground != 0.0 else at.y + 400.0, false)

# something broke on the floor, for example a stalactite
func crumble(where: Vector2, size := 1.0) -> void:
	var at := where / pixel_size
	for i in int(9 * smoke_amount * size):
		_smoke.append({at = at + Vector2(randf_range(-5, 5), randf_range(-3, 0)), v = Vector2(randf_range(-85, 85), -randf_range(4, 34)),
			size = randf_range(3, 7) * size, life = randf_range(0.45, 0.9), age = 0.0, tone = randi() % 3, ground = at.y})
	for i in int(12 * debris_amount * size):
		_piece(at + Vector2(randf_range(-4, 4), -4), Vector2(randf_range(-120, 120), -randf_range(60, 210)), at.y, false)

# small stones and dust from the ceiling while he roars. where = above him, at any height
func roar(where: Vector2, seconds: float) -> void:
	_rain = seconds
	_rain_at = where / pixel_size
	_rain_wait = 0.0

var ground := 0.0                                  # height of the floor in the world, for roar(). The game sets it once

func _piece(at: Vector2, v: Vector2, floor_y: float, big: bool) -> void:
	_parts.append({at = at, v = v, ground = floor_y, tex = _tex.pick_random() if big and not _tex.is_empty() else null,
		size = randi_range(1, 3), turn = randi() % 4, spin = randf_range(5, 13) * signf(v.x + 0.01), a = 0.0, bounces = 0, rest = 0.0})

func _process(delta: float) -> void:
	if _rain > 0.0:
		_rain -= delta
		_rain_wait -= delta
		if _rain_wait <= 0.0:
			_rain_wait = 0.045 / maxf(debris_amount, 0.05)
			var from := Vector2(_rain_at.x + randf_range(-190, 210), ground / pixel_size - ceiling)
			_piece(from, Vector2(randf_range(-6, 6), randf_range(0, 40)), ground / pixel_size, false)
			_smoke.append({at = from, v = Vector2(randf_range(-4, 4), randf_range(14, 30)), size = randf_range(1.5, 3.5), life = randf_range(0.5, 0.9), age = 0.0, tone = 1 + randi() % 2, ground = ground / pixel_size})
	for s in _smoke:
		s.age += delta
		if s.age > 0.0:
			s.v *= exp(-3.4 * delta)
			s.v.y -= 9.0 * delta
			s.at += s.v * delta
			s.at.y = minf(s.at.y, s.ground)
	for p in _parts:
		if p.rest > 0.0:
			p.rest += delta
			continue
		p.v.y += GRAVITY * delta
		p.at += p.v * delta
		p.a += p.spin * delta
		if p.at.y >= p.ground and p.v.y > 0.0:
			p.at.y = p.ground
			p.bounces += 1
			if p.bounces > 2 or p.v.y < 70.0:
				p.rest = 0.001
				p.a = 0.0
			else:
				p.v = Vector2(p.v.x * 0.55, -p.v.y * 0.36)
				p.spin *= 0.5
	_smoke = _smoke.filter(func(s): return s.age < s.life)
	_parts = _parts.filter(func(p): return p.rest < 1.4)
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * pixel_size)
	for p in _parts:
		if p.rest > 0.9 and int(p.rest * 16.0) % 2 == 0:       # blinks and is gone
			continue
		var c: Vector2 = (p.at as Vector2).round()
		if p.tex:
			var size: Vector2 = p.tex.get_size()
			var q := (int(p.turn) + int(floorf(p.a))) & 3 if p.rest <= 0.0 else 0      # only quarter turns, so the pixels stay square
			var half := size.y * 0.5 if q % 2 == 0 else size.x * 0.5
			draw_set_transform(Vector2(c.x, c.y - floorf(half)) * pixel_size, q * PI / 2.0, Vector2.ONE * pixel_size)
			draw_texture(p.tex, -(size * 0.5).floor())
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * pixel_size)
		else:
			draw_rect(Rect2(c - Vector2(0, p.size), Vector2(p.size, p.size)), stone_dark)
			draw_rect(Rect2(c - Vector2(0, p.size), Vector2(p.size, 1)), stone_light)
	for layer in 3:                                            # dark behind, light in front, so it looks thick
		for s in _smoke:
			if s.age <= 0.0:
				continue
			var k: float = s.age / s.life
			var r := int(round(s.size * (0.55 + 0.45 * minf(k * 5.0, 1.0)) * (1.0 - k * k * 0.85))) - layer * 2
			if r < 1 or (layer > 0 and r < 2):
				continue
			var col: Color = [smoke_dark, smoke_middle, smoke_light][clampi(layer + (1 if s.tone == 0 else 0), 0, 2)]
			var alpha := 0.85 if k < 0.35 else 0.6 if k < 0.65 else 0.35
			var tex: Texture2D = _disc[mini(r, 20)]
			var at: Vector2 = (s.at as Vector2).round() + Vector2(-layer, -layer - mini(r, 20) * 0.6).round()
			draw_texture(tex, at - Vector2(tex.get_size() * 0.5).floor(), Color(col, alpha))

func _make_disc(r: int) -> ImageTexture:
	var n := r * 2 + 1
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			if Vector2(x - r, y - r).length() <= r + 0.3:
				img.set_pixel(x, y, Color.WHITE)
	return ImageTexture.create_from_image(img)
