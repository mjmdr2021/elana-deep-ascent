@tool
class_name NestDecor
extends Node2D
# Skulls, egg shells, fangs, scales and rocks for Hollowfang's nest. Only decor: no collision, no damage.
# Origin: on the floor line for everything that stands or lies on the ground, on the ceiling line for
# stalactites, and in the middle for the BACK_ rocks.

enum Piece { SKULL, SKULL_HALF_BURIED, SKULL_FEW_A, SKULL_FEW_B, SKULL_PILE_SMALL, SKULL_PILE_LOW, SKULL_PILE, SKULL_PILE_CORNER, SKULL_PILE_BURIED, SKULL_PILE_BONES, RIBS_HALF_BURIED, SHELL_CUP, SHELL_TIPPED, SHELL_TIPPED_BIG, SHELL_TALL, SHELL_DOME, SHELL_SPLIT, SHELL_HALF_BURIED, SHELL_PILE, SHELL_PIECE_A, SHELL_PIECE_B, SHELL_PIECE_C, SHELL_SHARDS, SHELL_BITS, FANG_LYING, FANG_BROKEN, SCALES_LOOSE_A, SCALES_LOOSE_B, SCALES_LOOSE_C, SCALES_CORNER, SCALES_CORNER_SMALL, SCALES_PILE, SCALES_LEANING, ROCK_SMALL, ROCK_MEDIUM, ROCK_FLAT, ROCK_TALL, ROCK_BIG, ROCK_PILE, ROCK_SCALES_A, ROCK_SCALES_B, ROCK_SCALES_C, STALAGMITE_SMALL, STALAGMITE_BIG, STALAGMITE_GROUP, STALAGMITE_SCALES_A, STALAGMITE_SCALES_B, FANG_FLOOR_A, FANG_FLOOR_B, FANG_FLOOR_PAIR, STALACTITE_SMALL, STALACTITE_BIG, STALACTITE_GROUP, STALACTITE_SCALES_A, STALACTITE_SCALES_B, BACK_ROCK_A, BACK_ROCK_B, BACK_ROCK_C, BACK_ROCK_SCALES, BACK_ROCK_SKIN }
enum Depth { FAR, NEAR, NORMAL }

# Drawing order. See the README before you change these.
const Z := { Depth.FAR: -20, Depth.NEAR: -19, Depth.NORMAL: 1 }
const Z_BACK_ROCK := -18
const WALL := Color("392c1f")      # color of the back wall in this room, without lights
const MIX := { Depth.FAR: Vector2(0.72, 0.66), Depth.NEAR: Vector2(0.6, 0.88) }   # how much wall color, how dark
const SUNK := { Piece.FANG_FLOOR_A: 8, Piece.FANG_FLOOR_B: 7, Piece.FANG_FLOOR_PAIR: 7 }   # pixels of the crack below the floor line
const SHADER := preload("nest_background.gdshader")

@export var piece := Piece.SKULL_PILE:
	set(v):
		piece = v
		_build()
@export var depth := Depth.NORMAL:      # FAR and NEAR mix it into the back wall. Good for rocks and stalagmites
	set(v):
		depth = v
		_build()
@export var flip := false:
	set(v):
		flip = v
		_build()

static var _materials := {}

func _ready() -> void:
	_build()

func _build() -> void:
	if not is_node_ready():
		return
	var s: Sprite2D = $Sprite
	var id: String = Piece.keys()[piece].to_lower()
	s.texture = load("%s/decor/%s.png" % [(get_script() as Script).resource_path.get_base_dir(), id])
	s.flip_h = flip
	var size := s.texture.get_size()
	var back := id.begins_with("back_")
	var y: float = SUNK.get(piece, 0) - size.y
	if id.begins_with("stalactite"):
		y = 0.0
	elif back:
		y = -floorf(size.y / 2.0)
	s.offset = Vector2(-floorf(size.x / 2.0), y)
	s.material = null if depth == Depth.NORMAL else _material()
	z_as_relative = false
	z_index = Z_BACK_ROCK if back and depth == Depth.NORMAL else Z[depth]

func _material() -> ShaderMaterial:
	if not _materials.has(depth):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("wall", WALL)
		m.set_shader_parameter("amount", MIX[depth].x)
		m.set_shader_parameter("dark", MIX[depth].y)
		_materials[depth] = m
	return _materials[depth]
