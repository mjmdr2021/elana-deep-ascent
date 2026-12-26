class_name InkMapWindow
extends Control
# The look of the map window: drawing, dragging, zooming, icons and name tags.
# Your own code still decides which tiles are explored. See README.md.
signal close_pressed

enum { UNKNOWN, OPEN, WALL }

const DIR := "res://assets/ui_windows/map/"
const PX := 4                               # one art pixel
const VIEW := Vector2(380, 177)             # size of the map area in art pixels
const ZOOMS: Array[float] = [4.0, 6.0, 8.0, 11.0, 15.0]  # art pixels per tile
const COLORS: Array[Color] = [Color(0, 0, 0), Color(1, 0, 0), Color(0, 1, 0)]

var _zoom := 2
var _center := Vector2.ZERO                 # middle of the view, in tiles
var _rect := Rect2i(0, 0, 1, 1)
var _tile_size := Vector2(16, 16)
var _image := Image.create(1, 1, false, Image.FORMAT_RGB8)
var _texture := ImageTexture.create_from_image(_image)
var _icons: Array[Dictionary] = []
var _elana := Vector2.ZERO
var _glint := Vector2.ZERO
var _dragging := false
var _dirty := true
var _hover: Control

@onready var _ink: ShaderMaterial = $Canvas/Ink.material

func _ready() -> void:
	$View.texture = $Canvas.get_texture()
	$View.gui_input.connect(_on_view_input)
	$ZoomInButton.pressed.connect(func(): zoom(1))
	$ZoomOutButton.pressed.connect(func(): zoom(-1))
	$FindElanaButton.pressed.connect(find_elana)
	$CloseButton.pressed.connect(func(): close_pressed.emit())
	_watch($View/Elana, "ELANA")
	_watch($View/Glint, "GLINT")
	$View/Glint.hide()

# ---------- what your game calls

# Reads the whole level. rect is in tiles, tile_size is in world pixels.
# kind_of(cell: Vector2i) returns UNKNOWN, OPEN or WALL.
func rebuild(rect: Rect2i, tile_size: Vector2, kind_of: Callable) -> void:
	_rect = rect
	_tile_size = tile_size
	_image = Image.create(maxi(rect.size.x, 1), maxi(rect.size.y, 1), false, Image.FORMAT_RGB8)
	for y in rect.size.y:
		for x in rect.size.x:
			_image.set_pixel(x, y, COLORS[kind_of.call(rect.position + Vector2i(x, y))])
	_texture = ImageTexture.create_from_image(_image)
	_dirty = true

# Changes one tile, for exploring while the map stays loaded.
func set_cell(cell: Vector2i, kind: int) -> void:
	if _rect.has_point(cell):
		_image.set_pixelv(cell - _rect.position, COLORS[kind])
		_texture.update(_image)
		_dirty = true

# World positions are the feet of the character.
func set_elana(world: Vector2) -> void:
	_elana = _to_tiles(world)
	_dirty = true

func set_glint(world: Vector2) -> void:
	_glint = _to_tiles(world)
	$View/Glint.show()
	_dirty = true

func clear_icons() -> void:
	for i in _icons:
		if _hover == i.node:
			_unhover(i.node)
		i.node.queue_free()
	_icons.clear()

# kind is one of: moleman respawn ore ritual. world is where it stands on the floor.
# It stays hidden until the player has explored that spot.
func add_icon(kind: String, world: Vector2, title := "") -> void:
	var n := TextureRect.new()
	n.texture = load(DIR + "icon_%s.png" % kind)
	n.mouse_filter = MOUSE_FILTER_PASS
	$View/Icons.add_child(n)
	_watch(n, title)
	_icons.append({node = n, at = _to_tiles(world)})
	_dirty = true

func find_elana() -> void:
	_center = _elana
	_dirty = true

func zoom(step: int, keep := VIEW / 2.0) -> void:
	var z := clampi(_zoom + step, 0, ZOOMS.size() - 1)
	if z == _zoom:
		return
	var point := _center + (keep - VIEW / 2.0) / ZOOMS[_zoom]   # this spot stays under the mouse
	_zoom = z
	_center = point - (keep - VIEW / 2.0) / ZOOMS[_zoom]
	_dirty = true

# ---------- the rest works by itself

func _to_tiles(world: Vector2) -> Vector2:
	return world / _tile_size - Vector2(_rect.position)

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var move := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if move != Vector2.ZERO:
		_center += move * delta * 140.0 / ZOOMS[_zoom]
		_dirty = true
	if _dirty:
		_dirty = false
		_draw_map()

func _draw_map() -> void:
	var z := ZOOMS[_zoom]
	_center = _center.clamp(Vector2.ZERO, Vector2(_rect.size))
	var offset := (_center * z - VIEW / 2.0).round()
	_ink.set_shader_parameter("tiles", _texture)
	_ink.set_shader_parameter("map_size", Vector2(_rect.size))
	_ink.set_shader_parameter("offset", offset)
	_ink.set_shader_parameter("tile_px", z)
	$Canvas.render_target_update_mode = SubViewport.UPDATE_ONCE
	_stand($View/Elana, _elana, offset)
	_stand($View/Glint, _glint, offset)
	for i in _icons:
		i.node.visible = _explored(i.at)
		_stand(i.node, i.at, offset)
	if _hover:
		_show_tag()

func _stand(n: Control, at: Vector2, offset: Vector2) -> void:
	var foot := (at * ZOOMS[_zoom]).round() - offset
	n.size = n.texture.get_size()
	n.position = foot * PX - Vector2(floorf(n.size.x / PX / 2.0) * PX, n.size.y)

func _explored(at: Vector2) -> bool:
	# The feet are on the line between two tiles, so look at the tile above the floor.
	var c := Vector2i((at - Vector2(0, 0.5)).floor())
	return Rect2i(Vector2i.ZERO, _rect.size).has_point(c) and _image.get_pixelv(c).r > 0.5

func _on_view_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			_dragging = e.pressed
			$View.mouse_default_cursor_shape = CURSOR_DRAG if e.pressed else CURSOR_MOVE
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom(1, e.position / PX)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom(-1, e.position / PX)
	elif e is InputEventMouseMotion and _dragging:
		_center -= e.relative / PX / ZOOMS[_zoom]
		$DragHint.hide()
		_dirty = true

func _watch(n: Control, title: String) -> void:
	n.set_meta("title", title)
	n.mouse_entered.connect(func(): _hover = n; _show_tag())
	n.mouse_exited.connect(_unhover.bind(n))

func _unhover(n: Control) -> void:
	if _hover == n:
		_hover = null
		$NameTag.hide()

func _show_tag() -> void:
	var title := tr(str(_hover.get_meta("title")))
	if title == "" or not _hover.visible:
		$NameTag.hide()
		return
	var l: Label = $NameTag/Text
	l.text = title
	var w := l.get_theme_font("font").get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	$NameTag.size.x = ceilf((w + 44.0) / 8.0) * 8.0
	var p: Vector2 = $View.position + _hover.position + Vector2((_hover.size.x - $NameTag.size.x) / 2.0, -60)
	if p.y < $View.position.y:
		p.y = $View.position.y + _hover.position.y + _hover.size.y + 4
	p.x = clampf(p.x, $View.position.x + 4, $View.position.x + $View.size.x - $NameTag.size.x - 4)
	$NameTag.position = (p / PX).round() * PX
	$NameTag.show()
