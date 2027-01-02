class_name LifeBarrier
extends Node2D
# The bubble of the life herb. Put it on Elana, in front of her sprite. Its origin is the middle of the bubble.

@export var radius := 19.0           # in art pixels
@export var pixel_size := 1.0        # 1 if only the camera or the parent scales the art
@export var weak := 0.0:             # 0 = strong, 1 = almost gone. The rim starts to flicker
	set(v):
		weak = v
		_put("weak", v)

@export var aura: Node2D             # her HerbAura. It grows while the barrier is up
@export var aura_size := 1.7         # 1 = the same as without the barrier
@export var aura_height := 1.25
@export var aura_speed := 1.5

var on := false
var _mat := ShaderMaterial.new()
var _show := 0.0
var _hit := 1.0
var _pop := 0.0
static var _white: ImageTexture

func _ready() -> void:
	_mat.shader = preload("life_barrier.gdshader")
	material = _mat
	_put("size", radius * 2.0 + 40.0)
	_put("radius", radius)
	if _white == null:
		var im := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		im.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(im)
	visible = false

func start() -> void:
	on = true
	_pop = 0.0
	visible = true

# from = where the hit came from, in the world
func take_hit(from: Vector2) -> void:
	_hit = 0.0
	_put("hit_from", (from - global_position).normalized() + Vector2(0.001, 0))

func break_it() -> void:             # used up or destroyed
	on = false
	_pop = 0.001

func stop() -> void:                 # at once, without the pieces
	on = false
	_show = 0.0
	_pop = 0.0
	visible = false
	AuraBoost.put(aura, "heal_herb", 0.0, aura_size, aura_height, aura_speed)

func _put(k: String, v: Variant) -> void:
	_mat.set_shader_parameter(k, v)

func _process(delta: float) -> void:
	if not visible:
		return
	if _pop > 0.0:
		_pop += delta / 0.32
		if _pop >= 1.0:
			stop()
	else:
		_show = move_toward(_show, 1.0 if on else 0.0, delta / 0.18)
	if visible:
		AuraBoost.put(aura, "heal_herb", _show if _pop == 0.0 else 1.0 - _pop, aura_size, aura_height, aura_speed)
	_hit = minf(1.0, _hit + delta / 0.3)
	_put("show", _show)
	_put("pop", _pop)
	_put("hit", _hit)

func _draw() -> void:
	var s := (radius * 2.0 + 40.0) * pixel_size
	draw_texture_rect(_white, Rect2(-s / 2.0, -s / 2.0, s, s), false)
