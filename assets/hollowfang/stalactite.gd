class_name FallingStalactite
extends Area2D
# Hangs on the ceiling. drop() makes it shake as a warning, then it falls and breaks on the floor.
# After a while a new one grows out of the ceiling. The node's position is where it hangs, at the ceiling line.

signal hit_body(body: Node2D)            # it fell on something. Do the damage here
signal broke(where: Vector2)             # it broke on the floor

const DECOR := "res://assets/hollowfang_nest/decor/"
const PICTURES := ["stalactite_big", "stalactite_scales_a", "stalactite_small"]

@export_enum("Big", "With scales", "Small") var kind := 0
@export var warning_time := 0.6
@export var grow_back_after := 6.0       # seconds. 0 = never comes back
@export var fall_gravity := 520.0
@export var max_speed := 330.0
@export_flags_2d_physics var floor_mask := 1
@export var fx: BossFx

enum { HANGING, WARNING, FALLING, GONE, GROWING }
var state := HANGING
var _t := 0.0
var _speed := 0.0
var _home := Vector2.ZERO
var _length := 28.0
var _sprite := Sprite2D.new()

func _ready() -> void:
	_home = position
	_sprite.texture = load(DECOR + PICTURES[kind] + ".png")
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.centered = false
	_sprite.region_enabled = true
	_length = 14.0 if kind == 2 else 28.0                       # without the water drop under the tip
	_sprite.region_rect = Rect2(0, 0, _sprite.texture.get_width(), _length)
	_sprite.offset = Vector2(-floorf(_sprite.texture.get_width() / 2.0), 0)
	add_child(_sprite)
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(5, _length - 4)
	shape.position = Vector2(0, _length / 2.0 + 2)
	add_child(shape)
	body_entered.connect(func(b): if state == FALLING: hit_body.emit(b))

func is_ready() -> bool:
	return state == HANGING

func drop(wait := 0.0) -> void:
	if state == HANGING:
		state = WARNING
		_t = -wait

func _physics_process(delta: float) -> void:
	_t += delta
	match state:
		WARNING:
			if _t < 0.0:
				return
			_sprite.position.x = [0, 1, 0, -1][int(_t * 28.0) % 4]
			if fx and randf() < delta * 9.0:
				fx.trickle(global_position)
			if _t >= warning_time:
				state = FALLING
				_speed = 30.0
				_sprite.position.x = 0
		FALLING:
			_speed = minf(_speed + fall_gravity * delta, max_speed)
			var step := _speed * delta
			var s := absf(global_scale.y)
			var from := to_global(Vector2(0, _length * 0.4))
			var ray := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, (_length * 0.6 + step) * s), floor_mask)
			var found := get_world_2d().direct_space_state.intersect_ray(ray)
			if found:
				if fx:
					fx.crumble(found.position, 0.6 if kind == 2 else 1.0)
				broke.emit(found.position)
				_vanish()
			else:
				position.y += step
				if position.y > _home.y + 3000.0:
					_vanish()
		GONE:
			if grow_back_after > 0.0 and _t >= grow_back_after:
				state = GROWING
				_t = 0.0
				position = _home
				visible = true
		GROWING:                                                # comes out of the ceiling, from the top row down
			var n := minf(ceilf(_t * 24.0), _length)
			_sprite.region_rect = Rect2(0, _length - n, _sprite.region_rect.size.x, n)
			if n >= _length:
				state = HANGING

func _vanish() -> void:
	visible = false
	state = GONE
	_t = 0.0
