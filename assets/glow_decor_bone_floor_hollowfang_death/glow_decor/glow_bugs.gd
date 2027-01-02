class_name GlowBugs
extends Node2D
# A few glowing bugs that fly around slowly and blink. All drawn by code.

@export var area := GlowDecor.Area.CAVE
@export_range(1, 30) var amount := 4
@export var space := Rect2(-80, -50, 160, 90)           # where they fly, around this node, in art pixels
@export_range(0.0, 2.0, 0.05) var glow := 0.35

const DIM: Array[Color] = [Color("b8cf3a"), Color("8fbf34"), Color("eaa02f"), Color("45bd86"), Color("ee661a")]
const LIT: Array[Color] = [Color("f4ff9c"), Color("eaff9c"), Color("fff0a8"), Color("d8ffe4"), Color("ffe08a")]

var _bugs: Array[Dictionary] = []
var _halo := Node2D.new()
var _t := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var own := CanvasItemMaterial.new()
	own.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = own
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_halo.material = add
	_halo.show_behind_parent = true
	_halo.draw.connect(_draw_halo)
	add_child(_halo)
	for i in amount:
		_bugs.append({a = randf() * TAU, b = randf() * TAU, c = randf() * TAU, u = randf_range(0.25, 0.55), v = randf_range(0.3, 0.7),
			home = Vector2(randf(), randf()), at = Vector2.ZERO, right = true, lit = 0.0})

func _process(delta: float) -> void:
	_t += delta
	for g in _bugs:
		var way := Vector2(minf(30.0, space.size.x * 0.5), minf(20.0, space.size.y * 0.5))
		var mid: Vector2 = space.position + way + (space.size - way * 2.0) * g.home
		var was: float = g.at.x
		g.at = mid + way * Vector2(sin(_t * g.u + g.a), sin(_t * g.v + g.b))
		g.right = g.at.x >= was
		g.lit = 0.5 + 0.5 * sin(_t * 1.5 + g.c)
	queue_redraw()
	_halo.queue_redraw()

func _draw() -> void:
	var up := int(_t * 14.0) % 2
	for g in _bugs:
		var p: Vector2 = g.at.round()
		var d := 1.0 if g.right else -1.0
		var body := LIT[area] if g.lit > 0.35 else DIM[area]
		for q in [[Vector2(0, 0), body], [Vector2(-d, 0), LIT[area] if g.lit > 0.6 else DIM[area]], [Vector2(-d, 1), body], [Vector2(0, 1), DIM[area]], [Vector2(d, 0), Color("3c2a22")],
				[Vector2(0, -1 - up), Color(LIT[area], 0.5)], [Vector2(-d, -1 - up), Color(LIT[area], 0.35)]]:
			draw_rect(Rect2(p + q[0], Vector2.ONE), q[1])

func _draw_halo() -> void:
	for g in _bugs:
		var tex := GlowDecor.ring(int(7.0 + 6.0 * g.lit))
		_halo.draw_texture(tex, g.at.round() - Vector2.ONE * floorf(tex.get_width() * 0.5), Color(LIT[area], (0.1 + 0.2 * g.lit) * glow))
