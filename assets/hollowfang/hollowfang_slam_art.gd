class_name HollowfangSlamArt
extends Sprite2D
# Hollowfang's head slam: he roars, whips his head over and hits the ground with his eyes shut.
# Call attack(). The signals tell the game when things happen.

signal roar_started          # his mouth is wide open. Play the roar sound here
signal roar_ended            # his head starts to swing
signal hit_ground            # his head hits the ground. The damage starts here
signal eyes_opened           # he starts to get up. The time to hit his head is over
signal finished

const ROAR := 4              # frames, counted from 0
const SWING := 9
const HIT := 13
const UP := 16
const TIMES := [0.12, 0.08, 0.07, 0.08, 0.075, 0.075, 0.075, 0.075, 0.075, 0.06, 0.05, 0.045, 0.045, 0.07, 0.07, 0.38, 0.08, 0.09, 0.09, 0.09, 0.09, 0.09]

@export var roar_time := 0.9             # how long he roars, in seconds. He keeps shaking as long as it lasts
@export var down_time := 0.38            # how long his head stays on the ground
@export_range(0.3, 3.0, 0.05) var speed := 1.0
@export var fx: BossFx                   # smoke and debris
@export var shake: CameraShake           # leave it empty if the game has its own camera shake

@export_group("How strong")
@export var hit_shake := 7.0             # in art pixels
@export var roar_shake := 1.6

const HEAD := Vector2(428, 224)          # where his head hits the ground, in the picture

var running := false
var _t := 0.0

func _ready() -> void:
	centered = false
	hframes = 8
	vframes = 3
	frame = 0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func attack() -> void:
	if running:
		return
	running = true
	_go(0)

# Stops at once, for example when he dies.
func cancel() -> void:
	running = false
	frame = 0
	if shake:
		shake.stop()

func _process(delta: float) -> void:
	if not running:
		return
	_t -= delta * speed
	while running and _t <= 0.0:
		if frame + 1 >= TIMES.size():
			running = false
			frame = 0
			finished.emit()
			return
		_go(frame + 1)

func _go(f: int) -> void:
	# the roar repeats its 5 frames until roar_time is over
	if f == SWING and _roar_left > 0.0:
		f = ROAR
	frame = f
	var time: float = down_time if f == HIT + 2 else TIMES[f]
	_t += time
	if f == 0:
		_t = time
		_roar_left = roar_time
		_roaring = false
	elif f >= ROAR and f < SWING:
		if not _roaring:
			_roaring = true
			roar_started.emit()
			if shake:
				shake.rumble(roar_shake, roar_time / speed)
			if fx:
				fx.roar(to_global(Vector2(330, 0)), roar_time / speed)
		_roar_left -= time
	elif f == SWING:
		roar_ended.emit()
	elif f == HIT:
		hit_ground.emit()
		if shake:
			shake.hit(hit_shake)
		if fx:
			fx.slam(to_global(HEAD))
	elif f == UP:
		eyes_opened.emit()

var _roar_left := 0.0
var _roaring := false
