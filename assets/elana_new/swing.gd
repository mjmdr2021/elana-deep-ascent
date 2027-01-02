class_name Swing
extends Node2D
# The loose end of Elana's scarf, or her ponytail. Pure math: a short chain of points that hangs from her,
# gets pulled down by gravity and pushed by the air. Moving, jumping and falling need no extra code.

@export var sprite: Node2D                   # her Sprite2D or AnimatedSprite2D. It follows its place, size and direction
@export var start := Vector2(-10.5, -2)      # where it is attached, from the middle of her frame, in art pixels, facing right
@export_range(3, 20) var length := 9         # in art pixels
@export var gravity := 170.0                 # higher = hangs more
@export var air := 5.5                       # how much the air grabs it. Higher = trails more when she moves
@export var breeze := 0.0                    # wind from the front. 0 underground, there is none. For an outside area try 50
@export var flutter := 130.0                 # how much it waves while she moves. It never waves when she stands still
@export var off_back := 2.5                  # keeps it this far behind her, so it does not hide behind her body in a jump
@export var front_color := Color("b4202f")
@export var back_color := Color("7d0218")
@export var thin_tip := false                # the last pixel is only 1 wide

# How far her head moves in each frame, by animation name. A number is up and down, a Vector2 is both. Only for AnimatedSprite2D.
@export var bob := {}
var shift := Vector2.ZERO                    # the same by hand, for a Sprite2D

var glow := 0.0                              # 0 to 1. For the change into a weapon, so it glows together with her
var glow_color := Color.WHITE

var pixel_size := 1.0
var facing := 1.0

const HALF := Vector2(0.5, 0.5)
var _p: PackedVector2Array = []              # the points, in art pixels in the world
var _old: PackedVector2Array = []
var _side := 1.0
var _t := 0.0
var _speed := 0.0                            # 0 = standing, 1 = walking speed or faster

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	reset()

# Puts it straight behind her. Call it after a respawn or a teleport.
func reset() -> void:
	_p.resize(length)
	_top()
	_side = facing
	for i in length:
		_p[i] = _top() + Vector2(-_side * breeze * air, gravity).normalized() * i
	_old = _p.duplicate()

func _top() -> Vector2:
	# Integration note: in this project, the host (Elana) wires `sprite` from
	# code in its own _ready() -- children ready before their parent, so this
	# node's own _ready()->reset() call runs one step too early the very
	# first time. Harmless (the real reset() right after sprite is actually
	# assigned corrects it the same frame); this just keeps that from being
	# a script error.
	if sprite == null:
		return global_position
	var m := sprite.global_transform
	pixel_size = m.y.length()
	facing = (-1.0 if sprite.flip_h else 1.0) * (-1.0 if m.determinant() < 0.0 else 1.0)
	var move := shift
	visible = true
	if sprite is AnimatedSprite2D and bob.has(sprite.animation):
		var list: Array = bob[sprite.animation]
		var step = list[sprite.frame % list.size()]
		# assets/elana_and_glint -- null in head_positions.json means "hide
		# both (scarf/ponytail) for this frame" instead of a move amount.
		if step == null:
			visible = false
		else:
			move += step if step is Vector2 else Vector2(0, step)
	var p := start + move
	if sprite.flip_h:
		p.x = -p.x
	return m * (p + sprite.offset) / pixel_size

func _physics_process(delta: float) -> void:
	delta = minf(delta, 1.0 / 30.0)
	_t += delta
	_side = move_toward(_side, facing, delta * 7.0)
	var top := _top()
	if top.distance_to(_p[0]) > 60.0:        # she was teleported
		reset()
		return
	# Carries every point along by however far she (the attachment point)
	# herself moved this tick, before any of the rope's own relative physics
	# below -- confirmed by testing: without this, a fast drop (e.g. the
	# small real fall/landing settle right after spawn, or a normal jump)
	# moves _top() out from under the points faster than gravity alone pulls
	# them down to follow, so the distance-preserving relax loop below (which
	# only cares about staying ~1px apart, not which side) can just as
	# happily "fix" that by leaving a point ABOVE the new anchor as below it
	# -- once that happens the chain is folded back on itself and stays that
	# way indefinitely, nothing here ever untangles it. Moving _old along
	# with _p keeps this a pure position carry, not extra velocity.
	var anchor_delta := top - _p[0]
	for i in range(1, length):
		_p[i] += anchor_delta
		_old[i] += anchor_delta
	var now := clampf(((top - _p[0]).length() / delta - 12.0) / 60.0, 0.0, 1.0)
	_speed = lerpf(_speed, now, 1.0 - exp(-8.0 * delta))
	var keep := exp(-air * delta)
	for i in range(1, length):
		var k := float(i) / (length - 1)
		var wind := Vector2(-_side * breeze, 0.0)
		var v := (_p[i] - _old[i]) / delta
		v = wind + (v - wind) * keep
		v.y += (gravity + sin(_t * 7.5 - i * 0.62) * flutter * _speed * k) * delta
		_old[i] = _p[i]
		_p[i] += v * delta
	_old[0] = top
	_p[0] = top
	for i in range(1, length):               # push it out from behind her body
		var back := (top.x - _p[i].x) * signf(_side)
		var want := minf(i * 0.9, off_back) * absf(_side)
		if back < want:
			# Also shift _old by the same amount, or next frame's v := (_p -
			# _old) / delta reads this correction as real velocity instead of
			# a plain position nudge -- with off_back > 0 (the scarf; the
			# ponytail's is 0 and never takes this branch) that phantom kick
			# fires every single tick the point is still behind target,
			# pumping in fake energy each frame. Confirmed by testing: the
			# scarf never settled, staying visibly knotted/folded over itself
			# (a chaotic, non-monotonic _p shape) for as long as it ran.
			var push := (want - back) * signf(_side) * 0.35
			_p[i].x -= push
			_old[i].x -= push
	for n in 10:                             # keep the points 1 pixel apart
		_p[0] = top
		for i in range(1, length):
			var d := _p[i] - _p[i - 1]
			var l := maxf(d.length(), 0.001)
			var fix := d * ((l - 1.0) / l)
			if i == 1:
				_p[i] -= fix
			else:
				_p[i - 1] += fix * 0.5
				_p[i] -= fix * 0.5
		for i in range(2, length):           # it is cloth, so it does not fold into sharp corners
			var d := _p[i] - _p[i - 2]
			var l := maxf(d.length(), 0.001)
			if l < 1.7:
				_p[i] += d / l * (1.7 - l) * 0.5

func _process(_delta: float) -> void:
	queue_redraw()

# The pixels it covers right now, from its top. [front ones, back ones]
func _cells() -> Array:
	var cells: Array[Vector2i] = []
	for i in length - 1:
		var a := _p[i] - _p[0]
		var b := _p[i + 1] - _p[0]
		for s in 3:
			var c := Vector2i(a.lerp(b, s / 3.0).round())
			if cells.is_empty() or cells[-1] != c:
				cells.append(c)
	var end := _p[length - 1] - _p[0]
	var flat := absf(end.x) >= absf(end.y) * 0.8
	var under := Vector2i(0, 1) if flat else Vector2i(-1 if facing > 0.0 else 1, 0)
	var back: Array[Vector2i] = []
	for c in cells:
		back.append(c + under)
	if thin_tip:
		cells.pop_back()
	return [cells, back]

# assets/scarf_effects_fix -- the middle of every pixel it covers, in the
# world. HerbAura and HollowscaleShell use this (via swings) to wrap their
# own shader-based aura/line around the scarf and ponytail too, instead of
# this node drawing its own separate outline.
func covered() -> PackedVector2Array:
	var list := PackedVector2Array()
	if _p.size() < length:
		return list
	var top := _top()
	for part in _cells():
		for c in part:
			list.append((top + Vector2(c)) * pixel_size)
	return list

func _draw() -> void:
	var top := _top()
	var origin := top
	# drawn on Elana's own pixel grid, so it never shakes against her sprite
	draw_set_transform_matrix(global_transform.affine_inverse() * Transform2D(0.0, Vector2.ONE * pixel_size, 0.0, origin * pixel_size))
	var parts := _cells()
	for c in parts[1]:
		draw_rect(Rect2(Vector2(c) - HALF, Vector2.ONE), back_color.lerp(glow_color, glow))
	for c in parts[0]:
		draw_rect(Rect2(Vector2(c) - HALF, Vector2.ONE), front_color.lerp(glow_color, glow))
