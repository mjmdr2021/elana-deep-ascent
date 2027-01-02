class_name AntQueenFx
extends Node2D
# Pieces of the golden shell that fly off when her armor breaks. All math.

const COLORS: Array[Color] = [Color("fff2b4"), Color("f0c850"), Color("d49c2a"), Color("a87418"), Color("744a10")]
const GRAVITY := 420.0

@export var pieces := 90

var _list: Array[Dictionary] = []
var _m := Transform2D.IDENTITY           # her picture in the world, so the pieces have the same pixel size

# m = the transform of her picture, its corner at the top left
func burst(m: Transform2D) -> void:
	_m = m
	for i in pieces:
		var a := randf_range(PI, TAU)                          # along the round top of her belly, and some on her chest
		var k := sqrt(randf_range(0.35, 1.0))
		var at := Vector2(126, 112) + Vector2(cos(a) * 66.0, sin(a) * 84.0) * k
		if i % 6 == 0:
			at = Vector2(randf_range(18, 66), randf_range(86, 110))
		var way := (at - Vector2(122, 120)) * randf_range(1.0, 2.6) + Vector2(randf_range(-30, 30), randf_range(-90, 10))
		_list.append({at = at, v = way, w = randi_range(1, 5), h = randi_range(1, 3), c = randi() % 4, age = 0.0, life = randf_range(0.7, 1.5), down = false})

# a hit on the armor: short bright sparks that fly back at the attacker
func sparks(where: Vector2, m: Transform2D) -> void:
	_m = m
	var at := m.affine_inverse() * where
	var away := (at - Vector2(122, 110)).normalized()
	for i in 14:
		_list.append({at = at, v = away.rotated(randf_range(-0.9, 0.9)) * randf_range(60, 210) + Vector2(0, -30), w = randi_range(1, 3), h = 1, c = randi() % 2, age = 0.0, life = randf_range(0.14, 0.36), down = false, spark = true})
	_flash_at = at
	_flash = 0.09

var _flash := 0.0
var _flash_at := Vector2.ZERO

func _ready() -> void:
	top_level = true
	global_transform = Transform2D.IDENTITY
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta: float) -> void:
	if _list.is_empty() and _flash <= 0.0:
		return
	_flash -= delta
	for p in _list:
		p.age += delta
		if p.down:
			continue
		p.v.y += GRAVITY * delta
		p.at += p.v * delta
		if p.at.y >= AntQueenArt.FLOOR and p.v.y > 0.0:
			p.at.y = AntQueenArt.FLOOR
			if p.v.y < 110.0:
				p.down = true
			p.v = Vector2(p.v.x * 0.5, -p.v.y * 0.35)
	_list = _list.filter(func(p): return p.age < p.life)
	queue_redraw()

func _draw() -> void:
	draw_set_transform_matrix(_m)
	if _flash > 0.0:                     # a small star where it hits
		var c := _flash_at.round()
		var r := 6 if _flash > 0.045 else 3
		draw_rect(Rect2(c - Vector2(r, 0), Vector2(r * 2 + 1, 1)), COLORS[0])
		draw_rect(Rect2(c - Vector2(0, r), Vector2(1, r * 2 + 1)), COLORS[0])
		draw_rect(Rect2(c - Vector2(1, 1), Vector2(3, 3)), Color.WHITE)
	for p in _list:
		if not p.has("spark") and p.age > p.life - 0.3 and int(p.age * 20.0) % 2 == 0:    # blinks and is gone
			continue
		var turned: bool = not p.down and int(p.age * 11.0 + p.w) % 2 == 0     # tumbles in quarter turns
		var s := Vector2(p.h, p.w) if turned else Vector2(p.w, p.h)
		var at := (p.at as Vector2).round() - Vector2(0, s.y)
		draw_rect(Rect2(at, s), COLORS[p.c + 1])
		draw_rect(Rect2(at, Vector2(s.x, 1)), COLORS[p.c])
