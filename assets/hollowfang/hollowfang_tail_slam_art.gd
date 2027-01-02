class_name HollowfangTailSlamArt
extends Sprite2D
# The tail alone: up, slam, up, slam ... then back to rest. The body stays in its rest pose.

signal slam_started(number: int)         # the tail starts to come down. number = 1, 2, 3 ...
signal hit_ground(number: int)           # it hits the floor
signal slam_ended(number: int)           # it leaves the floor again
signal finished

# The frames of the picture, counted from 0
const RAISE := [0, 1, 2, 3]              # once, at the start
const SLAM := {                          # the frames of ONE slam. This part repeats
	"top": [4],
	"down": [5, 6, 7],                   # coming down
	"hit": [8],                          # touches the floor
	"floor": [9, 10],
	"up": [11, 12, 13],                  # goes up for the next slam. Left out after the last one
}
const BACK := [14, 15, 16, 17]           # once, at the end

const TOP := 4
const DOWN := 5
const HIT := 8
const LIFT := 11
const LIE := 14
const TIMES := [0.09, 0.06, 0.06, 0.05, 0.05, 0.04, 0.04, 0.04, 0.055, 0.06, 0.06, 0.055, 0.055, 0.05, 0.16, 0.08, 0.08, 0.08]
const PLACE := Vector2(225, 224)         # where it hits the floor, in the picture

@export var slams := 3                   # how many times in a row
@export_range(0.3, 3.0, 0.05) var speed := 1.0
@export var fx: BossFx
@export var shake: CameraShake
@export var hit_shake := 6.0
@export var stalactites: Stalactites
@export var how_many := 2                # stalactites per slam
@export var player: Node2D

var running := false
var _t := 0.0
var _count := 0
var _slam := 0

func _ready() -> void:
	centered = false
	hframes = 6
	vframes = 3
	frame = 0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func attack() -> void:
	if not running:
		running = true
		_t = 0.0
		_count = 0
		_slam = 0
		_go(0)

func cancel() -> void:
	running = false
	_slam = 0
	frame = 0

# Which slam is running: 1, 2, 3 ... 0 = none
func slam_number() -> int:
	return _slam

# "raise", "top", "down", "hit", "floor", "up", "back", or "" when he is not attacking
func phase() -> String:
	if not running:
		return ""
	if frame in RAISE:
		return "raise"
	for p in SLAM:
		if frame in SLAM[p]:
			return p
	return "back"

# True while the tail can hurt: on the way down and at the hit
func can_hurt() -> bool:
	return phase() in ["down", "hit"]

# How long one slam takes, in seconds, with the speed counted in
func slam_time() -> float:
	var t := 0.0
	for p in SLAM:
		for f in SLAM[p]:
			t += TIMES[f]
	return t / speed

func _process(delta: float) -> void:
	if not running:
		return
	_t -= delta * speed
	while running and _t <= 0.0:
		var next := frame + 1
		if next == LIFT and _count >= slams:
			next = LIE
		elif next == LIE:
			next = TOP
		if next >= TIMES.size():
			running = false
			_slam = 0
			frame = 0
			finished.emit()
			return
		_go(next)

func _go(f: int) -> void:
	frame = f
	_t += TIMES[f]
	if f == DOWN:
		_slam = _count + 1
		slam_started.emit(_slam)
	elif f == LIFT or f == LIE:
		slam_ended.emit(_slam)
	elif f == HIT:
		_count += 1
		hit_ground.emit(_count)
		if shake:
			shake.hit(hit_shake)
		if fx:
			fx.slam(to_global(PLACE), 0.7)
		if stalactites:
			stalactites.drop(how_many, player.global_position if player else to_global(Vector2(480, 0)))
