class_name HollowfangThrustArt
extends Sprite2D
# Three thrusts: CA1, back, CA2, back to CA1, charge, CA3. The tail is its own sprite and only slides back.

signal thrust(number: int)               # 1, 2, 3: his head shoots forward. The damage starts here
signal bite(number: int)                 # full reach, his mouth snaps shut. The damage ends after this
signal charge_started                    # he shakes with his mouth open before the big one
signal charge_ended
signal finished

const TIMES := [0.14, 0.12, 0.045, 0.04, 0.05, 0.12, 0.08, 0.08, 0.14, 0.045, 0.04, 0.05, 0.13, 0.09, 0.09, 0.09, 0.07, 0.07, 0.07, 0.07, 0.04, 0.035, 0.05, 0.28, 0.09, 0.09, 0.09, 0.09, 0.09]
const TAIL := [Vector2(0, 0), Vector2(0, 0), Vector2(-32, 6), Vector2(-63, 11), Vector2(-72, 13), Vector2(-72, 13), Vector2(-40, 7), Vector2(-11, 2), Vector2(0, 0), Vector2(-35, 0), Vector2(-78, -1), Vector2(-109, -1), Vector2(-109, -1), Vector2(-92, 5), Vector2(-78, 11), Vector2(-72, 13), Vector2(-72, 13), Vector2(-72, 13), Vector2(-72, 13), Vector2(-72, 13), Vector2(-108, 15), Vector2(-155, 18), Vector2(-184, 20), Vector2(-184, 20), Vector2(-139, 7), Vector2(-93, -1), Vector2(-54, 0), Vector2(-22, 0), Vector2(-5, 0)]
const THRUST := [2, 9, 20]               # frames, counted from 0
const BITE := [4, 11, 22]
const CHARGE := 16
const PUSH := Vector2(372, 224)          # where his body pushes off the floor, in the picture

@export var charge_time := 0.56
@export_range(0.3, 3.0, 0.05) var speed := 1.0
@export var tail: Sprite2D               # hollowfang_tail.png at the same place as this sprite
@export var fx: BossFx
@export var shake: CameraShake
@export var small_shake := 2.5
@export var big_shake := 5.5
@export var charge_shake := 1.2

var running := false
var _t := 0.0
var _charge := 0.0
var _tail_home := Vector2.ZERO

func _ready() -> void:
	centered = false
	hframes = 5
	vframes = 6
	frame = 0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if tail:
		_tail_home = tail.position

func attack() -> void:
	if not running:
		running = true
		_t = 0.0
		_charge = charge_time
		_go(0)

func cancel() -> void:
	running = false
	_show(0)
	if shake:
		shake.stop()

func _process(delta: float) -> void:
	if not running:
		return
	_t -= delta * speed
	while running and _t <= 0.0:
		if frame + 1 >= TIMES.size():
			running = false
			_show(0)
			finished.emit()
			return
		_go(frame + 1)

func _show(f: int) -> void:
	frame = f
	if tail:
		tail.position = _tail_home + TAIL[f]

func _go(f: int) -> void:
	if f == THRUST[2] and _charge > 0.0:
		f = CHARGE
	_show(f)
	_t += TIMES[f]
	if f >= CHARGE and f < THRUST[2]:
		if _charge == charge_time:
			charge_started.emit()
			if shake:
				shake.rumble(charge_shake, charge_time / speed)
			if fx:
				fx.roar(to_global(Vector2(420, 0)), charge_time / speed)
		_charge -= TIMES[f]
	elif f in THRUST:
		var n := THRUST.find(f)
		if n == 2:
			charge_ended.emit()
		thrust.emit(n + 1)
		if fx:
			fx.slam(to_global(PUSH), 0.6 if n == 2 else 0.2)
	elif f in BITE:
		var n := BITE.find(f)
		bite.emit(n + 1)
		if shake:
			shake.hit(big_shake if n == 2 else small_shake)
