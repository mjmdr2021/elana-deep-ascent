@tool
class_name WallRock
extends StaticBody2D
# A rock that sticks out of a side wall. The player jumps up through it and lands on top, like the ledges.
# Origin: on the surface of the wall, at the height where the player stands.

enum Shape { SMALL, MEDIUM, LONG, SHARP, DOUBLE, SKIN_A, SKIN_B, SKIN_C, SCALES_A, SCALES_B, SCALES_C, SCALES_D }
enum Look { NEST, CAVE }
enum Side { LEFT_WALL, RIGHT_WALL }

const IN_WALL := 4.0       # the first 4 pixels of the picture sit on top of the wall tile
const Z := 1               # in front of the terrain, behind the player
# Pixels from the top of the picture to where the player stands.
const TOP := { Shape.SMALL: 5, Shape.MEDIUM: 5, Shape.LONG: 5, Shape.SHARP: 5, Shape.DOUBLE: 4, Shape.SKIN_A: 7, Shape.SKIN_B: 10, Shape.SKIN_C: 8, Shape.SCALES_A: 9, Shape.SCALES_B: 9, Shape.SCALES_C: 9, Shape.SCALES_D: 8 }
# Where she can stand: how far down from the origin, and how far it sticks out of the wall. SHARP rocks are only decor.
const STAND := {
	Shape.SMALL: [Vector2(0, 10)], Shape.SCALES_C: [Vector2(0, 10)],
	Shape.MEDIUM: [Vector2(0, 19)], Shape.SCALES_A: [Vector2(0, 19)], Shape.SKIN_C: [Vector2(0, 19)],
	Shape.LONG: [Vector2(0, 29)], Shape.SCALES_B: [Vector2(0, 29)], Shape.SKIN_A: [Vector2(0, 29)],
	Shape.DOUBLE: [Vector2(0, 11), Vector2(12, 17)], Shape.SCALES_D: [Vector2(0, 11), Vector2(12, 17)],
}

@export var shape := Shape.MEDIUM:
	set(v):
		shape = v
		_build()
@export var look := Look.NEST:             # CAVE has the colors of the normal cave. Only for SMALL to DOUBLE
	set(v):
		look = v
		_build()
@export var side := Side.LEFT_WALL:
	set(v):
		side = v
		_build()
@export var can_stand := true:             # off = only decor
	set(v):
		can_stand = v
		_build()

func _ready() -> void:
	_build()

func _build() -> void:
	if not is_node_ready():
		return
	var s: Sprite2D = $Sprite
	var id: String = Shape.keys()[shape].to_lower()
	var set_name := "cave" if look == Look.CAVE and shape <= Shape.DOUBLE else "nest"
	s.texture = load("%s/wall_rocks/%s_%s.png" % [(get_script() as Script).resource_path.get_base_dir(), set_name, id])
	var right := side == Side.RIGHT_WALL
	s.flip_h = right
	s.offset = Vector2(IN_WALL - s.texture.get_width() if right else -IN_WALL, -TOP[shape])
	z_as_relative = false
	z_index = Z
	var spots: Array = STAND.get(shape, []) if can_stand else []
	for i in 2:
		var c := get_node("Stand%d" % (i + 1)) as CollisionShape2D
		c.set_deferred("disabled", i >= spots.size())
		c.visible = i < spots.size()
		if i < spots.size():
			var r := RectangleShape2D.new()
			r.size = Vector2(spots[i].y, 4)
			c.shape = r
			c.position = Vector2(spots[i].y / 2.0 * (-1.0 if right else 1.0), spots[i].x + 2.0)
