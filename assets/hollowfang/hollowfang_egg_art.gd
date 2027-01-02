class_name HollowfangEggArt
extends Node2D
# Only the look of a spit egg. Put it as a child on the game's own spit projectile (do not rotate that one).
#   fly(angle)      after the start, and again if the direction changes
#   land(normal)    it hit terrain: squash, crack, burst. burst is emitted when the Swarmer should come out (0.32 seconds)

signal burst

const PICTURE := preload("res://assets/hollowfang/egg.png")      # 0-3 flying at 0, 22, 45, 67 degrees, 4 upright, 5 squashed, 6 cracked, 7 opening

@export var trail_length := 0.1          # seconds
@export var fx: BossFx

var _t := 0.0
var _landed := false
var _trail: Array = []                   # [age, place]
var _sprite := Sprite2D.new()

func _init() -> void:
	_sprite.texture = PICTURE
	_sprite.hframes = 8
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)

func fly(angle: float) -> void:                                # 4 drawn angles, the rest is quarter turns, so the pixels stay square
	var n := int(roundf(fposmod(angle, TAU) / (PI / 8.0)))
	_sprite.frame = n % 4
	_sprite.rotation = floorf(n / 4.0) * PI / 2.0

func land(normal: Vector2) -> void:
	_landed = true
	_t = 0.0
	_trail.clear()
	_sprite.rotation = roundf((normal.angle() + PI / 2.0) / (PI / 2.0)) * PI / 2.0     # it stands on what it hit
	_sprite.offset = Vector2(0, -13)
	if fx:
		fx.crumble(global_position, 0.8)

func _process(delta: float) -> void:
	_t += delta
	if _landed:
		_sprite.frame = 5 if _t < 0.07 else 4 if _t < 0.12 else 6 if _t < 0.23 else 7
		if _t >= 0.32:
			_landed = false
			visible = false
			if fx:
				fx.shells(global_position)
			burst.emit()
	else:
		for p in _trail:
			p[0] += delta
		_trail = _trail.filter(func(p): return p[0] < trail_length)
		_trail.append([0.0, global_position])
	queue_redraw()

func _draw() -> void:                                          # speed trail. Longer when it flies faster
	if _landed:
		return
	for p in _trail:
		var k: float = 1.0 - p[0] / trail_length
		var size := roundf(2.0 + 8.0 * k)
		draw_rect(Rect2((to_local(p[1]) - Vector2(size, size) / 2.0).round(), Vector2(size, size)), Color(0.66, 0.70, 0.62, 0.16 + 0.2 * k))
