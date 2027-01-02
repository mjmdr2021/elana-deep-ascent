extends "res://base_enemy.gd"

@export var speed: float = 40.0
@export var chase_speed: float = 80.0
# How far ahead $WallCheck probes during patrol — see _patrol_wall_ahead().
@export var patrol_wall_check_dist: float = 24.0
var hover_time: float = 0.0
var patrol_range: float = 100.0
var start_position: Vector2
var attack_zone_offset: float = 0.0

func _ready() -> void:
	super._ready()
	freeze_sprite_on_stun = false
	start_position = position
	attack_zone_offset = abs($AttackZone.position.x)

func _apply_gravity(delta: float) -> void:
	# assets/ants/README.md step 6, Flying Ant death: "falls with normal
	# gravity" once _run_ant_death_fall() below sets _dying_falls — every
	# other flying_enemy.gd-based enemy (crazed_bat, etc.) keeps the
	# unconditional hover below, same as before this existed.
	if _is_dying and _dying_falls:
		velocity.y += gravity * delta
		return
	hover_time += delta

func _move(_delta: float) -> void:
	if target:
		velocity = (target.global_position - global_position).normalized() * chase_speed
		direction = 1 if target.global_position.x >= global_position.x else -1
	else:
		if _patrol_wall_ahead():
			direction *= -1
		velocity.x = speed * direction
		velocity.y = sin(hover_time * 2.0) * 25.0
		if position.x > start_position.x + patrol_range:
			direction = -1
		elif position.x < start_position.x - patrol_range:
			direction = 1

# Reuses $WallCheck (already on every flying_enemy.tscn-based scene, same
# node _perform_attack() points at Elana) rather than adding a second
# RayCast2D — the two never run in the same frame anyway (this only fires
# while patrolling with no target; the attack check only fires once there
# IS one). Straight-ahead probe in whichever direction she's currently
# flying, terrain layer only, so patrol turns around at a real wall instead
# of just flying through it (the old fixed patrol_range distance check below
# still runs too, as a plain "don't wander too far" leash independent of
# this).
func _patrol_wall_ahead() -> bool:
	$WallCheck.target_position = Vector2(patrol_wall_check_dist * direction, 0)
	$WallCheck.force_raycast_update()
	return $WallCheck.is_colliding()

func _update_zones() -> void:
	super._update_zones()
	$AttackZone.position.x = attack_zone_offset * direction

# Layered on top of base_enemy.gd's generic walk/idle pick, which finds
# neither for the Flying Ant (its SpriteFrames only has fly/attack/drop_*/
# land) — fills in the one looping state it does have whenever it isn't
# attacking/stunned/dying. ant_type == "" (every non-ant flying_enemy.gd
# user) skips this entirely, unaffected.
func _update_sprite() -> void:
	super._update_sprite()
	if ant_type == "" or _is_dying or is_stunned or _sprite == null or _sprite.sprite_frames == null:
		return
	var attacking = attack_windup_timer > 0.0 or attack_anim_timer > 0.0
	if not attacking and _sprite.sprite_frames.has_animation("fly") and _sprite.animation != "fly":
		_sprite.play("fly")

# assets/ants/README.md step 6, Flying Ant — overrides base_enemy.gd's
# generic "death" hook (which would no-op here anyway; flying_ant has no
# "death" animation) with the drop_start -> drop_loop -> land sequence.
# Every other flying_enemy.gd user (ant_type == "") keeps the base behavior
# exactly as before this existed.
func on_death() -> void:
	if ant_type == "":
		super.on_death()
		return
	_is_dying = true
	_dying_falls = true
	target = null
	attack_windup_timer = 0.0
	attack_anim_timer = 0.0
	var hurtbox = get_node_or_null("Hurtbox")
	if hurtbox:
		hurtbox.set_deferred("monitoring", false)
	var attack_zone = get_node_or_null("AttackZone")
	if attack_zone:
		attack_zone.set_deferred("monitoring", false)
	_run_ant_death_fall()

func _run_ant_death_fall() -> void:
	if _sprite == null or _sprite.sprite_frames == null:
		return
	_sprite.flip_h = direction > 0
	if _sprite.sprite_frames.has_animation("drop_start"):
		_sprite.play("drop_start")
		await _sprite.animation_finished
	if not is_instance_valid(self):
		return
	if _sprite.sprite_frames.has_animation("drop_loop"):
		_sprite.play("drop_loop")
	while is_instance_valid(self) and not is_on_floor():
		await get_tree().physics_frame
	if not is_instance_valid(self):
		return
	if _sprite.sprite_frames.has_animation("land"):
		_sprite.play("land")

# death_linger_time() is read once, synchronously, before hit_handler.gd's
# _die() starts its own await — real fall time depends on how far above
# the floor this particular ant died, so it's estimated with a downward
# raycast rather than guessed as a flat constant. _run_ant_death_fall()
# above drives the actual animation swaps independently; this only needs
# to not let _die()'s queue_free() land before that sequence finishes.
func death_linger_time() -> float:
	if ant_type == "":
		return super.death_linger_time()
	var space_state = get_world_2d().direct_space_state
	var query = PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, 2000.0))
	query.collision_mask = 1
	var result = space_state.intersect_ray(query)
	var fall_distance: float = (result.position - global_position).length() if result else 600.0
	var fall_time: float = sqrt(2.0 * fall_distance / gravity)
	var drop_start_time: float = _anim_duration("drop_start")
	var land_time: float = _anim_duration("land")
	return drop_start_time + fall_time + land_time + 0.3

func _anim_duration(anim: String) -> float:
	if _sprite == null or _sprite.sprite_frames == null or not _sprite.sprite_frames.has_animation(anim):
		return 0.0
	var frame_count = _sprite.sprite_frames.get_frame_count(anim)
	var speed = _sprite.sprite_frames.get_animation_speed(anim)
	return float(frame_count) / speed if speed > 0.0 else 0.0
