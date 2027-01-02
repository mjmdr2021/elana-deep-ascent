class_name CameraShake
extends Node
# Shakes a Camera2D. Put it under the camera. It only uses the camera's offset and gives it back afterwards.

@export var fade := 0.45                 # seconds until a hit has faded out
@export var pixel_size := 1.0            # size of one art pixel in the world
@export_range(0.0, 1.0, 0.05) var amount := 1.0      # for a setting in the options menu. 0 = no shake

var _hit := 0.0
var _hit_left := 0.0
var _rumble := 0.0
var _rumble_left := 0.0
var _rumble_time := 1.0
var _t := 0.0
var _own := Vector2.ZERO
@onready var _camera: Camera2D = get_parent()

# one hard hit that fades out
func hit(strength: float) -> void:
	_hit = maxf(strength, _hit * _hit_left)
	_hit_left = 1.0

# a soft shaking for some time
func rumble(strength: float, seconds: float) -> void:
	_rumble = strength
	_rumble_time = maxf(seconds, 0.01)
	_rumble_left = _rumble_time

func stop() -> void:
	_hit_left = 0.0
	_rumble_left = 0.0

func _process(delta: float) -> void:
	_t += delta
	_hit_left = maxf(_hit_left - delta / fade, 0.0)
	_rumble_left = maxf(_rumble_left - delta, 0.0)
	var move := Vector2.ZERO
	if _hit_left > 0.0:                    # mostly up and down, like the ground jumping
		var a := _hit * _hit_left * _hit_left
		move += Vector2(sin(_t * 71.0) * a * 0.5, cos(_t * 83.0) * a)
	if _rumble_left > 0.0:
		var done := 1.0 - _rumble_left / _rumble_time
		var b := _rumble * minf(1.0, minf(done * 6.0, (1.0 - done) * 5.0))
		move += Vector2(sin(_t * 58.0) + sin(_t * 37.0), cos(_t * 49.0) + sin(_t * 67.0)) * b * 0.6
	move = (move * amount).round() * pixel_size
	_camera.offset += move - _own
	_own = move
