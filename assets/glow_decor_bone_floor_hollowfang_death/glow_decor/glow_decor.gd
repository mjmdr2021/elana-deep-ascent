@tool
class_name GlowDecor
extends Node2D
# One glowing thing for the cave. Pick "area" and "kind" in the inspector, it shows in the editor.
# Put the node on the surface it grows from: on the floor, under the ceiling, or on the wall (flip = wall on the right side).

enum Area { CAVE, ANT_INFESTED, ANT_COLONY, HOLLOWFANG_NEST, MAGMA }
enum Kind { CRYSTAL_FLOOR_SMALL, CRYSTAL_FLOOR_MEDIUM, CRYSTAL_FLOOR_LARGE, CRYSTAL_WALL_SMALL, CRYSTAL_WALL_MEDIUM, CRYSTAL_WALL_LARGE, CRYSTAL_CEILING_SMALL, CRYSTAL_CEILING_MEDIUM, CRYSTAL_CEILING_LARGE, MUSHROOM_SMALL, MUSHROOM_MEDIUM, MUSHROOM_LARGE, WALL_FUNGUS, HANGING_THREADS }

@export var area := Area.CAVE:
	set(v):
		area = v
		_fit()
@export var kind := Kind.CRYSTAL_FLOOR_MEDIUM:
	set(v):
		kind = v
		_fit()
@export var flip := false:
	set(v):
		flip = v
		_fit()
@export_range(0.0, 2.0, 0.05) var glow := 0.35           # how bright the glow around it is
# Above 1.0 brightens the object's own body a bit on top of whatever the room's
# CanvasModulate/Light2D already darkens it to -- separate from `glow`, which
# only controls the halo. Keeps it shaded (still darker in the dark than in
# the light), just not as dim as the room's own multiply alone would leave it.
@export_range(1.0, 3.0, 0.05) var inner_light := 2.8:
	set(v):
		inner_light = v
		self_modulate = Color(v, v, v)
@export var room_light := false:                         # also a real PointLight2D, for rooms that are dark
	set(v):
		room_light = v
		_fit()
@export_range(0.0, 2.0, 0.05) var room_light_energy := 0.7

const SHEETS: Array[Texture2D] = [preload("cave.png"), preload("ant_infested.png"), preload("ant_colony.png"), preload("hollowfang_nest.png"), preload("magma.png")]
# place in the sheet, number of pictures, 0 floor 1 wall 2 ceiling, size of the glow
const PLACES := [
	[Rect2(0, 0, 20, 17), 1, 0, 22],     # crystal_floor_small
	[Rect2(21, 0, 34, 26), 1, 0, 36],     # crystal_floor_medium
	[Rect2(56, 0, 50, 36), 1, 0, 44],     # crystal_floor_large
	[Rect2(107, 0, 17, 20), 1, 1, 22],     # crystal_wall_small
	[Rect2(125, 0, 26, 34), 1, 1, 36],     # crystal_wall_medium
	[Rect2(152, 0, 36, 50), 1, 1, 44],     # crystal_wall_large
	[Rect2(189, 0, 20, 17), 1, 2, 22],     # crystal_ceiling_small
	[Rect2(210, 0, 34, 26), 1, 2, 36],     # crystal_ceiling_medium
	[Rect2(0, 51, 50, 36), 1, 2, 44],     # crystal_ceiling_large
	[Rect2(51, 51, 16, 12), 1, 0, 18],     # mushroom_small
	[Rect2(68, 51, 24, 22), 1, 0, 28],     # mushroom_medium
	[Rect2(93, 51, 34, 35), 1, 0, 40],     # mushroom_large
	[Rect2(128, 51, 11, 24), 1, 1, 24],     # wall_fungus
	[Rect2(0, 88, 30, 34), 8, 2, 30],     # hanging_threads
]
const CRYSTAL: Array[Color] = [Color("5a9be8"), Color("eaa02f"), Color("d557ac"), Color("45bd86"), Color("ee661a")]
const PLANT: Array[Color] = [Color("39c4b0"), Color("8fbf34"), Color("9a74e0"), Color("d8ac34"), Color("d8501c")]

static var _rings := {}
var _halo := Node2D.new()
var _lamp: PointLight2D
var _t := randf() * 10.0
var _shown := -1

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Same belt-and-suspenders reason as the explicit _fit() call below --
	# the exported default value's own setter isn't guaranteed to have run
	# yet at this point, so set it again directly.
	self_modulate = Color(inner_light, inner_light, inner_light)
	# The body itself is left on the default (shaded) material on purpose --
	# it needs to darken with the room's own CanvasModulate/Light2D like any
	# other sprite, so only the halo below (still unshaded) gives away where
	# it is in the dark. It used to force LIGHT_MODE_UNSHADED here too ("it
	# shines by itself, so a dark room does not darken it"), which is why
	# the crystal/mushroom shape itself stayed fully readable even with
	# `glow` turned all the way down -- that only ever dimmed the halo.
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_halo.material = add
	_halo.show_behind_parent = true
	_halo.draw.connect(_draw_halo)
	add_child(_halo, false, Node.INTERNAL_MODE_FRONT)
	_fit()

func _fit() -> void:
	queue_redraw()
	_halo.queue_redraw()
	if room_light and is_inside_tree():
		if _lamp == null:
			_lamp = PointLight2D.new()
			_lamp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			add_child(_lamp, false, Node.INTERNAL_MODE_FRONT)
		_lamp.texture = ring(PLACES[kind][3] * 2)
		_lamp.color = _color()
		_lamp.position = _box().get_center()
	elif _lamp:
		_lamp.queue_free()
		_lamp = null

func _color() -> Color:
	return CRYSTAL[area] if kind <= Kind.CRYSTAL_CEILING_LARGE else PLANT[area]

# Where the picture sits around the node.
func _box() -> Rect2:
	var s: Vector2 = PLACES[kind][0].size
	match PLACES[kind][2]:
		0: return Rect2(Vector2(-floorf(s.x / 2.0), 1.0 - s.y), s)
		2: return Rect2(Vector2(-floorf(s.x / 2.0), -1.0), s)
	return Rect2(Vector2(-s.x if flip else 0.0, -floorf(s.y / 2.0)), s)

func _process(delta: float) -> void:
	_t += delta
	_halo.modulate.a = glow * (0.86 + 0.14 * sin(_t * 1.6))
	if _lamp:
		_lamp.energy = room_light_energy * (0.92 + 0.08 * sin(_t * 1.6))
	var f := int(_t * 4.0) % int(PLACES[kind][1])
	if f != _shown:
		_shown = f
		queue_redraw()

func _draw() -> void:
	var from: Rect2 = PLACES[kind][0]
	from.position.x += from.size.x * (int(_t * 4.0) % int(PLACES[kind][1]))
	var to := _box()
	if flip:
		to.size.x = -to.size.x
	draw_texture_rect_region(SHEETS[area], to, from)

func _draw_halo() -> void:
	var tex := ring(PLACES[kind][3])
	_halo.draw_texture(tex, (_box().get_center() - tex.get_size() * 0.5).round(), Color(_color(), 0.3))

# Round glow in three steps with a pixel edge.
static func ring(r: int) -> ImageTexture:
	if not _rings.has(r):
		var im := Image.create(r * 2 + 1, r * 2 + 1, false, Image.FORMAT_RGBA8)
		for y in r * 2 + 1:
			for x in r * 2 + 1:
				var d := Vector2(x - r, y - r).length()
				var a := 0.0
				for step: Vector2 in [Vector2(1.0, 0.24), Vector2(0.68, 0.33), Vector2(0.4, 0.43)]:
					if d < r * step.x - 1.5 or (d < r * step.x and (x + y) % 2 == 0):
						a += step.y
				im.set_pixel(x, y, Color(1, 1, 1, a))
		_rings[r] = ImageTexture.create_from_image(im)
	return _rings[r]
