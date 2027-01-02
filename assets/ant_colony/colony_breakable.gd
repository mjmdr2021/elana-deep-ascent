class_name ColonyBreakable
extends "res://assets/ant_nest/nest_breakable.gd"
# Larvae or fungus. It works like the egg sac: call hit() when an attack touches it.
# If there is a sprite named Alive, that one moves until it is hit.

@export var front_z := 0       # z_index while it bursts, so that it can cover Elana
@export var alive_fps := 9.0

var _alive_time := randf() * 10.0

func reset() -> void:
	super()
	$Sprite.z_index = 0

func _process(delta: float) -> void:
	var alive := get_node_or_null("Alive") as Sprite2D
	if _time < 0.0:
		if alive:
			_alive_time += delta
			alive.visible = true
			$Sprite.visible = false
			alive.frame = int(_alive_time * alive_fps) % alive.hframes
		return
	if not visible:
		return
	if alive:
		alive.visible = false
	$Sprite.visible = true
	$Sprite.z_index = front_z
	_time += delta
	var last: int = $Sprite.hframes * $Sprite.vframes - 1
	var f := 1 + int(_time * fps)
	$Sprite.frame = mini(f, last)
	if f > last and not keep_last_frame:
		hide()
