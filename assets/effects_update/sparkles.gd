class_name Sparkles
extends Node2D
# Small twinkling stars along the border of an area (or inside it). For things that wait for the player or light up.
# Works in the world and on buttons (put it into the button as a child, after the picture).

@export var area := Rect2(-8, -16, 16, 32)      # where they appear, in art pixels, from this node
@export var border := true                      # only along the edge of the area, so the picture stays free
@export_range(0, 30) var amount := 5            # how many at the same time
@export var pixel_size := 1.0                   # how big one art pixel is for this node. On the 4x buttons: 4
@export var color := Color("ffd84a")
@export var bright := Color("fffbe0")
@export var rising := 0.0                      # part of them that floats up. 0 = they only twinkle
@export var biggest := 2                        # longest arm of a star in pixels: 1 or 2
@export var glow := false                       # a light that runs clockwise around the border, with a tail
@export var glow_seconds := 2.2                 # time for one round
@export_range(0.1, 1.0) var glow_tail := 0.45   # length of the tail, part of the border
@export var on := true

var _all: Array[Dictionary] = []
var _wait := 0.0
var _run := 0.0
var _drawn := false
var _lit := 0.0                                 # fades in and out with "on"

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

# Many at once: the moment it lights up, or a skill is learned.
func burst(n := 16) -> void:
	for i in n:
		_add(true)

func _spot() -> Vector2:
	var inner := area.size - Vector2.ONE
	if not border:
		return area.position + inner * Vector2(randf(), randf())
	return _walk(randf() * (inner.x + inner.y) * 2.0)

# The point this far around the edge, clockwise from the top left.
func _walk(d: float) -> Vector2:
	var inner := area.size - Vector2.ONE
	d = fposmod(d, (inner.x + inner.y) * 2.0)
	for side in [[Vector2.ZERO, Vector2.RIGHT, inner.x], [Vector2(inner.x, 0), Vector2.DOWN, inner.y], [inner, Vector2.LEFT, inner.x], [Vector2(0, inner.y), Vector2.UP, inner.y]]:
		if d < side[2]:
			return area.position + side[0] + side[1] * d
		d -= side[2]
	return area.position

func _add(up: bool) -> void:
	var at := _spot()
	for k in 6:                                        # not on top of another one
		if _all.all(func(s): return s.at.distance_to(at) > 3.5):
			break
		at = _spot()
	_all.append({at = at, t = 0.0, life = randf_range(0.55, 1.0) * (1.2 if up else 1.0),
		v = Vector2(randf_range(-4, 4), randf_range(-16, -8)) if up else Vector2.ZERO, size = randi_range(1, biggest) if not up else 1})

func _process(delta: float) -> void:
	_wait -= delta
	_run = fmod(_run + delta / glow_seconds, 1.0)
	_lit = move_toward(_lit, 1.0 if on and glow else 0.0, delta * 3.0)
	if on and is_visible_in_tree() and _wait <= 0.0 and _all.size() < amount:
		_wait = 0.8 / maxf(1.0, amount) * randf_range(0.5, 1.4)
		_add(randf() < rising)
	for s in _all:
		s.t += delta
		s.at += s.v * delta
	_all = _all.filter(func(s): return s.t < s.life)
	if not _all.is_empty() or _lit > 0.0 or _drawn:
		queue_redraw()

func _draw() -> void:
	_drawn = not _all.is_empty() or _lit > 0.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * pixel_size)
	if _lit > 0.0:
		var sz := area.size - Vector2.ONE
		var all := (sz.x + sz.y) * 2.0
		for y in range(-3, int(area.size.y) + 3):
			for x in range(-3, int(area.size.x) + 3):
				var p := Vector2(x, y)
				var e := p.clamp(Vector2.ZERO, sz)                 # nearest point of the border, and how far around it is
				var gaps := [e.y, sz.x - e.x, sz.y - e.y, e.x]
				var near: float = gaps.min()
				var d := 0.0
				match gaps.find(near):
					0: d = e.x
					1: e.x = sz.x; d = sz.x + e.y
					2: d = sz.x + sz.y + sz.x - e.x
					3: d = all - e.y
				var far := p.distance_to(e) + near
				if far > 3.2 or (near > 0.0 and far > 1.0):
					continue
				var behind := fposmod(_run * all - d, all) / (all * glow_tail)   # 0 = head, 1 = end of the tail
				var ahead := (fposmod(d - _run * all, all)) / 3.0                 # short soft edge in front of the head
				var a := maxf(1.0 - behind, 1.0 - ahead if ahead < 1.0 else 0.0) * _lit
				if a <= 0.0:
					continue
				var on_line := far < 0.5
				var c := bright if on_line and behind < 0.22 else color
				draw_rect(Rect2(area.position + p, Vector2.ONE), Color(c, a * (1.0 if on_line else 0.5 * pow(1.0 - far / 3.6, 1.3))))
	for s in _all:
		var k := sin(s.t / s.life * PI)
		var arm := int(round(k * s.size))
		var p: Vector2 = s.at.round()
		for i in range(1, arm + 1):
			var c := color if i == arm else bright
			for way in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw_rect(Rect2(p + way * i, Vector2.ONE), c)
		draw_rect(Rect2(p, Vector2.ONE), bright if k > 0.35 else color)
