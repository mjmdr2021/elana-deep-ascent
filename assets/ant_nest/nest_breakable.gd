class_name NestBreakable
extends CollisionObject2D
# Egg sac or cocoon. It breaks when hit and drops nothing.
# Call hit() when one of Elana's attacks touches it.

signal broken

@export var hits := 1
@export var fps := 15.0
@export var keep_last_frame := false      # the hanging cocoon leaves its threads on the ceiling

@onready var _left := hits
var _time := -1.0

func _ready() -> void:
	if GameData.is_removed(get_tree().current_scene.scene_file_path, name):
		_left = 0
		_time = 1.0 / fps * $Sprite.hframes
		hide()
		$Shape.set_deferred("disabled", true)

func on_hit(_hit_direction: int, _damage: int, _is_magic: bool = false, _attacker: Node = null) -> void:
	hit()

func on_elemental_hit(_element: String, hit_direction: int, damage: int, attacker: Node = null) -> void:
	on_hit(hit_direction, damage, true, attacker)

func hit() -> void:
	if _time >= 0.0:
		return
	_left -= 1
	$Sprite.frame = 1
	if _left > 0:
		await get_tree().create_timer(0.07).timeout
		if _time < 0.0:
			$Sprite.frame = 0
		return
	_time = 0.0
	$Shape.set_deferred("disabled", true)
	GameData.mark_removed(get_tree().current_scene.scene_file_path, name)
	broken.emit()

# Whole again. Use it when the room is entered again and was not loaded from new.
func reset() -> void:
	_left = hits
	_time = -1.0
	show()
	$Sprite.frame = 0
	$Shape.set_deferred("disabled", false)

func _process(delta: float) -> void:
	if _time < 0.0 or not visible:
		return
	_time += delta
	var last: int = $Sprite.hframes - 1
	var f := 1 + int(_time * fps)
	$Sprite.frame = mini(f, last)
	if f > last and not keep_last_frame:
		hide()
