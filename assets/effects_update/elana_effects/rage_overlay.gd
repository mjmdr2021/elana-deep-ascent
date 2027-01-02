class_name RageOverlay
extends Node2D
# A color filter for rage: copies the frame her sprite shows, darker and more purple. Works with every animation, weapon and frame size.
# Put it right after her sprite in the scene tree.

@export var sprite: Node2D           # Sprite2D or AnimatedSprite2D
@export var also: Array[CanvasItem] = []   # her Scarf and Ponytail, they are drawn by code and get the same tint
@export var aura: Node2D                 # her HerbAura. It gets bigger, taller and faster during rage
@export var aura_size := 1.75            # 1 = the same as without rage
@export var aura_height := 1.22
@export var aura_speed := 1.7
const TINT := Color(0.5, 0.34, 0.78)

var on := false
var _mat := ShaderMaterial.new()
var _power := 0.0
var _burst := 0.0
var _aura_was := 0.0
var _rect := Rect2()
static var _white: ImageTexture

func _ready() -> void:
	_mat.shader = preload("rage_overlay.gdshader")
	material = _mat
	process_priority = 90
	if _white == null:
		var im := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		im.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(im)

func start() -> void:
	on = true
	_burst = 1.0

func stop() -> void:
	on = false

func _process(delta: float) -> void:
	_power = move_toward(_power, 1.0 if on else 0.0, delta / 0.2)
	_burst = move_toward(_burst, 0.0, delta / 0.22)
	for a in also:
		if is_instance_valid(a):
			a.modulate = Color.WHITE.lerp(TINT, _power)
	_grow_aura()
	visible = _power > 0.0 and is_instance_valid(sprite) and sprite.is_visible_in_tree()
	if not visible:
		return
	var tex: Texture2D
	var region := Rect2()
	if sprite is AnimatedSprite2D:
		tex = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
		region = Rect2(Vector2.ZERO, tex.get_size())
	else:
		tex = sprite.texture
		region = sprite.region_rect if sprite.region_enabled else Rect2(Vector2.ZERO, tex.get_size())
		region.size /= Vector2(sprite.hframes, sprite.vframes)
		region.position += region.size * Vector2(sprite.frame_coords)
	if tex is AtlasTexture:
		region.position += tex.region.position
		tex = tex.atlas
	_mat.set_shader_parameter("sheet", tex)
	_mat.set_shader_parameter("region", Vector4(region.position.x, region.position.y, region.size.x, region.size.y))
	_mat.set_shader_parameter("flip", sprite.flip_h)
	_mat.set_shader_parameter("power", _power)
	_mat.set_shader_parameter("burst", _burst)
	var at: Vector2 = sprite.offset - (region.size / 2.0 if sprite.centered else Vector2.ZERO)
	global_transform = sprite.global_transform
	var r := Rect2(at, region.size)
	if r != _rect:
		_rect = r
		queue_redraw()

func _grow_aura() -> void:
	if _power > 0.0 or _aura_was > 0.0:
		AuraBoost.put(aura, "power_shroom", _power, aura_size, aura_height, aura_speed)
	_aura_was = _power

func _draw() -> void:
	draw_texture_rect(_white, _rect, false)
