class_name GlintSprite
extends Sprite2D
# Glint with his 6 idle animations, 4 looks for scouting, and a smear when Elana turns around or falls.
# He breathes and moves his whiskers. The cute things only happen while Elana stands still.
# The smears are math: they pull the picture he shows long, so they work with every look and every herb color.

const FPS := 10.5
const FRAMES := 48
const SIZE := 20
const SHEETS := {
	"breathe": preload("sprites/glint_breathe.png"),
	"ears": preload("sprites/glint_ears.png"),       # flicks his ears and looks around
	"tilt": preload("sprites/glint_tilt.png"),       # tilts his head
	"puff": preload("sprites/glint_puff.png"),       # puffs up like a balloon
	"boop": preload("sprites/glint_boop.png"),       # boops a speck of dust
	"sleep": preload("sprites/glint_sleep.png"),     # nods off and wakes up again
	"scout_sword": preload("sprites/glint_scout_sword.png"),
	"scout_claw": preload("sprites/glint_scout_claw.png"),
	"scout_spear": preload("sprites/glint_scout_spear.png"),
	"scout_hammer": preload("sprites/glint_scout_hammer.png"),
}
const CUTE := ["ears", "tilt", "puff", "boop"]

const TURN_GO := 0.15                # seconds from one side of her to the other
const TURN_LAG := 0.055              # the end of the smear comes this much later
const TURN_ROWS := [0.35, 0.5, 0.62, 0.8, 1.0, 0.86, 1.0, 0.72, 0.94, 0.6, 0.45, 0.3]
const DROP_ROOM := 16
const DROP_COLUMNS := [0.0, 0.28, 0.5, 0.72, 1.0, 0.84, 1.05, 0.8, 0.92, 0.55, 0.3, 0.0]
const DROP_COLORS := [Color("3cc6da"), Color("4fc3d6"), Color("9ceef7")]

@export var wait_min := 5.0          # seconds between two cute ones
@export var wait_max := 10.0
@export var sleepy_after := 25.0     # Elana stands still this long: he falls asleep. 0 = never
@export var float_pixels := 1.0      # how far he floats up and down. 0 if the game already moves him
@export var pixel_size := 1.0        # size of one art pixel for this sprite. 1 if only the camera or the parent scales
@export var behind_z := -1           # added to his z index while he zips behind her
@export var full_drop := 250.0       # falling speed in art pixels per second where the smear is longest

# "" = his normal look. "sword", "claw", "spear" or "hammer" while he scouts and Elana has that weapon
var scout_look := "":
	set(v):
		if scout_look != v:
			scout_look = v
			play("breathe")
var busy := false:                   # true whenever he is doing something else. He then only breathes
	set(v):
		busy = v
		if v and playing != "breathe":
			play("breathe")
var still_time := 0.0                # seconds Elana has been standing still. The game sets this. 0 = she moves
var fall_speed := 0.0                # how fast Elana falls, in art pixels per second. 0 on the ground and going up. The game sets this
var playing := ""

var _t := 0.0
var _wait := 0.0
var _last := ""
var _float := 0.0
var _turn := 99.0
var _way := Vector2.ZERO             # from his new place to where he was, in his own pixels
var _own_z := 0
var _behind := false
var _long := 0.0
var _images := {}
var _smear: ImageTexture

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	play("breathe")

# Call it at the moment Elana turns around, after he was put on her other side. from = where he was, in the world
func turn(from: Vector2) -> void:
	var way := (from - global_position) / _scale()
	if scout_look != "" or way.length() < 6.0 or way.length() > 80.0:
		return
	if _turn < TURN_GO:                                    # she turned again before he arrived
		way += _way * (1.0 - smoothstep(0.0, 1.0, _turn / TURN_GO))
	_way = way
	_turn = 0.0
	if not _behind:
		_behind = true
		_own_z = z_index
		z_index += behind_z
	if playing != "breathe":
		play("breathe")

# Stops the smears at once: he changes into a weapon, respawn, room change.
func stop_smear() -> void:
	_turn = 99.0
	_long = 0.0
	fall_speed = 0.0
	_in_front()

func play(anim: String) -> void:
	playing = anim
	_t = 0.0
	if anim == "breathe":
		_wait = randf_range(wait_min, wait_max)
	_show(0)

func _process(delta: float) -> void:
	_t += delta
	_float = fmod(_float + delta, TAU)
	_turn += delta
	_long = move_toward(_long, clampf(fall_speed / full_drop, 0.0, 1.0) * 12.0, delta * 130.0)
	if scout_look != "":
		_long = 0.0
	if _turn < TURN_GO + TURN_LAG:
		_show_turn()
		return
	_in_front()
	if _long >= 1.5:
		if playing != "breathe":
			play("breathe")
		_show_drop()
		return
	_idle(delta)

func _idle(delta: float) -> void:
	var f := int(_t * FPS)
	if playing == "breathe":
		_show(f % FRAMES)
		if scout_look != "" or busy or (still_time <= 0.0):
			_wait = maxf(_wait, wait_min * 0.5)
			return
		_wait -= delta
		if (_wait > 0.0 and not _sleepy()) or f % FRAMES != 0:   # start the next one from his normal pose
			return
		var pick := "sleep"
		if not _sleepy():
			pick = CUTE.pick_random()
			if pick == _last:
				pick = CUTE[(CUTE.find(pick) + 1) % CUTE.size()]
		_last = pick
		play(pick)
	elif playing == "sleep" and still_time < sleepy_after and f < 38:
		_t = 38.0 / FPS                    # Elana moves: the bubble pops and he jumps awake
		_show(38)
	elif playing != "sleep" and still_time <= 0.0:
		play("breathe")                    # she walks: he stops playing
	elif f >= FRAMES:
		play("breathe")
	else:
		_show(f)

func _sleepy() -> bool:
	return sleepy_after > 0.0 and still_time >= sleepy_after

func _sheet() -> String:
	return "scout_" + scout_look if scout_look != "" and playing == "breathe" else playing

func _bob() -> float:
	return 1.0 + roundf(sin(_float * 2.75) * float_pixels / pixel_size)

func _show(f: int) -> void:
	if hframes != FRAMES or texture != SHEETS[_sheet()]:
		frame = 0
		texture = SHEETS[_sheet()]
		hframes = FRAMES
	frame = f
	offset = Vector2(0, _bob())

func _scale() -> Vector2:
	return global_transform.get_scale().abs()

func _in_front() -> void:
	if _behind:
		_behind = false
		z_index = _own_z

# --- the smears ---

# The first frame of the look he has now, as a picture that can be read.
func _picture() -> Image:
	var n := _sheet()
	if not _images.has(n):
		var img: Image = SHEETS[n].get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		_images[n] = img.get_region(Rect2i(0, 0, SIZE, SIZE))
	return _images[n]

func _put(img: Image, at: Vector2) -> void:
	if _smear == null or _smear.get_size() != Vector2(img.get_size()):
		_smear = ImageTexture.create_from_image(img)
	else:
		_smear.update(img)
	if texture != _smear:
		frame = 0
		hframes = 1
		texture = _smear
	offset = at

# He zips behind her to her other side. Every row of him has a tail of its own length.
func _show_turn() -> void:
	var face := -1.0 if flip_h else 1.0
	var head := _way * (1.0 - smoothstep(0.0, 1.0, _turn / TURN_GO))
	var tail := _way * (1.0 - smoothstep(0.0, 1.0, (_turn - TURN_LAG) / TURN_GO))
	var over := 2.0 * smoothstep(0.0, 1.0, (_turn - TURN_GO * 0.75) / (TURN_GO * 0.4))
	head.x -= signf(_way.x) * over
	var long := int(absf(head.x - tail.x) * 0.95 / 2.0) * 2          # even, so he stays on whole pixels
	var src := _picture()
	var img := Image.create(SIZE + long, SIZE, false, Image.FORMAT_RGBA8)
	var forward := signf(_way.x) != face                             # normally he looks where he flies
	img.blit_rect(src, Rect2i(0, 0, SIZE, SIZE), Vector2i(long if forward else 0, 0))
	if long >= 2:
		var used := src.get_used_rect()
		for y in range(used.position.y, used.end.y):
			var n := roundi(long * TURN_ROWS[mini(11, (y - used.position.y) * 12 / used.size.y)])
			var a := -1
			for x in SIZE:
				if src.get_pixel(x if forward else SIZE - 1 - x, y).a > 0.0:
					a = x
					break
			if a < 0 or n < 1:
				continue
			for x in n + 3:                                          # his back edge and a bit of his face, pulled long
				var from := a + mini(3, x * 4 / (n + 3))
				if from >= SIZE:
					continue
				var c := src.get_pixel(from if forward else SIZE - 1 - from, y)
				var to := long + a - n + x
				if c.a > 0.0 and to >= 0 and to < SIZE + long:
					img.set_pixel(to if forward else SIZE + long - 1 - to, y, c)
	var side := signf(_way.x)
	_put(img, Vector2(roundf(head.x) + side * long * 0.5, roundf(head.y) + _bob()))

# His whole face is pulled long and he gets a ragged tail above him. The faster she falls, the longer.
func _show_drop() -> void:
	var src := _picture()
	var used := src.get_used_rect()
	var h := used.size.y
	var rows: Array[int] = [0, 1, 2]
	var middle := h - 5 + roundi(_long * 0.62)
	for q in middle:
		rows.append(3 + mini(h - 6, q * (h - 5) / middle))
	rows.append_array([h - 2, h - 1])
	var img := Image.create(SIZE, SIZE + DROP_ROOM, false, Image.FORMAT_RGBA8)
	var bottom := used.end.y + DROP_ROOM
	var top := bottom - rows.size()
	var thin := _long > 7.0 and used.size.x >= 12
	var x0 := used.position.x
	var flick := int(_t * 25.0) % 2
	for x in used.size.x:
		var part: float = DROP_COLUMNS[mini(11, x * 12 / used.size.x)]
		if x < 1 or x >= used.size.x - 1 or (thin and (x == 1 or x == used.size.x - 2)):
			continue
		if _long > 4.0 and (x + flick) % 3 == 0:
			part *= 0.7
		var n := roundi((_long * 0.55 + 2.0) * part)
		for q in n + 1:
			var r := float(q) / maxi(1, n)
			var y := top + 4 - q
			if y >= 0:
				img.set_pixel(x0 + x, y, DROP_COLORS[0 if r < 0.5 else 1 if r < 0.75 else 2])
	for j in rows.size():
		if top + j < 0:
			continue
		for x in used.size.x:
			var from := x
			if thin:                                                 # a bit thinner: one plain column out on both sides
				from = x - 1 if x < 4 else x if x < used.size.x - 2 else x + 1
				if from < 0 or from >= used.size.x:
					continue
			var c := src.get_pixel(x0 + from, used.position.y + rows[j])
			if c.a > 0.0:
				img.set_pixel(x0 + x, top + j, c)
	_put(img, Vector2(0, _bob() - DROP_ROOM * 0.5 - roundf(minf(3.0, _long * 0.3))))
