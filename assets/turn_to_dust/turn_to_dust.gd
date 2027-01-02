class_name TurnToDust
extends Node2D
# Turns the frame a Sprite2D shows into golden dust. All math.
#   await TurnToDust.start(sprite, 3.0).finished

signal finished

const RISE := 1.5                     # how long the longest speck flies, in seconds
const MAX_SPECKS := 1100
const COLORS: Array[Color] = [Color("fff0c0"), Color("ffd27a"), Color("f0b26e"), Color("c98850")]

var _mat := ShaderMaterial.new()
var _seconds := 3.0
var _t := 0.0
var _specks: Array = []

static func start(sprite: Sprite2D, seconds := 3.0, from_right := true) -> TurnToDust:
	var d := TurnToDust.new()
	d._seconds = seconds
	d._prepare(sprite, from_right)
	sprite.add_child(d)
	return d

func _prepare(sprite: Sprite2D, from_right: bool) -> void:
	var size := Vector2i(sprite.texture.get_width() / sprite.hframes, sprite.texture.get_height() / sprite.vframes)
	var corner := sprite.frame_coords * size
	var image := sprite.texture.get_image()
	if image.is_compressed():
		image.decompress()
	image = image.get_region(Rect2i(corner, size))
	var used := image.get_used_rect()
	_mat.shader = preload("turn_to_dust.gdshader")
	_mat.set_shader_parameter("region", Vector4(corner.x, corner.y, size.x, size.y))
	_mat.set_shader_parameter("ends", Vector2(used.position.x, used.end.x))
	_mat.set_shader_parameter("from_right", from_right)
	_mat.set_shader_parameter("front", -1.0)
	sprite.material = _mat
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = glow
	var at := sprite.offset - (Vector2(size) / 2.0 if sprite.centered else Vector2.ZERO)
	var tries := 0
	while _specks.size() < MAX_SPECKS and tries < MAX_SPECKS * 12:
		tries += 1
		var p := Vector2i(randi_range(used.position.x, used.end.x - 1), randi_range(used.position.y, used.end.y - 1))
		if image.get_pixelv(p).a < 0.5:
			continue
		var along := float(p.x - used.position.x) / used.size.x
		if from_right:
			along = 1.0 - along
		var x := float(size.x - 1 - p.x) if sprite.flip_h else float(p.x)
		_specks.append({
			p = at + Vector2(x, p.y), born = (along * 0.8 + randf() * 0.2) * _seconds,
			life = randf_range(0.5, RISE), up = randf_range(18.0, 52.0), side = randf_range(-8.0, 16.0),
			ph = randf() * TAU, big = randf() < 0.22})

func _process(delta: float) -> void:
	_t += delta
	_mat.set_shader_parameter("front", _t / _seconds)
	queue_redraw()
	if _t >= _seconds + RISE:
		finished.emit()
		queue_free()

func _draw() -> void:
	for s in _specks:
		var u: float = (_t - s.born) / s.life
		if u <= 0.0 or u >= 1.0:
			continue
		var p: Vector2 = s.p + Vector2(s.side * u + 2.5 * sin(u * 6.0 + s.ph), -s.up * (0.35 * u + 0.65 * u * u) * s.life)
		var c := COLORS[mini(int(u * 4.0), 3)]
		c.a = 1.0 if u < 0.6 else 1.0 - (u - 0.6) / 0.4
		var w := 2.0 if s.big and u < 0.5 else 1.0
		draw_rect(Rect2(p.floor(), Vector2(w, w)), c)
