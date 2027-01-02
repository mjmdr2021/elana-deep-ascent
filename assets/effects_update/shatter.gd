class_name Shatter
extends Node2D
# Breaks any picture into its own pieces. They fly, fall, bounce once and disappear, with small debris and smoke.
# No sprite sheets. It removes itself.
#   Shatter.destroy(sprite, "rock", floor_y, away)      the thing is destroyed. Hide or remove the thing itself
#   Shatter.chips(sprite, "rock", hit_point, away)      it was only hit: a few crumbs
# style: "rock", "wood", "ice", "ore". floor_y: height of the floor under it, in the world. away: direction the hit pushes to

const STYLES := {
	# size of the pieces across and down in art pixels, debris, smoke puffs, color of the smoke
	"rock": [10.0, 9.0, 26, 11, Color("a08a78")],
	"wood": [17.0, 5.0, 20, 6, Color("b39a7c")],
	"ice": [5.5, 14.0, 30, 7, Color("cfeaff")],
	"ore": [7.0, 6.5, 20, 6, Color("a08a78")],     # ore in the mine never breaks: only chips()
}
const GRAVITY := 420.0                          # art pixels

var _px := 1.0
var _floor := INF                               # all in art pixels of the world from here on
var _parts: Array[Dictionary] = []
var _dots: Array[Dictionary] = []
var _puffs: Array[Dictionary] = []
var _t := 0.0

static func destroy(sprite: Node2D, style := "rock", floor_y := INF, away := Vector2.ZERO) -> Shatter:
	var s := _make(sprite, floor_y)
	s._cut(sprite, style, away.normalized() if away != Vector2.ZERO else Vector2.ZERO)
	return s

static func chips(sprite: Node2D, style := "rock", point := Vector2.INF, away := Vector2.ZERO, floor_y := INF) -> Shatter:
	var s := _make(sprite, floor_y)
	var p := (sprite.global_position if point == Vector2.INF else point) / s._px
	s._debris(_picture(sprite), Rect2(p - Vector2(3, 4), Vector2(6, 8)), 9, away.normalized(), 0.75)
	s._puffs.append(_puff(p, Vector2(randf_range(-4, 4), -8), 2.5, 0.3, STYLES[style][4]))
	return s

static func _make(sprite: Node2D, floor_y: float) -> Shatter:
	var s := Shatter.new()
	s._px = sprite.global_transform.y.length()
	s._floor = floor_y / s._px
	s.top_level = true
	s.z_as_relative = false
	s.z_index = mini(_height(sprite) + 1, RenderingServer.CANVAS_ITEM_Z_MAX)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.get_viewport().add_child(s)          # not into the thing itself: that can be freed right away
	s.global_transform = Transform2D(0.0, Vector2.ONE * s._px, 0.0, Vector2.ZERO)
	return s

static func _height(n: Node) -> int:
	var z := 0
	while n is CanvasItem:
		z += n.z_index
		if not n.z_as_relative:
			break
		n = n.get_parent()
	return z

# The frame that is shown right now.
static func _picture(sprite: Node2D) -> Image:
	var tex: Texture2D
	var r := Rect2()
	if sprite is AnimatedSprite2D:
		tex = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
		r = Rect2(Vector2.ZERO, tex.get_size())
	else:
		tex = sprite.texture
		r = sprite.region_rect if sprite.region_enabled else Rect2(Vector2.ZERO, tex.get_size())
		r.size /= Vector2(sprite.hframes, sprite.vframes)
		r.position += r.size * Vector2(sprite.frame_coords)
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	img = img.get_region(Rect2i(r))
	if sprite.flip_h:
		img.flip_x()
	return img

func _cut(sprite: Node2D, style: String, away: Vector2) -> void:
	var st: Array = STYLES[style]
	var img := _picture(sprite)
	var size := Vector2(img.get_size())
	var zero: Vector2 = (sprite.global_transform * (sprite.offset - (size * 0.5 if sprite.centered else Vector2.ZERO) * 1.0) / _px).round()
	if _floor == INF:
		_floor = zero.y + img.get_used_rect().end.y
	# crooked cells
	var seeds: Array[Vector2] = []
	var y := 0.0
	while y < size.y + st[1]:
		var x := 0.0
		while x < size.x + st[0]:
			seeds.append(Vector2(x + randf_range(-0.4, 0.4) * st[0], y + randf_range(-0.4, 0.4) * st[1]))
			x += st[0]
		y += st[1]
	var cells := {}
	for py in int(size.y):
		for px in int(size.x):
			if img.get_pixel(px, py).a < 0.5:
				continue
			var best := 0
			var near := INF
			for i in seeds.size():
				var d := ((Vector2(px, py) - seeds[i]) / Vector2(st[0], st[1])).length_squared()
				if d < near:
					near = d
					best = i
			if not cells.has(best):
				cells[best] = []
			cells[best].append(Vector2i(px, py))
	var used := Rect2(img.get_used_rect())
	var mid := used.get_center()
	for c: Array in cells.values():
		if c.size() < 5:
			continue
		var box := Rect2i(c[0], Vector2i.ONE)
		for p: Vector2i in c:
			box = box.merge(Rect2i(p, Vector2i.ONE))
		var one := Image.create(box.size.x, box.size.y, false, Image.FORMAT_RGBA8)
		for p: Vector2i in c:
			one.set_pixelv(p - box.position, img.get_pixelv(p))
		var turns: Array[ImageTexture] = []
		for k in 4:
			turns.append(ImageTexture.create_from_image(one))
			one.rotate_90(CLOCKWISE)
		var at := Vector2(box.position) + Vector2(box.size) * 0.5
		var out := (at - mid) / (used.size * 0.5)
		_parts.append({tex = turns, at = zero + at, turn = 0.0, spin = randf_range(3.0, 9.0) * (1.0 if out.x + away.x > 0.0 else -1.0),
			v = Vector2(out.x * 55.0 + away.x * 65.0 + randf_range(-18, 18), -70.0 - 55.0 * randf() + out.y * 45.0 + away.y * 30.0),
			life = randf_range(0.75, 1.25), lands = 0})
	_debris(img, Rect2(zero + used.position, used.size), st[2], away, 1.0)
	for i in int(st[3]):
		var low := i % 2 == 0
		var spot := zero + used.position + used.size * Vector2(randf_range(0.05, 0.95), randf_range(0.8, 1.0) if low else randf_range(0.2, 0.8))
		_puffs.append(_puff(spot, Vector2((spot.x - zero.x - mid.x) * (1.5 if low else 0.6) + away.x * 12.0, -6.0 if low else -14.0), randf_range(3.5, 6.5), randf_range(0.5, 0.85), st[4]))

static func _puff(at: Vector2, v: Vector2, r: float, life: float, c: Color) -> Dictionary:
	return {at = at, v = v, r = r, life = life, c = c}

func _debris(img: Image, box: Rect2, n: int, away: Vector2, force: float) -> void:
	var r := img.get_used_rect()
	for i in n:
		var c := Color.TRANSPARENT
		for k in 12:
			c = img.get_pixel(r.position.x + randi() % r.size.x, r.position.y + randi() % r.size.y)
			if c.a > 0.5:
				break
		if c.a < 0.5:
			continue
		_dots.append({at = box.position + box.size * Vector2(randf(), randf()), c = c, size = 2 if i % 3 == 0 else 1,
			v = Vector2(randf_range(-60, 60) + away.x * 55.0, randf_range(-130, -35)) * force, life = randf_range(0.5, 1.0)})

func _process(delta: float) -> void:
	_t += delta
	for p in _parts:
		var low: float = _floor - p.tex[int(p.turn) % 4].get_height() * 0.5
		if p.lands < 2:
			p.v.y += GRAVITY * delta
			p.turn = fposmod(p.turn + p.spin * delta, 4.0)
			p.at += p.v * delta
			if p.at.y >= low and p.v.y > 0.0:
				p.lands += 1
				p.v = Vector2(p.v.x * 0.5, -p.v.y * 0.28)
				p.spin *= 0.4
				_puffs.append(_puff(Vector2(p.at.x, _floor - 1.0), Vector2(p.v.x * 0.2, -4), 1.8, 0.25, Color("a08a78")))
				if p.lands == 2:
					p.turn = float(roundi(p.turn) % 4)
		low = _floor - p.tex[int(p.turn) % 4].get_height() * 0.5
		if p.lands == 2 or p.at.y > low:
			p.at.y = low
	for d in _dots:
		d.v.y += GRAVITY * delta
		d.at += d.v * delta
		if d.at.y > _floor - 1.0:
			d.at.y = _floor - 1.0
			d.v = Vector2(d.v.x * 0.5, -d.v.y * 0.3)
	for p in _puffs:
		p.at += p.v * delta
		p.v *= 1.0 - 2.0 * delta
		p.life -= delta
	_parts = _parts.filter(func(p): return _t < p.life)
	_dots = _dots.filter(func(d): return _t < d.life)
	_puffs = _puffs.filter(func(p): return p.life > 0.0)
	if _parts.is_empty() and _dots.is_empty() and _puffs.is_empty():
		queue_free()
	queue_redraw()

func _draw() -> void:
	for p in _parts:
		if p.life - _t < 0.3 and int(_t * 24.0) % 2 == 0:      # blinks away
			continue
		var tex: Texture2D = p.tex[int(p.turn) % 4]
		draw_texture(tex, (p.at - tex.get_size() * 0.5).round())
	for d in _dots:
		draw_rect(Rect2(d.at.floor(), Vector2.ONE * d.size), d.c)
	_smoke(0.0, 0.3)                                            # the puffs melt into one cloud, a bit brighter inside
	_smoke(1.7, 0.22)

# Row by row, so that puffs that overlap do not get darker.
func _smoke(smaller: float, alpha: float) -> void:
	var rows := {}
	for p in _puffs:
		var k := clampf(p.life / 0.5, 0.0, 1.0)
		var r: float = p.r * (0.3 + 0.7 * k) - smaller
		if r < 0.8:
			continue
		for lump: Vector3 in [Vector3(0, 0, 1), Vector3(-0.7, 0.25, 0.65), Vector3(0.75, 0.3, 0.6)]:
			var q := r * lump.z
			var at: Vector2 = (p.at + Vector2(lump.x, lump.y) * r - Vector2.ONE * smaller * 0.4).floor()
			for j in range(-int(q), int(q) + 1):
				var w := int(sqrt(q * q - j * j))
				var y := int(at.y) + j
				if y < _floor:
					if not rows.has(y):
						rows[y] = {c = p.c, x = []}
					rows[y].x.append(Vector2i(int(at.x) - w, int(at.x) + w + 1))
	for y: int in rows:
		var spans: Array = rows[y].x
		spans.sort()
		var now: Vector2i = spans[0]
		for sp: Vector2i in spans.slice(1) + [Vector2i(1 << 30, 1 << 30)]:
			if sp.x <= now.y:
				now.y = maxi(now.y, sp.y)
			else:
				draw_rect(Rect2(now.x, y, now.y - now.x, 1), Color(rows[y].c, alpha))
				now = sp
