class_name SwarmHole
extends Node2D
# Small wall hole that releases a batch of Swarmers when Elana gets close.
# Spawns are permanent across room visits, same as AntHole's max_total.

signal swarm_out(swarmers: Array)

const SWARMER_SCENE = preload("res://ant_swarmer.tscn")

@export var batch_size := 3
@export var max_total := 6              # 0 = never stops
@export var seconds_between := 2.5
@export var near := 70.0
@export var player_group := "player"
@export var spawn_radius := 24.0
@export var floor_offset := 20.0        # how far below the hole's origin the ground actually is

var _made := 0
var _wait := 0.0

func _ready() -> void:
	_made = GameData.get_purchased_count(get_tree().current_scene.scene_file_path, name)

func _process(delta: float) -> void:
	_wait = maxf(0.0, _wait - delta)
	if _wait > 0.0 or (max_total > 0 and _made >= max_total):
		return
	var p := get_tree().get_first_node_in_group(player_group) as Node2D
	if p and global_position.distance_to(p.global_position) < near:
		_spawn_batch()

func _spawn_batch() -> void:
	var count := batch_size
	if max_total > 0:
		count = mini(count, max_total - _made)
	if count <= 0:
		return
	var spawned: Array = []
	var base := global_position + Vector2(0, floor_offset)
	for i in count:
		var s = SWARMER_SCENE.instantiate()
		var angle := randf() * TAU
		var dist := randf() * spawn_radius
		get_parent().add_child(s)
		s.global_position = base + Vector2(cos(angle), sin(angle)) * dist
		spawned.append(s)
	_made += count
	GameData.add_purchased_count(get_tree().current_scene.scene_file_path, name, count)
	_wait = seconds_between
	swarm_out.emit(spawned)
