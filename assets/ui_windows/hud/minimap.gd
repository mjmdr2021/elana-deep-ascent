extends Control
# Small ink map for the HUD, with Elana always in the middle.
enum { UNKNOWN, OPEN, WALL }
const COLORS: Array[Color] = [Color(0, 0, 0), Color(1, 0, 0), Color(0, 1, 0)]
const VIEW := 31.0                 # art pixels
@export var tile_px := 1.5         # art pixels per tile, this is the zoom

var _rect := Rect2i(0, 0, 1, 1)
var _tile_size := Vector2(16, 16)
var _image := Image.create(1, 1, false, Image.FORMAT_RGB8)
var _texture := ImageTexture.create_from_image(_image)
var _elana := Vector2.ZERO
var _last := Vector2.INF
var _dirty := true

@onready var _ink: ShaderMaterial = $Canvas/Ink.material

func _ready() -> void:
	$View.texture = $Canvas.get_texture()

# Same as in map/map_window.gd, so both can get the same data.
func rebuild(rect: Rect2i, tile_size: Vector2, kind_of: Callable) -> void:
	_rect = rect
	_tile_size = tile_size
	_image = Image.create(maxi(rect.size.x, 1), maxi(rect.size.y, 1), false, Image.FORMAT_RGB8)
	for y in rect.size.y:
		for x in rect.size.x:
			_image.set_pixel(x, y, COLORS[kind_of.call(rect.position + Vector2i(x, y))])
	_texture = ImageTexture.create_from_image(_image)
	_dirty = true

func set_cell(cell: Vector2i, kind: int) -> void:
	if _rect.has_point(cell):
		_image.set_pixelv(cell - _rect.position, COLORS[kind])
		_texture.update(_image)
		_dirty = true

# Call it every frame. It only redraws when she has moved enough to see it.
func set_elana(world_feet: Vector2) -> void:
	_elana = world_feet / _tile_size - Vector2(_rect.position)

func set_depth(text: String) -> void:
	$Depth.text = text

func _process(_delta: float) -> void:
	var offset := (_elana * tile_px - Vector2(VIEW / 2.0, VIEW / 2.0)).round()
	if offset == _last and not _dirty:
		return
	_last = offset
	_dirty = false
	_ink.set_shader_parameter("tiles", _texture)
	_ink.set_shader_parameter("map_size", Vector2(_rect.size))
	_ink.set_shader_parameter("offset", offset)
	_ink.set_shader_parameter("tile_px", tile_px)
	$Canvas.render_target_update_mode = SubViewport.UPDATE_ONCE
