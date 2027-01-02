extends Area2D

# Ant Queen's egg — flies out of her (see fly_from/FLY_TIME, set by
# ant_queen.gd from AntQueenArt's egg_out signal), lands, then grows through
# 6 visual steps as hatch_time counts down. If Elana doesn't destroy it, it
# hatches into a Warrior Ant at its own position — same "destroy it or it
# hatches" shape as hollowfang_spit.gd's landed spits.

@export var hp: int = 15
@export var hatch_time: float = 10.0
# Fallback only — ant_queen.gd overwrites this with its own
# egg_hatch_vicinity_radius export on every egg it lays, same as hatch_time
# above. Matters if an egg is ever hand-placed in a scene without a queen.
@export var hatch_vicinity_radius: float = 30.0

# Set by ant_queen.gd right after spawning — the hatch timer only ticks while
# Elana is within hatch_vicinity_radius of THIS (her), not the egg itself, so
# a queen can be ignored entirely and her eggs just sit banked, unhatched,
# instead of quietly building an ambush while she's out of sight.
var queen: Node = null

# Set by ant_queen.gd (local space, matching position's own space) right
# before adding this to the tree — the egg flies here from the already-
# assigned `position` (its final resting/ground spot) over FLY_TIME seconds.
var fly_from: Vector2 = Vector2.ZERO

var skip_removed_check: bool = false
var _done: bool = false
var _hatch_timer: float = 0.0

var _land_pos: Vector2 = Vector2.ZERO
var _flying: bool = true
var _fly_t: float = 0.0
const FLY_TIME: float = 0.55

@onready var _art: AntEggArt = $AntEggArt
@onready var _hurt_shape: CollisionShape2D = $Hurtbox/CollisionShape2D

func _ready() -> void:
	add_to_group("enemy_projectiles")
	add_to_group("ant_eggs")
	_hatch_timer = hatch_time
	_land_pos = position
	position = fly_from
	# Stays in front for its whole life, not just the flight — it lands right
	# at her feet, under the overhang of her own belly art, where same-z
	# sibling order made it nearly invisible against her (2026-12-31, user
	# report: "i dont see her laying eggs").
	z_index = 1
	_art.born.connect(_on_born)
	_art.gone.connect(queue_free)
	_resize_hurtbox()

func _physics_process(delta: float) -> void:
	if _flying:
		_fly_t += delta
		var t: float = clampf(_fly_t / FLY_TIME, 0.0, 1.0)
		position = fly_from.lerp(_land_pos, t) + Vector2(0, -46.0 * 4.0 * t * (1.0 - t))
		if t >= 1.0:
			_flying = false
			_art.land()
		return
	if _done:
		return
	if not _player_in_hatch_vicinity():
		return
	_hatch_timer -= delta
	_art.grow((hatch_time - _hatch_timer) / hatch_time)
	_resize_hurtbox()
	if _hatch_timer <= 0.0:
		_hatch()

# Ask Jeff answer: the hurtbox grows in lockstep with the egg's visual size()
# across its 6 growth steps, instead of staying fixed.
func _resize_hurtbox() -> void:
	(_hurt_shape.shape as RectangleShape2D).size = _art.size()

# No queen reference (defensive — shouldn't happen via the normal spawn path)
# fails safe as "never hatches" rather than hatching unconditionally.
func _player_in_hatch_vicinity() -> bool:
	if not is_instance_valid(queen):
		return false
	var player = get_tree().get_first_node_in_group("player")
	return player != null and queen.global_position.distance_to(player.global_position) <= hatch_vicinity_radius

# The timer is over — shake, then burst. The real ant is made on the art's
# own born signal, not here (see _on_born below).
func _hatch() -> void:
	if _done:
		return
	_art.hatch()

func _on_born(where: Vector2) -> void:
	_done = true
	var ant = load("res://warrior_ant.tscn").instantiate()
	ant.position = get_parent().to_local(where)
	ant.skip_removed_check = true
	get_parent().call_deferred("add_child", ant)
	_hop_in(ant)

# Ask Jeff's README, Step 4, point 4: hop 17px to the side Elana is on
# (the other way if that side is walled), ~16px high, 0.4s — no attacking or
# touch damage during the hop, normal AI starts once it lands. is_stunned
# already gates both movement and attacks in base_enemy.gd; pausing physics
# entirely for the hop's duration keeps it from fighting the manual lerp.
func _hop_in(ant: Node) -> void:
	var player = get_tree().get_first_node_in_group("player")
	var dir: float = signf(player.global_position.x - ant.global_position.x) if player != null else 1.0
	if dir == 0.0:
		dir = 1.0
	var side := Vector2(17.0 * dir, 0.0)
	var query := PhysicsPointQueryParameters2D.new()
	query.position = ant.global_position + side
	query.collision_mask = 1  # terrain, same convention as _find_clear_egg_spot
	if not get_world_2d().direct_space_state.intersect_point(query, 1).is_empty():
		side.x = -side.x
	ant.is_stunned = true
	ant.call_deferred("set_physics_process", false)
	var start: Vector2 = ant.position
	var goal: Vector2 = start + side
	var tw := create_tween()
	tw.tween_method(func(t: float):
		if is_instance_valid(ant):
			ant.position = start.lerp(goal, t) + Vector2(0, -16.0 * 4.0 * t * (1.0 - t))
	, 0.0, 1.0, 0.4)
	tw.tween_callback(func():
		if is_instance_valid(ant):
			ant.set_physics_process(true)
			ant.is_stunned = false
	)

func on_hit(_hit_direction: int, dmg: int, _is_magic: bool = false, _attacker: Node = null) -> void:
	if _done:
		return
	hp -= dmg
	if hp <= 0:
		_done = true
		_art.break_egg()

func on_elemental_hit(_element: String, hit_direction: int, dmg: int, attacker: Node = null) -> void:
	on_hit(hit_direction, dmg, true, attacker)
