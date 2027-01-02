class_name HollowfangEjectArt
extends Sprite2D
# Only the look of Eject Spikes. The game's hollowfang.gd decides when, how many and where to:
#   curl()             the telegraph starts: he curls his head in
#   show_spikes(goals) the hold starts: one spike per goal pushes out of his forehead, pointing at its goal
#   fire()             end of the hold. Gives back one {position, angle} per spike, to start the real spikes with
#   uncurl()           recover: he goes back to his rest pose
# goals are points in the world: the same random points in the trigger zone that the spikes then fly to.

signal curled
signal uncurled

# The frames of the picture, counted from 0. The picture is 60 pixels taller at the top than the slam and thrust pictures.
const TOP := 60.0
const CURL := [0, 1, 2, 3, 4]
const SNAP := [5, 6, 7]                  # he snaps forward and stays on 7
const BACK := [8, 9, 10]
const CURL_TIME := 0.065
const SNAP_TIMES := [0.07, 0.08]
const BACK_TIME := 0.08
# a line down his forehead, where the spikes sit
const FOREHEAD := [Vector2(390, 75), Vector2(390, 86), Vector2(387, 98), Vector2(385, 110), Vector2(384, 122), Vector2(385, 133)]
const FOREHEAD_SNAP := [Vector2(414, 72), Vector2(416, 82), Vector2(415, 95), Vector2(414, 108), Vector2(415, 119), Vector2(418, 130)]
const HIDDEN := -30.0                    # the middle of a spike, measured from his forehead: inside ...
const OUT := 21.0                        # ... and pushed out

@export var grow_time := 0.3             # seconds until a spike is out
@export var one_by_one := 0.06           # seconds between two spikes coming out. 0 = all together
@export var fx: BossFx
@export var shake: CameraShake
@export var fire_shake := 3.5

enum { REST, CURLING, HOLD, SNAPPED, UNCURLING }
var _state := REST
var _t := 0.0
var _grow := 0.0
var _shown: Array[Sprite2D] = []
var _angles: Array[float] = []

func _ready() -> void:
	centered = false
	offset = Vector2(0, -TOP)
	hframes = 4
	vframes = 3
	frame = 0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func curl() -> void:
	_state = CURLING
	_t = 0.0
	frame = CURL[0]

func show_spikes(goals: Array) -> void:
	_clear()
	_state = HOLD
	frame = CURL[4]
	_grow = 0.0
	var middle := Vector2(400, 104)
	for g in goals:
		_angles.append(((to_local(g) as Vector2) - middle).angle())
	_angles.sort()                                             # the highest one sits on top, so they never cross
	for a in _angles:
		var s := Sprite2D.new()
		s.texture = HollowfangSpikeArt.PICTURE
		s.hframes = HollowfangSpikeArt.ANGLES
		s.show_behind_parent = true                            # behind his head, so they come out of it
		HollowfangSpikeArt.turn(s, a)
		add_child(s)
		_shown.append(s)
	_place(FOREHEAD)

func fire() -> Array:
	var all := []
	_place(FOREHEAD_SNAP)
	for i in _shown.size():
		var at := to_global(_shown[i].position)
		var dir := (to_global(_shown[i].position + Vector2.from_angle(_angles[i]) * 100.0) - at).normalized()
		all.append({position = at, angle = dir.angle()})
		if fx:
			fx.shot(at, dir, 4)
	_clear()
	_state = SNAPPED
	_t = 0.0
	frame = SNAP[0]
	if shake:
		shake.hit(fire_shake)
	return all

func uncurl() -> void:
	_clear()
	_state = UNCURLING
	_t = 0.0
	frame = BACK[0]

func cancel() -> void:
	_clear()
	_state = REST
	frame = 0

func _process(delta: float) -> void:
	_t += delta
	match _state:
		CURLING:
			var n := int(_t / CURL_TIME)
			frame = CURL[mini(n, 4)]
			if n >= 4 and n - int(delta / CURL_TIME) - 1 < 4 and _t - delta < CURL_TIME * 4.0:
				curled.emit()
		HOLD:
			_grow += delta
			_place(FOREHEAD)
		SNAPPED:
			frame = SNAP[0] if _t < SNAP_TIMES[0] else SNAP[1] if _t < SNAP_TIMES[0] + SNAP_TIMES[1] else SNAP[2]
		UNCURLING:
			frame = BACK[mini(int(_t / BACK_TIME), 2)]
			if _t >= BACK_TIME * 3.0:
				cancel()
				uncurled.emit()

func _place(line: Array) -> void:
	var n := _shown.size()
	for i in n:
		var p := (i + 0.5) / n * (line.size() - 1)             # any number of spikes, spread evenly
		var root: Vector2 = (line[int(p)] as Vector2).lerp(line[mini(int(p) + 1, line.size() - 1)], p - int(p))
		var k := clampf((_grow - i * one_by_one) / grow_time, 0.0, 1.0)
		k = 1.0 - pow(1.0 - k, 3.0)                            # fast at first, then slower
		if _state != HOLD:
			k = 1.0
		_shown[i].position = (root + Vector2.from_angle(_angles[i]) * lerpf(HIDDEN, OUT, k)).round()

func _clear() -> void:
	for s in _shown:
		s.queue_free()
	_shown.clear()
	_angles.clear()
