@tool
class_name MineLadder
extends Area2D
# Ladder that Elana can climb. The origin is the middle of its bottom.
# It only says where the ladder is. The climbing itself is in the player's script, see README.md.

@export_range(1, 60) var tiles := 3:      # height, 1 tile = 16 pixels
	set(v):
		tiles = v
		if is_node_ready():
			_build()

func _ready() -> void:
	_build()

func _build() -> void:
	var h := tiles * 16.0
	$Sprite.region_rect = Rect2(0, 0, 16, h)
	$Sprite.position = Vector2(-8, -h)
	var s := RectangleShape2D.new()
	s.size = Vector2(8, h)
	$Shape.shape = s
	$Shape.position = Vector2(0, -h / 2.0)
	$Top.position = Vector2(0, -h)

# Heights in the level, for the player's script.
func top_y() -> float:
	return to_global(Vector2(0, -tiles * 16.0)).y

func bottom_y() -> float:
	return global_position.y

# The small floor on top of the ladder. Let her pass it while she climbs.
func top_floor() -> StaticBody2D:
	return $Top
