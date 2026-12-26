extends Control
# Only the look of the system tips. Your own code decides which tip to show and when.
#   show_hint("Press {air_dash} while in air to air dash")
# A word in { } becomes a key. If it is an input action, it shows the key the player has set for it.
# Any other word is shown as it is, for example {SHIFT}.

const PX := 4             # one art pixel
const MAX_LINE := 900.0   # longer tips wrap
const SIDE := 72.0        # space for the eyes
const TOP := 20.0
const LINE := 64.0
const KEY_HIGH := 56.0
const KEY_GAP := 10.0
const TEXT_SIZE := 24
const KEY_SIZE := 40
const KEY_IMAGE := preload("res://assets/ui_windows/system_hint/key.png")

@export var text_font: Font
@export var key_font: Font
@export var top_margin := 64.0  # distance from the top of the screen

var _size := Vector2(600, 100)
var _last := ""
var _tween: Tween

func _ready() -> void:
	get_viewport().size_changed.connect(_place)

func show_hint(text: String) -> void:
	_last = text
	_build(text)
	_place()
	show()
	_fade(1.0)

func hide_hint() -> void:
	if visible:
		_fade(0.0)

# Call this after the player changes a key while a tip is open.
func refresh() -> void:
	if visible and _last != "":
		_build(_last)
		_place()

func _fade(to: float) -> void:
	if _tween:
		_tween.kill()
	if to > 0.0 and not is_equal_approx(modulate.a, 1.0) or to == 0.0:
		_tween = create_tween()
		_tween.tween_property(self, "modulate:a", to, 0.15)
		if to == 0.0:
			_tween.tween_callback(hide)

func _place() -> void:
	var x := (get_viewport_rect().size.x - _size.x) / 2.0
	position = Vector2(roundf(x / PX) * PX, top_margin)

func _build(text: String) -> void:
	for c in $Words.get_children():
		$Words.remove_child(c)
		c.queue_free()
	# 1. Cut the tip into lines of words and keys.
	var space := text_font.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x
	var lines: Array = [[]]
	var widths: Array = [0.0]
	for item in _split(text):
		var line: Array = lines[-1]
		var is_key: bool = item[0]
		var w := _key_width(item[1]) if is_key else _text_width(item[1])
		var gap := 0.0
		if not line.is_empty() and not item[2]:
			gap = KEY_GAP if is_key or line[-1][0] else space
		elif not line.is_empty() and line[-1][0] != is_key:
			gap = 4.0
		if not line.is_empty() and widths[-1] + gap + w > MAX_LINE and not item[2]:
			lines.append([])
			widths.append(0.0)
			line = lines[-1]
			gap = 0.0
		if not line.is_empty() and not is_key and not line[-1][0]:
			line[-1][1] += ("" if item[2] else " ") + item[1]
			widths[-1] = line[-1][2] + _text_width(line[-1][1])
		else:
			line.append([is_key, item[1], widths[-1] + gap])
			widths[-1] += gap + w
	# 2. Size the stone, then put everything on it.
	var wide: float = ceilf((widths.max() + SIDE * 2.0) / (PX * 2)) * PX * 2
	_size = Vector2(wide, 100.0 + LINE * (lines.size() - 1))
	$Stone.size = _size
	var eye_y := roundf((_size.y / 2.0 - 10.0) / PX) * PX
	$EyeLeft.position = Vector2(16, eye_y)
	$EyeRight.position = Vector2(_size.x - 48, eye_y)
	for i in lines.size():
		var left: float = (_size.x - widths[i]) / 2.0
		for item in lines[i]:
			var at := Vector2(left + item[2], TOP + LINE * i)
			if item[0]:
				_add_key(item[1], at)
			else:
				_add_text(item[1], at)

# Gives [is_key, text, sticks_to_the_one_before]
func _split(text: String) -> Array:
	var out: Array = []
	var re := RegEx.create_from_string("\\{([^}]+)\\}|[^\\s{]+")
	for m in re.search_all(text):
		var stick := m.get_start() > 0 and not text[m.get_start() - 1] in [" ", "\n", "\t"]
		if m.get_string(1) != "":
			out.append([true, _key_name(m.get_string(1)), stick])
		else:
			out.append([false, m.get_string(), stick])
	return out

func _key_name(id: String) -> String:
	if not InputMap.has_action(id):
		return id.to_upper()
	for e in InputMap.action_get_events(id):
		if e is InputEventKey:
			var code: Key = e.keycode
			if code == KEY_NONE:
				code = DisplayServer.keyboard_get_keycode_from_physical(e.physical_keycode)
			return OS.get_keycode_string(code).to_upper()
		if e is InputEventMouseButton:
			match e.button_index:
				MOUSE_BUTTON_LEFT:
					return "LEFT CLICK"
				MOUSE_BUTTON_RIGHT:
					return "RIGHT CLICK"
				MOUSE_BUTTON_MIDDLE:
					return "MIDDLE CLICK"
	return id.to_upper()

func _text_width(t: String) -> float:
	return text_font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x

func _key_width(t: String) -> float:
	return maxf(ceilf((key_font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, KEY_SIZE).x + 32.0) / PX) * PX, 56.0)

func _add_text(t: String, at: Vector2) -> void:
	var l := Label.new()
	l.text = t
	l.auto_translate = false
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", text_font)
	l.add_theme_font_size_override("font_size", TEXT_SIZE)
	l.add_theme_color_override("font_color", Color("fff6e4"))
	l.add_theme_color_override("font_shadow_color", Color("141110"))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 3)
	$Words.add_child(l)
	l.position = (at + Vector2(0, (KEY_HIGH - l.get_minimum_size().y) / 2.0)).round()

func _add_key(t: String, at: Vector2) -> void:
	var k := NinePatchRect.new()
	k.texture = KEY_IMAGE
	k.mouse_filter = MOUSE_FILTER_IGNORE
	k.patch_margin_left = 16
	k.patch_margin_right = 16
	k.patch_margin_top = 24
	k.patch_margin_bottom = 24
	k.size = Vector2(_key_width(t), KEY_HIGH)
	k.position = Vector2(roundf(at.x / PX) * PX, at.y)
	$Words.add_child(k)
	var l := Label.new()
	l.text = t
	l.auto_translate = false
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", key_font)
	l.add_theme_font_size_override("font_size", KEY_SIZE)
	l.add_theme_color_override("font_color", Color("2e1a0c"))
	k.add_child(l)
	var w := key_font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, KEY_SIZE).x - 4.0
	l.position = Vector2(roundf((k.size.x - w) / 2.0 / PX) * PX, 0)
