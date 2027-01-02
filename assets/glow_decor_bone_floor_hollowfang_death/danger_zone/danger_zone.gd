class_name DangerZone
extends Node2D
# The warning before the Tail Slam, instead of the see-through rectangle. Put the node on the floor, at the left end of the zone.
#   zone.start(seconds)     flashes for this time, the last flash is the moment the tail hits
#   zone.stop()             goes out. Call it when the tail hits, or when the attack is cancelled

@export var size := Vector2(350, 74):           # the real hit area, in art pixels
	set(v):
		size = v
		_fit()
@export var pixel_size := 1.0                   # 1 if only the camera or the parent scales the art
@export var per_second := 3.0                   # flashes per second. More than 3 is hard on the eyes
@export var word := "WARNING"                   # translation key. Empty = no word
@export var font: Font                          # cave_pixel.tres
@export var font_size := 30                     # steps of 10 keep the letters sharp
@export var symbols := true                     # a warning triangle on both sides of the word
@export var word_at := 0.5                      # 0 = left end of the zone, 1 = right end

var _mat := ShaderMaterial.new()
var _words := Node2D.new()
var _blink := 0.0
var _on := false
var _seconds := 1.0
var _fill := 0.0
var _vis := 0.0
var _box := Node2D.new()
static var _white: ImageTexture

func _ready() -> void:
	if _white == null:
		var im := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		im.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(im)
	_mat.shader = preload("danger_zone.gdshader")
	_box.material = _mat
	_box.draw.connect(func(): _box.draw_texture_rect(_white, Rect2(0, -size.y, size.x, size.y), false))
	add_child(_box)
	_words.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_words.draw.connect(_draw_word)
	add_child(_words)
	scale = Vector2.ONE * pixel_size
	_fit()
	visible = false

func _fit() -> void:
	_mat.set_shader_parameter("zone", size)
	_box.queue_redraw()

func start(seconds: float) -> void:
	_seconds = maxf(0.05, seconds)
	_fill = 0.0
	_on = true
	visible = true

func stop() -> void:
	_on = false

func _process(delta: float) -> void:
	if not visible:
		return
	if _on:
		_fill = minf(1.0, _fill + delta / _seconds)
	_vis = move_toward(_vis, 1.0 if _on else 0.0, delta / (0.06 if _on else 0.16))
	var flashes := maxf(2.0, roundf(_seconds * per_second))
	var t := fposmod(pow(_fill, 1.25) * (flashes - 1.0) + 0.0001, 1.0)      # a little faster towards the end
	_blink = 1.0 if _fill >= 1.0 else 1.0 - smoothstep(0.3, 0.62, t)
	_mat.set_shader_parameter("blink", _blink)
	_words.queue_redraw()
	_mat.set_shader_parameter("show", _vis)
	if _vis <= 0.0 and not _on:
		visible = false

func _draw_word() -> void:
	if word == "" or font == null:
		return
	var text := tr(word)
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var at := Vector2(size.x * word_at - wide.x * 0.5, -size.y * 0.5 + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5).round()
	at.x = clampf(at.x, 4.0, maxf(4.0, size.x - wide.x - 4.0))
	var px := maxf(1.0, font_size / 10.0)
	var red := Color(1.0, 0.24, 0.19).lerp(Color(0.72, 0.14, 0.13), 1.0 - _blink)
	red.a = _vis * (0.45 + 0.55 * _blink)
	var dark := Color(0.13, 0.01, 0.02, _vis * (0.35 + 0.6 * _blink))
	for d in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(0, px)]:
		_words.draw_string(font, at + d, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, dark)
	_words.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, red)
	if symbols:
		var low := at.y + 1.0
		_sign(Vector2(roundf(at.x - 20.0), low), red, dark)
		_sign(Vector2(roundf(at.x + wide.x + 17.0), low), red, dark)

# Warning triangle, pixel by pixel. p = middle of its bottom line.
func _sign(p: Vector2, c: Color, dark: Color) -> void:
	const H := 18
	for y in range(-1, H + 2):
		var w := 1.0 + floorf(clampf(y, 0, H) * 0.58)
		_words.draw_rect(Rect2(p.x - w - 1.0, p.y - H + y, w * 2.0 + 3.0, 1), dark)
	for y in H + 1:
		var w := floorf(y * 0.58)
		_words.draw_rect(Rect2(p.x - w, p.y - H + y, w * 2.0 + 1.0, 1), c)
	_words.draw_rect(Rect2(p.x - 1.0, p.y - 12.0, 3, 6), dark)          # the "!"
	_words.draw_rect(Rect2(p.x, p.y - 6.0, 1, 2), dark)
	_words.draw_rect(Rect2(p.x - 1.0, p.y - 3.0, 3, 2), dark)
