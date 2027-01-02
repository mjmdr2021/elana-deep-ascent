class_name AntEggArt
extends Sprite2D
# Only the look of one egg. The node's position is the middle of the egg's foot, on the floor.
# The game's egg script keeps its timer, HP and checks, and calls:
#   land()   grow(part)   hatch()   break_egg()

signal born(where: Vector2)              # the egg bursts now: make the ant here. Comes once, and only after hatch()
signal gone                              # the empty shell has faded away. The egg can be freed

const DIR := "res://assets/ant_queen/"
const CELL := Vector2(64, 56)
const FLOOR := 52.0
const SIZES: Array[Vector2] = [Vector2(12, 10), Vector2(14, 14), Vector2(17, 18), Vector2(20, 23), Vector2(23, 27), Vector2(26, 31)]
const SWELL := 0.08                      # seconds for each of the 4 pictures of a growth step
const BEAT := 0.15                       # seconds for each of the 4 pictures of the quiet beating
const HATCH: Array[float] = [0.075, 0.075, 0.075, 0.075, 0.075, 0.055, 0.055, 0.07, 0.08, 0.09, 0.11, 0.13, 0.4]
const BORN_FRAME := 6                    # of hatch, counted from 0
const BROKEN: Array[float] = [0.05, 0.055, 0.065, 0.08, 0.1, 0.4]

@export_range(0.0, 10.0, 0.1) var shell_stays := 2.0      # seconds the empty shell lies there before it fades

var step := 0                            # 0 small to 5 fully grown
var over := false                        # it is broken, or the ant is out
var _now := "fly"                        # fly, grow, hatch, broken, rest
var _i := 0
var _t := 0.0
var _grow: Texture2D
var _hatch: Texture2D
var _broken: Texture2D

func _ready() -> void:
	centered = false
	offset = Vector2(-CELL.x / 2.0, -FLOOR)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_grow = load(DIR + "egg_grow.png")
	_hatch = load(DIR + "egg_hatch.png")
	_broken = load(DIR + "egg_broken.png")
	_sheet(_grow, 8, 6)
	frame = 4                            # the small egg, the way it flies out of her

# How big the egg is right now, for the hitbox
func size() -> Vector2:
	return SIZES[step]

# It touches the floor
func land() -> void:
	if _now == "fly":
		_start_grow()

# part = how much of the hatch time is over, 0 to 1. Call it every frame. The egg never shrinks
func grow(part: float) -> void:
	if over or _now != "grow":
		return
	var s := clampi(int(part * 6.0), 0, 5)
	if s > step:
		step = s
		_start_grow()

# The time is over: it shakes, bursts, and born comes after about 0.4 seconds
func hatch() -> void:
	if over or _now != "grow":
		return
	step = 5
	_now = "hatch"
	_i = 0
	_t = HATCH[0]
	_sheet(_hatch, 7, 2)
	frame = 0

# It was destroyed. No ant. Also works while it shakes, until the moment it bursts
func break_egg() -> void:
	if over:
		return
	over = true
	_now = "broken"
	_i = 0
	_t = BROKEN[0]
	_sheet(_broken, 6, 6)
	frame = step * 6
	_splash(6 + step, 0.78 + 0.07 * step)

func _start_grow() -> void:
	_now = "grow"
	_i = 0
	_t = SWELL
	frame = step * 8

func _sheet(t: Texture2D, h: int, v: int) -> void:
	frame = 0
	texture = t
	hframes = h
	vframes = v

func _splash(drops: int, power: float) -> void:
	var goo := AntEggGoo.new()
	add_child(goo)
	goo.splash(SIZES[step], drops, power)

func _process(delta: float) -> void:
	if _now == "fly" or _now == "done":
		return
	_t -= delta
	while _t <= 0.0:
		_i += 1
		match _now:
			"grow":
				if _i >= 8:
					_i = 4
				frame = step * 8 + _i
				_t += SWELL if _i < 4 else BEAT
			"hatch":
				if _i == HATCH.size():
					_rest()
					return
				frame = _i
				_t += HATCH[_i]
				if _i == BORN_FRAME:
					over = true
					_splash(9, 0.95)
					born.emit(to_global(Vector2(0, -10)))
			"broken":
				if _i == BROKEN.size():
					_rest()
					return
				frame = step * 6 + _i
				_t += BROKEN[_i]
			_:
				return

func _rest() -> void:
	_now = "done"
	var w := create_tween()
	w.tween_interval(shell_stays)
	w.tween_property(self, "modulate:a", 0.0, 0.5)
	w.tween_callback(func(): gone.emit())
