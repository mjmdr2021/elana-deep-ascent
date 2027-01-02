class_name HollowfangFarTailArt
extends Sprite2D
# The one far tail strike (TS): up and back, over and flat on the floor, back to rest.
# The reach is in the picture. Do not move or rotate this node towards the target.

signal strike_started                    # the tail comes over
signal hit_ground                        # it lies flat on the floor
signal strike_ended                      # it starts to go back
signal finished

const FLOOR := 224.0
const STRIKE := 8                        # frames of the picture, counted from 0
const HIT := 12
const TIP_LANDS := 15
const BACK := 16
# 0 = rest. 1-7 wind-up: 0.6 s. 8-15 strike: 0.4 s. 16-21 back: 0.5 s
const TIMES: Array[float] = [0.0, 0.08, 0.08, 0.08, 0.08, 0.08, 0.09, 0.11, 0.03, 0.03, 0.03, 0.03, 0.06, 0.06, 0.05, 0.11, 0.08, 0.08, 0.08, 0.08, 0.09, 0.09]
const REACH := Rect2(350, 150, 350, 74)  # where the tail lies when it hits, in the picture
const DUST: Array[Vector3] = [           # place on the floor, how strong, seconds after the hit. It runs along the tail to the tip
	Vector3(370, 0.45, 0.0), Vector3(445, 0.45, 0.02), Vector3(520, 0.55, 0.04), Vector3(595, 0.65, 0.06), Vector3(665, 0.8, 0.08)]

@export_range(0.3, 3.0, 0.05) var speed := 1.0
@export var fx: BossFx
@export var shake: CameraShake
@export var hit_shake := 8.0

var running := false
var _t := 0.0
var _since := -1.0                       # seconds since the hit
var _done := 0

func _ready() -> void:
	centered = false
	hframes = 5
	vframes = 5
	frame = 0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func attack() -> void:
	if not running:
		running = true
		_t = TIMES[1]
		_since = -1.0
		frame = 1

func cancel() -> void:
	running = false
	_since = -1.0
	frame = 0

# "wind", "strike", "back", or "" when he does not use it
func phase() -> String:
	if not running:
		return ""
	return "wind" if frame < STRIKE else "strike" if frame < BACK else "back"

func _process(delta: float) -> void:
	if not running:
		return
	if _since >= 0.0:
		_since += delta * speed
		_dust()
	_t -= delta * speed
	while running and _t <= 0.0:
		if frame + 1 >= TIMES.size():
			cancel()
			finished.emit()
			return
		frame += 1
		_t += TIMES[frame]
		match frame:
			STRIKE:
				strike_started.emit()
			HIT:
				_since = 0.0
				_done = 0
				_dust()
				if shake:
					shake.hit(hit_shake)
				hit_ground.emit()
			TIP_LANDS:                       # the tip bounced and falls down again
				if fx:
					fx.crumble(to_global(Vector2(660, FLOOR)), 1.3)
				if shake:
					shake.hit(hit_shake * 0.35)
			BACK:
				strike_ended.emit()

func _dust() -> void:
	while _done < DUST.size() and _since >= DUST[_done].z:
		if fx:
			fx.slam(to_global(Vector2(DUST[_done].x, FLOOR)), DUST[_done].y)
		_done += 1
