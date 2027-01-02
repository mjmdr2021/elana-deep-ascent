@tool
class_name SapPillar
extends Node2D
# Pillar from the floor to the ceiling. Only decor. The origin is the middle of its bottom.

@export_range(2, 60) var tiles := 6:      # height, 1 tile = 16 pixels
	set(v):
		tiles = v
		if is_node_ready():
			_build()

func _ready() -> void:
	_build()

func _build() -> void:
	var h := tiles * 16.0
	$Top.position = Vector2(-12, -h)
	$Middle.position = Vector2(-12, 16 - h)
	$Middle.visible = tiles > 2
	$Middle.region_rect = Rect2(0, 0, 24, maxf(h - 32.0, 1.0))
	$Bottom.position = Vector2(-12, -16)
