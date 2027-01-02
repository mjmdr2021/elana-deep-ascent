class_name ElanaFx
extends Node2D
# Put it above her sprite in the scene tree, so it is drawn behind her.
# A little dust when she jumps and lands, and a short fading trail when she dashes. All math, no drawn frames.
# Call jump_dust(), land_dust(), start_dash() and stop_dash().

@export var sprite: Node2D                       # her Sprite2D or AnimatedSprite2D
@export var feet := Vector2(-7.0, 11.5)          # her feet, from the middle of her frame, in art pixels, facing right
@export var dust_light := Color("e0bd96")        # change these two for rooms with another ground
@export var dust_dark := Color("b48a63")
@export_range(0.0, 3.0, 0.1) var amount := 1.0   # how much dust
@export var trail := Color("43dbee")             # color of the dash trail
@export var trail_every := 0.035                 # seconds between two shapes of the trail
@export var trail_life := 0.2                    # seconds until one is gone

const GHOST := preload("ghost.gdshader")
const HALF := Vector2(0.5, 0.5)

var _puffs: Array[Dictionary] = []
var _ghosts: Array[Dictionary] = []
var _dashing := false
var _wait := 0.0
var _px := 1.0
var _ghost_layer: Node2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ghost_layer = Node2D.new()
	_ghost_layer.material = ShaderMaterial.new()
	_ghost_layer.material.shader = GHOST
	_ghost_layer.show_behind_parent = true
	_ghost_layer.draw.connect(_draw_ghosts)
	add_child(_ghost_layer)

# At the moment she leaves the ground.
func jump_dust() -> void:
	for i in _count(5):
		_puff(randf_range(-3, 3), Vector2(randf_range(-26, 26), randf_range(-26, -8)), randf_range(1.0, 2.0), randf_range(0.22, 0.34))

# At the moment she touches the ground. power: 0.5 = a small hop, 1 = a normal jump, 1.6 = a long fall.
func land_dust(power := 1.0) -> void:
	for i in _count(8.0 * power):
		var side := -1.0 if i % 2 == 0 else 1.0
		_puff(side * randf_range(2, 5), Vector2(side * randf_range(14, 40) * power, randf_range(-34, -8)), randf_range(1.0, 2.3), randf_range(0.28, 0.45))

func start_dash() -> void:
	_dashing = true
	_wait = 0.0

func stop_dash() -> void:
	_dashing = false

func _count(n: float) -> int:
	return int(round(n * amount))

func _puff(x: float, speed: Vector2, size: float, life: float) -> void:
	var f := _feet()
	_puffs.append({floor = f.y, at = f + Vector2(x, -1.5), speed = speed, size = size, life = life, age = 0.0})

func _feet() -> Vector2:
	var m := sprite.global_transform
	_px = m.y.length()
	var f := feet
	if sprite.flip_h:
		f.x = -f.x
	return m * (f + sprite.offset) / _px

func _process(delta: float) -> void:
	for p in _puffs:
		p.age += delta
		p.speed *= exp(-6.0 * delta)
		p.at += p.speed * delta
	_puffs = _puffs.filter(func(p): return p.age < p.life)
	for g in _ghosts:
		g.age += delta
	_ghosts = _ghosts.filter(func(g): return g.age < trail_life)
	if _dashing:
		_wait -= delta
		if _wait <= 0.0:
			_wait = trail_every
			_add_ghost()
	queue_redraw()
	_ghost_layer.queue_redraw()

func _draw() -> void:
	draw_set_transform_matrix(global_transform.affine_inverse() * Transform2D(0.0, Vector2.ONE * _px, 0.0, Vector2.ZERO))
	for p in _puffs:
		var k: float = p.age / p.life
		var r: float = p.size * (1.0 - k * k)                # small round puffs that shrink away
		var c: Vector2 = (p.at as Vector2).round()
		var soft := 0.7 if k < 0.35 else 0.5 if k < 0.7 else 0.3
		var n := int(ceil(r))
		for y in range(-n, n + 1):
			for x in range(-n, n + 1):
				if Vector2(x, y).length() <= r and c.y + y <= p.floor:
					draw_rect(Rect2(c + Vector2(x, y) - HALF, Vector2.ONE), Color(dust_light if y - x * 0.4 < 0.5 else dust_dark, soft))

func _add_ghost() -> void:
	var tex: Texture2D
	var region := Rect2()
	if sprite is AnimatedSprite2D:
		tex = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
		region = Rect2(Vector2.ZERO, tex.get_size())
	else:
		tex = sprite.texture
		region = sprite.region_rect if sprite.region_enabled else Rect2(Vector2.ZERO, tex.get_size())
		var cell := region.size / Vector2(sprite.hframes, sprite.vframes)
		region = Rect2(region.position + Vector2(sprite.frame_coords) * cell, cell)
	var m: Transform2D = sprite.global_transform * Transform2D(0.0, sprite.offset)
	if sprite.flip_h:
		m = m * Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2.ZERO)
	_ghosts.append({tex = tex, region = region, m = m, age = 0.0})

func _draw_ghosts() -> void:
	for g in _ghosts:
		var a: float = ceilf((1.0 - g.age / trail_life) * 4.0) / 4.0 * 0.4
		_ghost_layer.draw_set_transform_matrix(_ghost_layer.global_transform.affine_inverse() * g.m)
		_ghost_layer.draw_texture_rect_region(g.tex, Rect2(-g.region.size * 0.5, g.region.size), g.region, Color(trail, a))
