class_name DeathScreen
extends CanvasLayer
# The death screen: dark background, title, one hint, and the line that says how to go on.
#   death_screen.open()      when Elana died      death_screen.close()     after the respawn
# It does not read any key. The game keeps its own code for that. ready_for_key is true when the line at the bottom is shown.

@export var title_font: Font                    # shared/cave_pixel.tres
@export var text_font: Font                     # shared/NotoSans-SemiBold.ttf
@export_range(0.5, 1.0) var darkness := 0.82    # how much of the game is covered

# Translation keys. The English text is in the README. Only hints that are true in the game.
@export var hints: Array[String] = ["DEATH_HINT_GLINT_HP", "DEATH_HINT_SKILL_POINTS"]

const RED := Color("c8242c")
const GOLD := Color("d8a84a")
const LINE := Color("6b4a33")

var ready_for_key := false
var _t := -1.0
var _bag: Array[String] = []
var _last := ""

@onready var _root: Control = $Root
@onready var _title: Label = $Root/Title
@onready var _label: Label = $Root/HintLabel
@onready var _hint: Label = $Root/Hint
@onready var _key: Label = $Root/Key

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for l in [_title]:
		l.add_theme_font_override("font", title_font)
	for l in [_label, _hint, _key]:
		l.add_theme_font_override("font", text_font)
	$Root/Lines.draw.connect(_draw_lines)
	hide()

func open() -> void:
	_title.text = tr("DEATH_TITLE")
	_label.text = tr("DEATH_HINT")
	_key.text = tr("DEATH_CONTINUE")
	_hint.text = tr(_next_hint())
	ready_for_key = false
	_t = 0.0
	show()
	_show()

func close() -> void:
	_t = -1.0
	hide()

# Every hint comes once before one comes again, and never the same twice in a row.
func _next_hint() -> String:
	if _bag.is_empty():
		_bag = hints.duplicate()
		_bag.shuffle()
		if _bag.size() > 1 and _bag.back() == _last:
			_bag.push_front(_bag.pop_back())
	_last = _bag.pop_back() if not _bag.is_empty() else ""
	return _last

func _process(delta: float) -> void:
	if _t >= 0.0:
		_t += delta
		_show()

func _show() -> void:
	$Root/Dark.color = Color(0.02, 0.012, 0.012, darkness * smoothstep(0.0, 0.7, _t))
	var a := smoothstep(0.35, 0.95, _t)
	_title.modulate.a = a
	_title.position.y = 330.0 + roundf((1.0 - a) * 4.0) * 8.0
	$Root/Lines.modulate.a = smoothstep(0.8, 1.2, _t)
	$Root/Lines.queue_redraw()
	var b := smoothstep(1.0, 1.5, _t)
	_label.modulate.a = b
	_hint.modulate.a = b
	ready_for_key = _t > 1.6
	_key.modulate.a = 0.0 if not ready_for_key else 0.65 + 0.3 * (0.5 + 0.5 * cos((_t - 1.6) * 3.2))

# A thin line to both sides of a small stone, in 4 px steps like the rest of the UI.
func _draw_lines() -> void:
	var l: Control = $Root/Lines
	var w := roundf(300.0 * smoothstep(0.8, 1.4, _t) / 4.0) * 4.0
	l.draw_rect(Rect2(-28 - w, -2, w, 4), LINE)
	l.draw_rect(Rect2(28, -2, w, 4), LINE)
	for i in range(-3, 4):
		var h := (4 - absi(i)) * 4.0
		l.draw_rect(Rect2(i * 4.0 - 2.0, -h + 2.0, 4, h * 2.0 - 4.0), RED if absi(i) < 2 else Color("7c151b"))
