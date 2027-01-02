class_name CaveAir
extends Node2D
# Slow fog and floating dust for the whole game. Put it once in the game. It follows the camera by itself.

enum Room { CAVE, MINE, ANT_NEST, ANT_COLONY, HOLLOWFANG, MAGMA }

# Drawing order. The fog is between the back wall and the terrain, the dust is in front of everything but the UI.
const Z_FOG := -17
const Z_DUST := 90

# fog color, fog amount, dust color, dust amount, speed
const LOOK := {
	Room.CAVE: [Color("9e7354"), 0.5, Color("ffdba3"), 0.7, 1.0],
	Room.MINE: [Color("a8845c"), 0.62, Color("ffe3b0"), 0.9, 0.9],
	Room.ANT_NEST: [Color("a8644a"), 0.5, Color("ffc59a"), 0.65, 1.0],
	Room.ANT_COLONY: [Color("a3584e"), 0.6, Color("ffc27a"), 0.6, 0.8],
	Room.HOLLOWFANG: [Color("9c8560"), 0.6, Color("f2e2b8"), 0.75, 0.7],
	Room.MAGMA: [Color("b0583a"), 0.55, Color("ff9a4a"), 0.9, 1.6],
}

@export var room := Room.CAVE:
	set(v):
		room = v
		if is_node_ready():
			change_to(v, 0.0)
@export_range(0.0, 2.0, 0.05) var fog := 1.0         # 1 = as in LOOK, 0 = off
@export_range(0.0, 2.0, 0.05) var dust := 1.0
@export var pixel_size := 1.0                        # size of one art pixel in the world. 1 if the sprites are not scaled

var fog_color: Color
var fog_amount := 0.0
var dust_color: Color
var dust_amount := 0.0
var speed := 1.0
var _clock := 0.0
var _tween: Tween

@onready var _fog: ColorRect = $Fog
@onready var _dust: ColorRect = $Dust

func _ready() -> void:
	z_as_relative = false
	process_priority = 1000                          # after the camera
	_fog.z_as_relative = false
	_fog.z_index = Z_FOG
	$Copy.z_as_relative = false
	$Copy.z_index = Z_DUST
	_dust.z_as_relative = false
	_dust.z_index = Z_DUST
	change_to(room, 0.0)
	_process(0.0)

# Call this when Elana enters another kind of room. It fades from one look to the other.
func change_to(new_room: Room, seconds := 1.5) -> void:
	var look: Array = LOOK[new_room]
	var names := ["fog_color", "fog_amount", "dust_color", "dust_amount", "speed"]
	if _tween:
		_tween.kill()
	if seconds <= 0.0:
		for i in names.size():
			set(names[i], look[i])
		return
	_tween = create_tween().set_parallel()
	for i in names.size():
		_tween.tween_property(self, names[i], look[i], seconds)

func _process(delta: float) -> void:
	_clock += delta * speed
	# the part of the world that is on the screen now
	var seen := get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	var top := (seen.position / pixel_size).floor()
	var size := (seen.size / pixel_size).ceil()
	for r: ColorRect in [_fog, _dust]:
		r.global_position = (top - Vector2(16, 16)) * pixel_size
		r.size = (size + Vector2(32, 32)) * pixel_size
		var m: ShaderMaterial = r.material
		m.set_shader_parameter("view", Vector4(top.x, top.y, size.x, size.y))
		m.set_shader_parameter("pixel", pixel_size)
		m.set_shader_parameter("clock", _clock)
	_fog.material.set_shader_parameter("color", fog_color)
	_fog.material.set_shader_parameter("amount", clampf(fog_amount * fog, 0.0, 1.0))
	_dust.material.set_shader_parameter("color", dust_color)
	_dust.material.set_shader_parameter("amount", clampf(dust_amount * dust, 0.0, 1.0))
	_fog.visible = fog > 0.0
	_dust.visible = dust > 0.0
	$Copy.visible = dust > 0.0
