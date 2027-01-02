extends Control
# One bar in the "what he wants" strip. Orange while something is missing, green when it is enough.
const BACK := Color("170d07")
const EMPTY := Color("3a2616")
const MISSING := [Color("ffd0a0"), Color("ff9a5c"), Color("c0602c")]     # top edge, middle, bottom edge
const ENOUGH := [Color("d8f5a4"), Color("9ad65a"), Color("5c9434")]
const WIDTH := 48                  # inside of the bar, in art pixels
const MAX_BLOCKS := 12             # more than this = one smooth bar

var have := 0
var need := 1

func set_values(new_have: int, new_need: int) -> void:
	have = new_have
	need = maxi(new_need, 1)
	queue_redraw()

func _px(x: int, y: int, w: int, h: int, c: Color) -> void:
	draw_rect(Rect2(x * 4, y * 4, w * 4, h * 4), c)

func _draw() -> void:
	var c: Array = ENOUGH if have >= need else MISSING
	_px(0, 0, WIDTH + 2, 7, BACK)
	_px(1, 1, WIDTH, 5, EMPTY)
	var fill := roundi(WIDTH * clampf(float(have) / need, 0.0, 1.0))
	if fill > 0:
		_px(1, 1, fill, 5, c[1])
		_px(1, 1, fill, 1, c[0])
		_px(1, 5, fill, 1, c[2])
	if need <= MAX_BLOCKS:
		for i in range(1, need):
			_px(roundi(WIDTH * float(i) / need), 1, 1, 5, BACK)
