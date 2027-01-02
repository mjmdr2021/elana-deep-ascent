class_name HollowfangSpikeArt
extends Node2D
# Only the look of a flying spike, 50x8. Put it as a child on the game's own spike projectile (do not rotate that one).
#   fly(angle)      after the start
#   stick()         it hit terrain: no speed lines any more

const PICTURE := preload("res://assets/hollowfang/spike.png")    # 12 angles, 7.5 degrees apart
const ANGLES := 12
const HALF := 25.0                       # from the middle to the tip

var _dir := Vector2.RIGHT
var _flying := true
var _sprite := Sprite2D.new()

func _init() -> void:
	_sprite.texture = PICTURE
	_sprite.hframes = ANGLES
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)

# Picks the drawn angle. The rest is quarter turns only, so the pixels stay square
static func turn(sprite: Sprite2D, angle: float) -> void:
	var n := int(roundf(fposmod(angle, TAU) / deg_to_rad(7.5)))
	sprite.frame = n % ANGLES
	sprite.rotation = floorf(n / float(ANGLES)) * PI / 2.0

func fly(angle: float) -> void:
	_dir = Vector2.from_angle(angle)
	turn(_sprite, angle)
	queue_redraw()

func stick() -> void:
	_flying = false
	queue_redraw()

func _draw() -> void:
	if not _flying:
		return
	for i in 5:
		var size := 5.0 - i * 0.7
		draw_rect(Rect2((-_dir * (HALF + 3.0 + i * 6.0) - Vector2(size, size) / 2.0).round(), Vector2(size, size).round()), Color(0.61, 0.8, 0.7, 0.45 - i * 0.08))
