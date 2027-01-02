extends "res://base_enemy.gd"

@export var enemy_type: GameData.EnemyType = GameData.EnemyType.PATROL
@export var enemy_kind: GameData.EnemyKind = GameData.EnemyKind.NORMAL
@export var speed: float = 30.0
@export var chase_speed: float = 50.0
var patrol_range: float = 100.0
var start_position: Vector2
var wall_flip_timer: float = 0.0
var stop_distance: float = 20.0

# assets/ants/README.md step 5 (jump) — layered on top of the EXISTING
# jump trigger/height below (enemy_kind == JUMPING, is_on_wall() &&
# is_on_floor(), JUMP_VELOCITY), not a new mechanic: "" means grounded/no
# override, else one of the 5 jump_* animation names, advanced by reading
# velocity.y/is_on_floor() each frame plus animation_finished for the two
# one-shot ends (jump_start -> jump_up, jump_land -> "").
const JUMP_NEAR_PEAK_SPEED: float = 40.0
var _jump_phase: String = ""

func _ready() -> void:
	super._ready()
	start_position = position
	if _sprite:
		_sprite.animation_finished.connect(_on_jump_anim_finished)

func _on_jump_anim_finished() -> void:
	if _jump_phase == "jump_start":
		_jump_phase = "jump_up"
	elif _jump_phase == "jump_land":
		_jump_phase = ""

func _update_sprite() -> void:
	if enemy_kind == GameData.EnemyKind.JUMPING and _sprite and _sprite.sprite_frames \
			and _sprite.sprite_frames.has_animation("jump_start"):
		if _jump_phase == "" and not is_on_floor():
			# Also covers walking off a ledge with no real jump at all —
			# goes straight to jump_down, skipping the launch-only phases.
			_jump_phase = "jump_down" if velocity.y >= -JUMP_NEAR_PEAK_SPEED else "jump_start"
		elif _jump_phase != "" and _jump_phase != "jump_start" and _jump_phase != "jump_land":
			if is_on_floor():
				_jump_phase = "jump_land"
			elif _jump_phase == "jump_up" and velocity.y >= -JUMP_NEAR_PEAK_SPEED:
				_jump_phase = "jump_top"
			elif _jump_phase == "jump_top" and velocity.y > JUMP_NEAR_PEAK_SPEED:
				_jump_phase = "jump_down"
		if _jump_phase != "":
			_sprite.flip_h = direction > 0
			if _sprite.animation != _jump_phase:
				_sprite.play(_jump_phase)
			return
	super._update_sprite()

func _move(_delta: float) -> void:
	if target:
		# global_position, not position — local position only lines up with
		# the target's when they share the same direct parent, which is
		# true for statically-placed enemies (siblings of Elana under the
		# room root) but not for swarm.gd's spawned Swarmers, which are
		# children of the Swarm spawner node itself. Comparing local
		# positions across two different coordinate spaces produced a
		# meaningless direction — which is what read as Swarmers "fleeing".
		var dist = abs(target.global_position.x - global_position.x)
		if dist > stop_distance:
			direction = sign(target.global_position.x - global_position.x)
			velocity.x = chase_speed * direction
		else:
			velocity.x = 0
		if enemy_kind == GameData.EnemyKind.JUMPING and is_on_wall() and is_on_floor():
			velocity.y = JUMP_VELOCITY
			# Set directly here, not inferred in _update_sprite(), so a jump
			# that re-triggers while jump_land is still playing (bouncing
			# repeatedly against a wall) cuts straight to jump_start instead
			# of getting stuck showing jump_land while actually airborne again.
			_jump_phase = "jump_start"
	elif enemy_type == GameData.EnemyType.PATROL:
		velocity.x = speed * direction
		if position.x > start_position.x + patrol_range:
			direction = -1
		elif position.x < start_position.x - patrol_range:
			direction = 1
		if is_on_wall() and wall_flip_timer <= 0:
			direction *= -1
			wall_flip_timer = 0.5
	elif enemy_type == GameData.EnemyType.STATIONARY:
		velocity.x = 0

func _update_zones() -> void:
	super._update_zones()
	# assets/ants/README.md step 3, user explicit (2026-12-31): leap/stab
	# reach further than the base attack, so the zone itself reaches further
	# too while one of them is actually playing (alt_attack_reach_bonus is
	# 0.0 for every enemy that doesn't set one).
	var reach_bonus = alt_attack_reach_bonus if _current_attack_anim == alt_attack_anim and alt_attack_anim != "" else 0.0
	$AttackZone.position.x = (12.0 + reach_bonus) * direction

func _tick_timers(delta: float) -> void:
	super._tick_timers(delta)
	wall_flip_timer -= delta
