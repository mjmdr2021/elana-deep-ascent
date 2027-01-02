class_name HollowfangSwarmerArt
extends Sprite2D
# Only the look of the Swarmer: a small baby Hollowfang, 8 crawl frames of 40x24. The game's own Swarmer keeps its brain.
# Put it as a child on the Swarmer, with its position at the Swarmer's feet. It looks at how the Swarmer moves by itself.

const PICTURE := preload("res://assets/hollowfang/swarmer.png")

@export var pixels_per_frame := 4.0      # he crawls as fast as he really moves, so he never slides
@export var hold_in_air := true          # keeps one pose while he falls or jumps

var _last := Vector2.ZERO
var _way := 0.0

func _ready() -> void:
	texture = PICTURE
	hframes = 8
	centered = true
	offset = Vector2(0, -11)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_last = global_position

func _physics_process(_delta: float) -> void:
	var step := global_position - _last
	_last = global_position
	if absf(step.x) > 0.05:
		flip_h = step.x < 0.0
	if hold_in_air and absf(step.y) > 0.6:
		frame = 1
		return
	_way += absf(step.x) / maxf(absf(global_scale.x), 0.01)
	frame = int(_way / pixels_per_frame) % 8
