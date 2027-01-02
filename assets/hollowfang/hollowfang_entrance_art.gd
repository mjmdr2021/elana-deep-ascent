class_name HollowfangEntranceArt
extends Sprite2D
# The entrance: he sleeps, Elana lands on his head, he opens his eyes, growls, lifts her up, roars and pushes her off.
# sleep() first. Then landed() when she lands on his head, or wake() when nobody is on it:
# then he opens his eyes, growls, rises and roars, without the push. Everything runs by itself.
# The tail is in these pictures, so hide the normal tail while this node shows.

signal eyes_open
signal growl_started
signal lift_started
signal roar_started                      # his mouth is wide open
signal pushed                            # she flies off now, towards the side he looks to
signal finished                          # he is in the rest pose

const TIMES: Array[float] = [0.25, 0.25, 0.25, 0.25, 0.25, 0.25, 0.25, 0.25, 0.25, 0.25, 0.25, 0.25, 0.07, 0.08, 0.25, 0.7, 0.075, 0.075, 0.075, 0.075, 0.12, 0.11, 0.1, 0.1, 0.1, 0.11, 0.16, 0.07, 0.07, 0.075, 0.075, 0.075, 0.075, 0.08, 0.09, 0.1, 0.16, 0.04, 0.04, 0.06, 0.2, 0.09, 0.09, 0.09, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1]
# where her feet stand, in the picture, for every frame
const SEAT: Array[Vector2] = [Vector2(463, 153), Vector2(463, 153), Vector2(463, 153), Vector2(463, 153), Vector2(463, 153), Vector2(463, 153), Vector2(463, 153), Vector2(463, 153), Vector2(463, 153), Vector2(463, 153), Vector2(463, 153), Vector2(463, 153), Vector2(466, 157), Vector2(464, 155), Vector2(463, 153), Vector2(463, 153), Vector2(461, 152), Vector2(459, 154), Vector2(461, 153), Vector2(459, 153), Vector2(461, 148), Vector2(463, 137), Vector2(465, 123), Vector2(466, 109), Vector2(468, 97), Vector2(469, 89), Vector2(470, 85), Vector2(462, 86), Vector2(453, 88), Vector2(449, 87), Vector2(449, 88), Vector2(450, 87), Vector2(448, 87), Vector2(461, 86), Vector2(443, 82), Vector2(423, 80), Vector2(419, 82), Vector2(469, 73), Vector2(515, 65), Vector2(534, 60), Vector2(530, 62), Vector2(490, 51), Vector2(442, 40), Vector2(397, 30), Vector2(363, 23), Vector2(348, 21), Vector2(447, 73), Vector2(417, 56), Vector2(385, 39), Vector2(360, 27), Vector2(347, 21)]
const SLEEP := 12                        # frames 0-11: one breath
const BREATH_OUT := 7
const LAND := 12
const EYES := 14
const GROWL := 16
const LIFT := 20
const ROAR := 29                         # 29-32 repeat
const ROAR_END := 33
const PUSH := 37
const THROWN := 39
const REST := 41
const ALONE := 46                        # 46-50: from the roar straight to the rest pose
const ALONE_PACE := 0.62                 # wake() is quicker: the roar starts 1.35 s after it
const FLOOR := 224.0

@export var fx: BossFx
@export var shake: CameraShake
@export var growl_time := 0.7
@export var roar_time := 1.3
@export var roar_time_alone := 0.95      # for wake(), so it fits into the 2 seconds the camera stays on him
@export var roar_shake := 2.5
@export var push_shake := 6.0

var running := ""                        # "sleep", "wake" or ""
var _t := 0.0
var _alone := false
var _left := 0.0                         # what is left of the growl or the roar

func _ready() -> void:
	centered = false
	hframes = 6
	vframes = 9
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

# He sleeps until landed() is called
func sleep() -> void:
	running = "sleep"
	frame = 0
	_t = TIMES[0]

# She landed on his head
func landed() -> void:
	if running == "sleep":
		running = "wake"
		_alone = false
		_go(LAND)
		_t = TIMES[LAND]

# He wakes up by himself, nobody is on his head. No push
func wake() -> void:
	if running == "sleep":
		running = "wake"
		_alone = true
		_go(EYES)
		_t = TIMES[EYES] * ALONE_PACE

# He is already awake (normal entrance already ran) — skip straight to lifting
# her and roaring, no re-sleep/eyes/growl. Same lift_started/roar_started/
# pushed/finished signals as landed()'s path, same _alone=false so it stops
# at ROAR_END+1 (frame 46) instead of running on through the alone-only tail.
func push_only() -> void:
	running = "wake"
	_alone = false
	_go(LIFT)
	_t = TIMES[LIFT]

func cancel() -> void:
	running = ""
	if shake:
		shake.stop()

# Where her feet are right now, in the world. Use it every frame from landed() until pushed
func seat() -> Vector2:
	return to_global(SEAT[frame])

func _process(delta: float) -> void:
	if running == "":
		return
	_left -= delta
	_t -= delta
	while running != "" and _t <= 0.0:
		var next := frame + 1
		if running == "sleep":
			next = next % SLEEP
			if next == BREATH_OUT and fx:
				fx.shot(to_global(Vector2(548, FLOOR - 8)), Vector2.RIGHT * signf(global_transform.determinant()), 3)
		elif next == LIFT and _left > 0.0:
			next = GROWL
		elif next == ROAR_END and _left > 0.0:
			next = ROAR
		elif next == ROAR_END + 1 and _alone:
			next = ALONE
		if next >= TIMES.size() or (next == ALONE and not _alone):
			running = ""
			finished.emit()
			return
		var again := next < frame
		if again or running == "sleep":
			frame = next
		else:
			_go(next)
		_t += TIMES[next] * (ALONE_PACE if _alone and running == "wake" and next < ROAR else 1.0)

func _go(f: int) -> void:
	frame = f
	match f:
		EYES + 1:
			eyes_open.emit()
		GROWL:
			_left = 0.0 if _alone else growl_time
			if shake:
				shake.rumble(0.8, growl_time if not _alone else 0.2)
			growl_started.emit()
		LIFT:
			lift_started.emit()
			if fx:
				fx.crumble(to_global(Vector2(500, FLOOR)), 1.2)
		ROAR:
			_left = roar_time_alone if _alone else roar_time
			if shake:
				shake.rumble(roar_shake, _left)
			if fx:
				fx.roar(to_global(Vector2(440, 0)), _left)
			roar_started.emit()
		PUSH:
			if fx:
				fx.slam(to_global(Vector2(330, FLOOR)), 0.45)
		THROWN:
			if shake:
				shake.hit(push_shake)
			pushed.emit()
