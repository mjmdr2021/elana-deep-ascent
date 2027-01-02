class_name BoneFloor
extends Shatter
# The floor full of bones breaks: every bone you saw in it flies away, falls through the hole or lands on the sides.
# Uses the smoke and debris of Shatter (effects_update). Removes itself.
#   BoneFloor.smash(sprite, hit_point, opening)
# sprite = the Sprite2D with bone_floor.png. Hide or free the floor afterwards.
# opening = left and right edge (world x) of the shaft below, if it is narrower than the floor: then bones lie on the ledges

const BONES := preload("bones.png")             # 20x20 cells: 8 kinds, straight and turned by 45 degrees
const REST_TIME := 2.2                          # how long bones stay on the ground beside the hole
# kind, angle / 45, x, y from the top left of the floor, of every bone in bone_floor.png
const BLOCK := Rect2(24, 12, 128, 32)            # the floor itself inside the picture, the rest hangs over the edges
const PLACES := [[1, 3, 0, 13], [4, 7, 91, 35], [2, 4, 5, 4], [1, 7, 29, 19], [5, 4, 82, 25], [6, 3, -7, 1], [1, 0, 20, 4], [4, 4, 135, 27], [2, 4, 79, 33], [1, 4, 84, 12], [5, 0, 62, 12], [6, 4, 43, 19], [1, 1, 96, 9], [4, 0, 123, 3], [2, 0, 14, 13], [1, 4, 76, 5], [5, 4, 81, 21], [6, 4, 15, 37], [1, 1, 106, 10], [4, 4, 66, 1], [2, 5, 87, 4], [1, 4, 41, 3], [5, 4, 105, 25], [6, 5, 75, 11], [1, 3, 24, 9], [4, 3, 44, 34], [2, 0, 68, 33], [1, 5, 105, 37], [5, 3, 31, 37], [6, 0, 69, 28], [1, 7, 31, 3], [4, 3, 45, 29], [2, 0, 116, 19], [1, 1, 9, 33], [5, 1, 105, 1], [6, 1, 68, 17], [1, 1, 104, 17], [4, 5, 14, 25], [2, 5, -3, 29], [1, 0, 124, 34], [5, 7, 115, 2], [6, 4, 122, 28], [1, 7, 112, 33], [4, 0, 93, 20], [2, 0, -9, 20], [1, 7, 52, 3], [5, 7, 16, 17], [6, 0, 127, 21], [1, 0, 121, 11], [4, 4, 51, 37], [2, 1, 24, 26], [1, 4, 134, 13], [5, 4, 45, 11], [6, 0, 4, 20], [1, 3, -5, 35], [4, 7, 95, 25], [2, 1, 34, 28], [1, 5, 51, 20], [5, 1, 37, 12], [6, 0, 57, 29], [0, 1, 55, 31], [1, 4, -9, 6], [1, 3, 37, 32], [4, 3, 96, 22], [2, 4, 22, 32], [0, 0, 104, 28], [6, 7, 82, 6], [1, 5, 95, 6], [7, 0, 29, 20], [5, 4, 62, 23], [2, 0, 72, 14], [0, 1, 44, 23], [1, 7, 3, 14], [1, 5, 12, 6], [4, 4, 132, 19], [2, 5, 8, 19], [0, 2, 132, 7], [6, 4, 64, 6], [1, 0, 47, 6], [7, 4, 106, 11], [5, 0, -1, 29], [2, 1, 124, 29], [0, 2, 86, 30], [1, 4, 89, 11], [1, 4, 50, 12], [4, 3, 16, 13], [2, 4, 37, 12], [0, 0, 119, 12], [6, 4, 112, 20], [1, 4, 78, 20], [7, 0, 110, 6], [5, 4, -4, 22], [2, 1, 69, 28], [0, 7, 25, 7], [4, 1, -5, 8], [1, 0, 132, 7], [2, 0, -7, 17], [1, 7, 134, 15], [4, 1, -4, 26], [1, 0, 134, 23], [1, 2, 20, 33], [5, 3, 30, 32], [5, 1, 49, 33], [6, 2, 59, 35], [5, 2, 69, 35], [4, 2, 85, 34], [1, 0, 98, 35], [5, 2, 111, 32], [0, 0, -3, 18], [0, 7, 131, 25], [0, 1, 50, 33], [1, 0, -12, 0], [0, 7, 16, -4], [2, 1, 33, -4], [1, 0, 48, 0], [4, 0, 66, 2], [0, 0, 83, 0], [3, 1, 97, -2], [2, 0, 110, -1], [1, 7, 122, -1], [3, 0, 138, 0], [5, 0, 3, 0]]

var _hole := Vector2.ZERO                       # left and right edge
var _open := Vector2.ZERO                       # the same for the shaft below
var _deep := 0.0                                # where the floor ends
var _bones: Array[Dictionary] = []

static func smash(sprite: Sprite2D, hit := Vector2.INF, opening := Vector2.ZERO) -> BoneFloor:
	var s := BoneFloor.new()
	s._px = sprite.global_transform.y.length()
	s.top_level = true
	s.z_as_relative = false
	s.z_index = mini(Shatter._height(sprite) + 1, RenderingServer.CANVAS_ITEM_Z_MAX)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.get_viewport().add_child(s)
	s.global_transform = Transform2D(0.0, Vector2.ONE * s._px, 0.0, Vector2.ZERO)
	var all := sprite.texture.get_size()
	var zero: Vector2 = (sprite.global_transform * (sprite.offset - (all * 0.5 if sprite.centered else Vector2.ZERO) + BLOCK.position) / s._px).round()
	var size := BLOCK.size
	var at: Vector2 = zero + Vector2(size.x * 0.5, 0) if hit == Vector2.INF else hit / s._px
	s._hole = Vector2(zero.x, zero.x + size.x)
	s._open = s._hole if opening == Vector2.ZERO else opening / s._px
	s._floor = zero.y
	s._deep = zero.y + size.y
	for p in PLACES:
		s._bone(p[0], p[1], zero + Vector2(p[2], p[3]), at)
	for i in 30:                                # small ones from deeper inside
		s._bone([2, 3, 3, 5, 7][randi() % 5], randi() % 8, zero + size * Vector2(randf(), randf()), at)
	s._debris(Shatter._picture(sprite), Rect2(zero, size), 60, Vector2.ZERO, 1.25)
	for i in 26:
		var spot := zero + size * Vector2(randf(), randf_range(0.0, 0.9))
		s._puffs.append(Shatter._puff(spot, Vector2((spot.x - at.x) * 0.5, randf_range(-26, -4)), randf_range(4.5, 8.0), randf_range(0.5, 1.0), Color("b09a7c")))
	return s

func _bone(kind: int, angle: int, at: Vector2, hit: Vector2) -> void:
	var far := at - hit
	var near := clampf(1.0 - far.length() / 90.0, 0.15, 1.0)        # the closer to the hit, the harder it flies
	_bones.append({kind = kind, turn = float(angle), at = at, lands = 0, rest = 0.0, wait = far.length() / 900.0,
		spin = randf_range(6.0, 20.0) * (1.0 if randf() < 0.5 else -1.0),
		v = Vector2(far.x * randf_range(0.8, 2.0) + randf_range(-45, 45), -randf_range(70.0, 240.0) * near - 30.0)})

func _process(delta: float) -> void:
	_t += delta
	for b in _bones:
		if _t < b.wait or b.lands > 2:
			b.rest += delta if b.lands > 2 else 0.0
			continue
		var before: float = b.at.y
		b.v.y += GRAVITY * delta
		b.at += b.v * delta
		b.turn = fposmod(b.turn + b.spin * delta, 8.0)
		var half := 5.0 if b.kind == 0 else 2.0
		if before > _floor:                         # inside the hole: the sides are solid
			var walls := _hole if before <= _deep else _open
			if b.at.x < walls.x + half or b.at.x > walls.y - half:
				b.at.x = clampf(b.at.x, walls.x + half, walls.y - half)
				b.v.x *= -0.4
			_land(b, before, _deep - half, _open)
		else:
			_land(b, before, _floor - half, _hole)
	for d in _dots:
		d.v.y += GRAVITY * delta
		d.at += d.v * delta
	for p in _puffs:
		p.at += p.v * delta
		p.v *= 1.0 - 2.0 * delta
		p.life -= delta
	_bones = _bones.filter(func(b): return b.rest < REST_TIME and b.at.y < _deep + 230.0)
	_dots = _dots.filter(func(d): return _t < d.life * 1.3 and (d.at.y < _floor or (d.at.x > _hole.x and d.at.x < _hole.y and d.at.y < _deep) or (d.at.x > _open.x and d.at.x < _open.y)))
	_puffs = _puffs.filter(func(p): return p.life > 0.0)
	if _bones.is_empty() and _dots.is_empty() and _puffs.is_empty():
		queue_free()
	queue_redraw()

# Ground at this height, except between the two edges of the gap.
func _land(b: Dictionary, before: float, low: float, gap: Vector2) -> void:
	if before > low or b.at.y <= low or (b.at.x >= gap.x and b.at.x <= gap.y):
		return
	b.at.y = low
	b.lands += 1
	b.v = Vector2(b.v.x * 0.5, -b.v.y * 0.35)
	b.spin *= 0.5
	if b.lands > 2:                                 # lies flat now
		b.turn = 0.0 if b.kind == 0 else float((roundi(b.turn / 4.0) * 4) % 8)

func _draw() -> void:
	for b in _bones:
		if REST_TIME - b.rest < 0.4 and int(_t * 24.0) % 2 == 0:    # blinks away
			continue
		var n := int(b.turn) % 8
		draw_set_transform(b.at.round(), (n / 2) * PI * 0.5, Vector2.ONE)
		draw_texture_rect_region(BONES, Rect2(-10, -10, 20, 20), Rect2(b.kind * 20, (n % 2) * 20, 20, 20))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for d in _dots:
		draw_rect(Rect2(d.at.floor(), Vector2.ONE * d.size), d.c)
	var f := _floor                                                  # the smoke may also be inside the hole
	_floor = INF
	_smoke(0.0, 0.26)
	_smoke(1.7, 0.2)
	_floor = f
