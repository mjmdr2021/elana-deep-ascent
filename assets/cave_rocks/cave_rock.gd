@tool
class_name CaveRock
extends Node2D
# A rock, stalactite or stalagmite. Only decor: no collision, no damage.
# Origin: middle of the bottom, on the floor line. For stalactites: middle of the top, on the ceiling line.

enum Room { CAVE, MINING_AREA, ANT_INFESTED_AREA, ANT_COLONY }
enum Shape { ROCK_SMALL, ROCK_MEDIUM, ROCK_FLAT, ROCK_BIG, ROCK_PILE, STALAGMITE_SMALL, STALAGMITE_BIG, STALAGMITE_GROUP, STALACTITE_SMALL, STALACTITE_BIG, STALACTITE_GROUP }
enum Depth { FAR, NEAR, FRONT }

# Drawing order. FAR and NEAR go between the back wall and everything else. FRONT covers everything but the UI.
const Z := { Depth.FAR: -20, Depth.NEAR: -19, Depth.FRONT: 100 }

const ROOM_NAMES := ["cave", "mine", "nest", "colony"]
const SHAPE_NAMES := ["rock_small", "rock_medium", "rock_flat", "rock_big", "rock_pile", "stalagmite_small", "stalagmite_big", "stalagmite_group", "stalactite_small", "stalactite_big", "stalactite_group"]
# Color of the back wall in each room.
const WALLS := [Color("452918"), Color("3b2618"), Color("391d14"), Color("281214")]
const MIX := { Depth.FAR: Vector2(0.72, 0.66), Depth.NEAR: Vector2(0.6, 0.88) }   # how much wall color, how dark
const SUNK := 4.0      # front rocks go this many pixels into the floor or ceiling
const SHADER := preload("background_rock.gdshader")

@export var room := Room.CAVE:
	set(v):
		room = v
		_build()
@export var shape := Shape.ROCK_MEDIUM:
	set(v):
		shape = v
		_build()
@export var depth := Depth.NEAR:
	set(v):
		depth = v
		_build()
@export var flip := false:
	set(v):
		flip = v
		_build()

@export_group("See through")
@export var see_through := false          # only for FRONT: fades while the player is behind it
@export_range(0.0, 1.0) var see_through_alpha := 0.45
@export var player_group := "player"

static var _materials := {}

func _ready() -> void:
	_build()
	set_process(see_through and depth == Depth.FRONT and not Engine.is_editor_hint())

func _build() -> void:
	if not is_node_ready():
		return
	var s: Sprite2D = $Sprite
	var folder := "front" if depth == Depth.FRONT else "back"
	s.texture = load("%s/%s/%s_%s.png" % [(get_script() as Script).resource_path.get_base_dir(), folder, ROOM_NAMES[room], SHAPE_NAMES[shape]])
	s.flip_h = flip
	var size := s.texture.get_size()
	var sunk := SUNK if depth == Depth.FRONT else 0.0
	var y := -sunk if shape >= Shape.STALACTITE_SMALL else sunk - size.y
	s.offset = Vector2(-floorf(size.x / 2.0), y)
	s.material = null if depth == Depth.FRONT else _material()
	z_as_relative = false
	z_index = Z[depth]

func _material() -> ShaderMaterial:
	var key := room * 10 + depth
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("wall", WALLS[room])
		m.set_shader_parameter("amount", MIX[depth].x)
		m.set_shader_parameter("dark", MIX[depth].y)
		_materials[key] = m
	return _materials[key]

func _process(delta: float) -> void:
	var p := get_tree().get_first_node_in_group(player_group) as Node2D
	var s: Sprite2D = $Sprite
	var hidden := p != null and s.get_rect().grow(3.0).has_point(s.to_local(p.global_position))
	s.modulate.a = move_toward(s.modulate.a, see_through_alpha if hidden else 1.0, delta * 4.0)
