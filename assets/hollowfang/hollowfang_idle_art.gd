class_name HollowfangIdleArt
extends Sprite2D
# Between his attacks: slow breathing, the tail tip sways, now and then he blinks. Runs by itself while it is visible.
# Frame 0 is the rest pose that every attack starts from. His tail is a second picture and moves along.

const FRAME_TIME := 0.15
const PAUSE := 0.35                      # on frame 0, breathed out
const BREATH := 16                       # frames 0-15. 16 and 17 = frame 0 with the eye half shut and shut
const BLINK := [16, 17, 16]
const BLINK_TIME := [0.06, 0.09, 0.06]

@export_range(0.3, 3.0, 0.05) var speed := 1.0

var tail: Sprite2D
var _t := PAUSE
var _blink := -1
var _next_blink := 2                     # breaths until he blinks

func _ready() -> void:
	centered = false
	hframes = 6
	vframes = 3
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tail = Sprite2D.new()
	tail.texture = load("res://assets/hollowfang/hollowfang_idle_tail.png")
	tail.centered = false
	tail.hframes = 4
	tail.vframes = 4
	tail.z_index = 1
	tail.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(tail)
	cancel()

# Back to the first frame. The same name as in his attacks, so _use() in hollowfang_art.gd can call it
func cancel() -> void:
	frame = 0
	_t = PAUSE
	_blink = -1
	if tail:
		tail.frame = 0

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t -= delta * speed
	while _t <= 0.0:
		_step()

func _step() -> void:
	if _blink >= 0:
		_blink += 1
		if _blink < BLINK.size():
			frame = BLINK[_blink]
			_t += BLINK_TIME[_blink]
		else:
			_blink = -1
			frame = 0
			_t += FRAME_TIME
		return
	var f := (frame + 1) % BREATH
	frame = f
	tail.frame = f
	_t += FRAME_TIME if f else PAUSE
	if f == 0:
		_next_blink -= 1
		if _next_blink <= 0:
			_next_blink = randi_range(2, 4)
			_blink = 0
			frame = BLINK[0]
			_t = BLINK_TIME[0]
