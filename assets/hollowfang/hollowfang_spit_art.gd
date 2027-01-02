class_name HollowfangSpitArt
extends Sprite2D
# Only the look of the Spit Volley. The game's hollowfang.gd decides when and where he shoots:
#   open()          at the start of the telegraph
#   look(angle)     as often as you like between the shots: his head follows the player
#   shoot(angle)    at every shot. Gives back where the egg comes out, in world coordinates
#   close()         after the last shot
# Angles in radians in the world, like (player - head).angle(). Any angle works, he turns his head to the closest pose.

signal closed

# The frames of the picture, counted from 0. The picture is 60 pixels taller at the top than the slam and thrust pictures.
const TOP := 60.0
const OPEN := [0, 1, 2]
const CLOSE := [18, 19]
# 5 head poses from up to down. Each one has 3 frames: ready, spit, kick back
const DIRECTIONS := [-45.0, -14.0, 16.0, 33.0, 52.0]             # degrees, 0 = straight forward, minus = up
const MOUTHS := [Vector2(404, 3), Vector2(426, 33), Vector2(435, 69), Vector2(420, 87), Vector2(397, 103)]
const OPEN_TIME := 0.08
const SPIT_TIME := 0.05
const KICK_TIME := 0.07
const TURN_TIME := 0.05                  # per pose when he follows the player

@export var fx: BossFx
@export var shake: CameraShake
@export var shot_shake := 1.5

enum { REST, OPENING, READY, SPIT, KICK, CLOSING }
var _state := REST
var _t := 0.0
var _pose := 2
var _wanted := 2

func _ready() -> void:
	centered = false
	offset = Vector2(0, -TOP)
	hframes = 5
	vframes = 4
	frame = 0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func open() -> void:
	_state = OPENING
	_t = 0.0
	frame = 0

func look(angle: float) -> void:
	_wanted = _best_pose(_local(angle))

func shoot(angle: float) -> Vector2:
	var a := _local(angle)
	_pose = _best_pose(a)
	_wanted = _pose
	_state = SPIT
	_t = 0.0
	frame = 4 + _pose * 3
	var from := to_global(MOUTHS[_pose])
	if fx:
		fx.shot(from, Vector2.from_angle(angle), 10)
	if shake:
		shake.hit(shot_shake)
	return from

# Where the egg would come out for this angle. Aim from here, not from the head's position, or low shots miss
func mouth(angle: float) -> Vector2:
	return to_global(MOUTHS[_best_pose(_local(angle))])

# The angle from his mouth to a point in the world. Use this to aim at the player
func aim_at(point: Vector2) -> float:
	var best := 0.0
	var best_off := INF
	for i in DIRECTIONS.size():
		var a := (point - to_global(MOUTHS[i])).angle()
		var off := absf(rad_to_deg(_local(a)) - DIRECTIONS[i])
		if off < best_off:
			best_off = off
			best = a
	return best

func close() -> void:
	_state = CLOSING
	_t = 0.0
	frame = CLOSE[0]

func cancel() -> void:
	_state = REST
	frame = 0

func _process(delta: float) -> void:
	_t += delta
	match _state:
		OPENING:
			frame = OPEN[mini(int(_t / OPEN_TIME), 2)]
			if _t >= OPEN_TIME * 3.0:
				_state = READY
				_t = 0.0
		READY:
			if _pose != _wanted and _t >= TURN_TIME:
				_pose += signi(_wanted - _pose)
				_t = 0.0
			frame = 3 + _pose * 3
		SPIT:
			if _t >= SPIT_TIME:
				_state = KICK
				_t = 0.0
				frame = 5 + _pose * 3
		KICK:
			if _t >= KICK_TIME:
				_state = READY
				_t = 0.0
		CLOSING:
			frame = CLOSE[mini(int(_t / OPEN_TIME), 1)]
			if _t >= OPEN_TIME * 2.0:
				cancel()
				closed.emit()

func _local(angle: float) -> float:                            # also right when he is mirrored
	return (to_local(global_position + Vector2.from_angle(angle)) - to_local(global_position)).angle()

func _best_pose(local_angle: float) -> int:
	var d := rad_to_deg(local_angle)
	var best := 0
	for i in DIRECTIONS.size():
		if absf(DIRECTIONS[i] - d) < absf(DIRECTIONS[best] - d):
			best = i
	return best
