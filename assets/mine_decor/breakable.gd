class_name MineBreakable
extends StaticBody2D
# Barrel or crate. It blocks the way until it is broken. The origin is the middle of its bottom.
# Call hit() when one of Elana's attacks touches it.

signal broken

@export var hits := 1
@export_range(0.0, 1.0) var drop_chance := 1.0
@export var drop: PackedScene = preload("apple.tscn")

const FPS := 15.0
const FRAMES := 12

@onready var _left := hits
var _time := -1.0

# Stays broken across a real scene reload (death/respawn/load), matching the
# project's own ore_node.gd/breakable_floor.gd convention -- rooms here are
# siblings in one persistent full_map.tscn, not reloaded per visit, so simply
# walking away and back already leaves it broken; this only matters after an
# actual reload.
func _ready() -> void:
	if GameData.is_removed(get_tree().current_scene.scene_file_path, name):
		_left = 0
		_time = FRAMES / FPS
		hide()
		$Shape.disabled = true

# Adapter for elana.gd's shared _on_hitbox_area_entered() dispatcher (melee)
# and elemental_projectile.gd's _on_area_entered() (fireballs) -- both call
# on_hit()/on_elemental_hit() on whatever's under a hitbox-overlapping node
# named "Hurtbox", same as every enemy and ore_node/ore_mine. Damage/direction
# are ignored -- a breakable only cares about hit count, not damage amount.
# 2026-12-26, user explicit: "can i put a rule it can only be broken by
# weapons. not by fist?" -- bare-handed melee no longer counts, magic/fireballs
# still do (is_magic true bypasses the weapon check entirely).
func on_hit(_hit_direction: int, _damage: int, is_magic: bool = false, _attacker: Node = null) -> void:
	if not is_magic and GameData.current_weapon == "fist":
		return
	hit()

func on_elemental_hit(_element: String, hit_direction: int, damage: int, attacker: Node = null) -> void:
	on_hit(hit_direction, damage, true, attacker)

func hit() -> void:
	if _time >= 0.0:
		return
	_left -= 1
	if _left > 0:
		_flash()
		return
	_time = 0.0
	$Shape.set_deferred("disabled", true)
	$Sprite.frame = 1
	if drop and randf() < drop_chance:
		_drop.call_deferred()
	GameData.mark_removed(get_tree().current_scene.scene_file_path, name)
	broken.emit()

# Whole again. Use it when the room is entered again and was not loaded from new.
func reset() -> void:
	_left = hits
	_time = -1.0
	show()
	$Sprite.frame = 0
	$Shape.set_deferred("disabled", false)

func _flash() -> void:
	$Sprite.frame = 1
	await get_tree().create_timer(0.07).timeout
	if _time < 0.0:
		$Sprite.frame = 0

func _drop() -> void:
	var a: Node2D = drop.instantiate()
	a.position = position + Vector2(0, -6) * scale
	a.scale = scale
	get_parent().add_child(a)

func _process(delta: float) -> void:
	if _time < 0.0 or not visible:
		return
	_time += delta
	var f := 1 + int(_time * FPS)
	if f >= FRAMES:
		hide()
	else:
		$Sprite.frame = f
