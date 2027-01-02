class_name HollowfangDeathArt
extends Sprite2D
# His death: he takes the last hit, screams, goes weak, falls, and the light in his eye goes out. The last picture is his dead body.
# The tail is in these pictures, so hide the normal tail while this node shows.
#   die()       plays it once, then he stays like that
#   lie_dead()  shows the dead body right away, for when she comes back later

signal scream_started
signal hit_ground                        # his head hits the floor
signal died                              # the last picture is reached. He stays visible

const TIMES: Array[float] = [0.12, 0.06, 0.09, 0.075, 0.075, 0.075, 0.075, 0.075, 0.075, 0.075, 0.075, 0.11, 0.13, 0.14, 0.2, 0.17, 0.16, 0.08, 0.06, 0.05, 0.045, 0.07, 0.07, 0.06, 0.09, 0.3, 0.16, 0.32, 0.16, 0.22, 0.3]
const SCREAM := 3
const SCREAM_END := 11
const HIT := 21
const HIT_AGAIN := 24                     # he bounced and falls down again
const FLOOR := 224.0

@export var fx: BossFx
@export var shake: CameraShake
@export var scream_time := 0.6           # the scream repeats for this long
@export var scream_shake := 2.5
@export var fall_shake := 8.0

var running := false
var _t := 0.0
var _left := 0.0

func _ready() -> void:
	centered = false
	hframes = 6
	vframes = 6
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func die() -> void:
	if not running:
		running = true
		frame = 0
		_t = TIMES[0]

func lie_dead() -> void:
	running = false
	frame = TIMES.size() - 1

func _process(delta: float) -> void:
	if not running:
		return
	_left -= delta
	_t -= delta
	while running and _t <= 0.0:
		var next := frame + 1
		if next == SCREAM_END and _left > 0.0:
			next = SCREAM
		if next >= TIMES.size():
			running = false
			died.emit()
			return
		var again := next < frame
		frame = next
		_t += TIMES[next]
		if not again:
			_event(next)

func _event(f: int) -> void:
	match f:
		SCREAM:
			_left = scream_time
			if shake:
				shake.rumble(scream_shake, scream_time)
			if fx:
				fx.roar(to_global(Vector2(330, 0)), scream_time)
			scream_started.emit()
		HIT:
			if shake:
				shake.hit(fall_shake)
			if fx:
				for d: Vector2 in [Vector2(330, 0.5), Vector2(420, 0.7), Vector2(505, 0.9)]:
					fx.slam(to_global(Vector2(d.x, FLOOR)), d.y)
			hit_ground.emit()
		HIT_AGAIN:
			if shake:
				shake.hit(fall_shake * 0.35)
			if fx:
				fx.crumble(to_global(Vector2(480, FLOOR)), 1.3)
