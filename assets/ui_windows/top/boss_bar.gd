extends Control
# Boss HP bar. The pale part shows what the last hits took, then it shrinks.
const WIDTH := 832.0
const PX := 4.0

var _max := 1.0
var _hp := 1.0
var _lost := 1.0        # 0 to 1
var _wait := 0.0
var _tween: Tween

func _ready() -> void:
	hide()

func show_boss(boss: String, hp: float, max_hp: float) -> void:
	$Bar/BossName.text = boss
	_max = maxf(max_hp, 1.0)
	_hp = clampf(hp, 0.0, _max)
	_lost = _hp / _max
	_draw_bar()
	_fade(1.0, 0.4)

func set_hp(hp: float) -> void:
	hp = clampf(hp, 0.0, _max)
	if hp < _hp:
		_wait = 0.4
	_hp = hp
	_lost = maxf(_lost, _hp / _max)
	_draw_bar()

func hide_boss() -> void:
	_fade(0.0, 0.8)

func _process(delta: float) -> void:
	if not visible:
		return
	_wait -= delta
	var part := _hp / _max
	if _wait <= 0.0 and _lost > part:
		_lost = maxf(part, _lost - delta * 0.5)
		_draw_bar()

func _draw_bar() -> void:
	# Any HP above 0 shows at least a sliver.
	var w := 0.0 if _hp <= 0.0 else maxf(roundf(_hp / _max * WIDTH / PX) * PX, PX)
	$Bar/Fill.size.x = w
	$Bar/Fill.visible = w > 0.0
	$Bar/Tip.visible = w > 0.0
	$Bar/Tip.position.x = $Bar/Fill.position.x + w - PX
	var l := roundf(_lost * WIDTH / PX) * PX
	$Bar/Lost.size.x = l
	$Bar/Lost.visible = l > w

func _fade(to: float, time: float) -> void:
	if _tween:
		_tween.kill()
	if to > 0.0:
		if not visible:
			modulate.a = 0.0
		show()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", to, time)
	if to == 0.0:
		_tween.tween_callback(hide)
