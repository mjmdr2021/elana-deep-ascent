class_name Bat
extends CharacterBody2D
# Sleeps on the ceiling. When Elana comes close it wakes up, flies near her, dashes at her and bites when it touches her.
# When she is gone it flies back to its spot and sleeps again.
# All distances and speeds are in art pixels.

signal bit(target: Node2D)      # it touched her in a dash. The game does the damage here
signal died                     # it was killed. Drops and score go here

enum State { SLEEP, WAKE, FLY, WINDUP, DASH, BITE, RETURN, TO_SLEEP, FALL, LAND }

@export var target: Node2D:                       # Elana
	set(v):
		if is_instance_valid(target) and target is PhysicsBody2D:
			remove_collision_exception_with(target)
			target.remove_collision_exception_with(self)
		target = v
		if target is PhysicsBody2D:               # they never push each other, the bite is measured below
			add_collision_exception_with(target)
			target.add_collision_exception_with(self)
@export var target_middle := Vector2(0, -11)      # from her origin to the middle of her body
@export var target_half := Vector2(5, 11)         # half of her width and height, for the bite
@export_flags_2d_physics var walls := 1           # the layers of floors and walls
@export var pixel_size := 1.0                     # size of one art pixel in the world. 3 if the sprites are scaled by 3

@export_group("Noticing her")
@export var notice_range := 110.0                 # it wakes up when she is this close and no wall is between them
@export var forget_range := 180.0                 # farther away than this: it gives up
@export var forget_after := 2.5                   # seconds without seeing her until it gives up

@export_group("Attack")
@export var dash_range := 75.0                    # it only dashes from this close
@export var windup_time := 0.4                    # the warning before the dash
@export var dash_speed := 230.0
@export var dash_time := 0.5                      # how long a dash lasts if it hits nothing
@export var pause := 1.3                          # seconds between two dashes

@export_group("Flying")
@export var fly_speed := 55.0
@export var hover := Vector2(48, -30)             # where it waits between dashes, seen from her
@export var gravity := 520.0                      # only for falling when it dies

const BITE_EFFECT := preload("bite_effect.tscn")
const CEILING := 12.0                             # from the middle of the frame to its feet when it hangs
const BODY := 5.0

var state := State.SLEEP
var home := Vector2.ZERO
var _t := 0.0
var _wait := 0.0
var _unseen := 0.0
var _stuck := 0.0
var _dir := Vector2.RIGHT
var _seen := Vector2.ZERO                         # where it saw her last

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var _mask := collision_mask

func _ready() -> void:
	sprite.scale = Vector2.ONE * pixel_size
	$Shape.shape.radius = BODY * pixel_size
	sprite.animation_finished.connect(_on_animation_finished)
	await get_tree().physics_frame
	_find_ceiling()
	if state == State.SLEEP:
		_go(State.SLEEP)
		sprite.frame = randi() % sprite.sprite_frames.get_frame_count("sleep")      # so a group does not breathe together

# --- what the game calls ---

# Wakes it, for example when she hits it in its sleep, or makes noise.
func wake_up() -> void:
	if state == State.SLEEP or state == State.TO_SLEEP:
		_go(State.WAKE)

func die() -> void:
	if state == State.FALL or state == State.LAND:
		return
	velocity = Vector2(0, -40) * pixel_size
	collision_layer = 0
	collision_mask = walls
	_go(State.FALL)
	died.emit()

func is_dead() -> bool:
	return state == State.FALL or state == State.LAND

# --- the rest ---

func _go(s: State) -> void:
	state = s
	_t = 0.0
	match s:
		State.SLEEP: velocity = Vector2.ZERO; sprite.play("sleep")
		State.WAKE: _unseen = 0.0; _wait = 0.5; _seen = _middle() if is_instance_valid(target) else global_position; sprite.play("wake")
		State.FLY: sprite.play("fly")
		State.WINDUP: sprite.play("windup", 2.0 / 6.0 / windup_time)
		State.DASH: sprite.play("dash")
		State.BITE: sprite.play("bite")
		State.RETURN: _stuck = 0.0; sprite.play("fly")
		State.TO_SLEEP: velocity = Vector2.ZERO; sprite.play("to_sleep")
		State.FALL: sprite.play("death")
		State.LAND:
			velocity = Vector2.ZERO
			sprite.position.y = (BODY - CEILING) * pixel_size       # it lies on the ground, not in it
			sprite.play("death_land")

func _physics_process(delta: float) -> void:
	_t += delta
	_wait -= delta
	var has_target := is_instance_valid(target)
	var to := _middle() - global_position if has_target else Vector2.ZERO
	var far := to.length() / pixel_size
	var sees := has_target and far <= forget_range and _clear(_middle())
	if sees:
		_seen = _middle()
	match state:
		State.SLEEP:
			if sees and far <= notice_range:
				_face(to.x)
				_go(State.WAKE)
		State.FLY:
			_unseen = 0.0 if sees else _unseen + delta
			if _unseen >= forget_after or not has_target:
				_go(State.RETURN)
				return
			var there := _seen - global_position             # it does not know where she is when it cannot see her
			_face(there.x)
			var side := -1.0 if there.x > 0.0 else 1.0
			var spot := _seen + Vector2(hover.x * side, hover.y + sin(_t * 4.0) * 4.0) * pixel_size
			_fly_to(spot, delta)
			if sees and _wait <= 0.0 and far <= dash_range:
				_go(State.WINDUP)
		State.WINDUP:
			_face(to.x)
			velocity = -to.normalized() * 14.0 * pixel_size
			move_and_slide()
			if _t >= windup_time:
				_dir = to.normalized() if has_target else _dir       # from here on it does not turn anymore: she can dodge
				_go(State.DASH)
		State.DASH:
			velocity = _dir * dash_speed * pixel_size
			move_and_slide()
			if has_target and _touches():
				_bite()
			elif _t >= dash_time or get_slide_collision_count() > 0:
				_end_dash()
		State.BITE:
			if _t > 0.12:
				velocity = velocity.move_toward(Vector2(-signf(_dir.x) * 60.0, -60.0) * pixel_size, 700.0 * pixel_size * delta)
				move_and_slide()
		State.RETURN:
			if sees and far <= notice_range and _wait <= 0.0:
				_unseen = 0.0
				_go(State.FLY)
				return
			_face(home.x - global_position.x)
			var before := global_position
			_fly_to(home, delta)
			_stuck = _stuck + delta if global_position.distance_to(before) < fly_speed * pixel_size * delta * 0.2 else 0.0
			if _stuck > 1.0:
				collision_mask = 0                                   # a wall is in the way: nobody is looking, it goes through
			if global_position.distance_to(home) < 2.0 * pixel_size:
				global_position = home
				collision_mask = _mask
				_go(State.TO_SLEEP)
		State.FALL:
			velocity.y = minf(velocity.y + gravity * pixel_size * delta, 320.0 * pixel_size)
			var hit := move_and_collide(velocity * delta)
			if hit and hit.get_normal().y < -0.5:
				_go(State.LAND)
			elif hit:
				velocity.x = 0.0
			elif _t > 6.0:
				queue_free()                                         # it fell out of the room

func _on_animation_finished() -> void:
	match state:
		State.WAKE: _go(State.FLY)
		State.BITE: _end_dash()
		State.TO_SLEEP: _go(State.SLEEP)
		State.FALL: sprite.play("death_fall")
		State.LAND: queue_free()

func _bite() -> void:
	velocity = Vector2.ZERO
	var fx: AnimatedSprite2D = BITE_EFFECT.instantiate()
	target.add_child(fx)
	fx.global_position = _middle()
	fx.global_scale = Vector2.ONE * pixel_size
	fx.animation_finished.connect(fx.queue_free)
	fx.play("bite_effect")
	_go(State.BITE)
	bit.emit(target)

func _end_dash() -> void:
	_wait = pause
	_go(State.FLY)

func _touches() -> bool:
	var d := (_middle() - global_position).abs() / pixel_size
	return d.x <= target_half.x + BODY and d.y <= target_half.y + BODY

func _middle() -> Vector2:
	return target.global_position + target_middle * pixel_size

func _fly_to(spot: Vector2, delta: float) -> void:
	var d := spot - global_position
	var want := d.limit_length(fly_speed * pixel_size) if d.length() > 1.0 else Vector2.ZERO
	velocity = velocity.move_toward(want, 220.0 * pixel_size * delta)
	move_and_slide()

func _face(x: float) -> void:
	if absf(x) > 2.0 * pixel_size:
		sprite.flip_h = x < 0.0

func _ray(from: Vector2, to: Vector2) -> Dictionary:
	var q := PhysicsRayQueryParameters2D.create(from, to, walls)
	q.exclude = [get_rid()]
	if target is CollisionObject2D:
		q.exclude = [get_rid(), target.get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(q)

func _clear(to: Vector2) -> bool:
	return _ray(global_position, to).is_empty()

func _find_ceiling() -> void:
	var hit := _ray(global_position, global_position + Vector2(0, -200) * pixel_size)
	if hit:
		global_position.y = hit.position.y + CEILING * pixel_size
	else:
		push_warning("Bat: there is no ceiling above " + str(get_path()))
	home = global_position
