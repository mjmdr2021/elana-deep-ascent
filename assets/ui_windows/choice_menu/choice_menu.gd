extends Control
# The choice menu above an NPC, for example Talk / Trade / Cancel.
#   menu.open("MOLEMAN", [["talk", tr("Talk")], ["trade", tr("Trade")], ["cancel", tr("Cancel")]], "brown")
#   menu.point_at(screen_position)      # just above his head
#   menu.chosen.connect(...)            # gives back "talk", "trade" or "cancel"
# Arrow keys / W and S / controller, Enter and the mouse all work. Esc chooses "cancel".

signal chosen(id: String)

const DIR := "res://assets/ui_windows/choice_menu/"
const PX := 4                            # one art pixel
const ROW := Vector2(304, 60)            # smallest row. It grows with long words
const STEP := 64
const SIDE := 24
const TOP := 44
const BOTTOM := 28
const TEXT_X := 92
const TAIL_REACH := 24
const EDGE := 16                         # smallest gap to the edge of the screen
const DARK := Color("2a170b")
const LIGHT := Color("fff2d2")

@export var bottom_limit := 896.0        # the HUD starts here on a 1920x1080 screen
@export var up_action := &"ui_up"
@export var down_action := &"ui_down"
@export var accept_action := &"ui_accept"
@export var cancel_action := &"ui_cancel"

@onready var _font: Font = $NameTag/Name.get_theme_font("font")

var selected := 0
var _ids: Array[String] = []
var _rows: Array[Control] = []
var _box := Vector2(352, 264)
var _target := Vector2.ZERO
var _time := 0.0
var _opened := -1                        # the key that opened the menu must not choose in the same frame

func _ready() -> void:
	visible = false

# choices: [[id, text], ...]. The picture is icon_<id>.png, and a choice without one just has no picture.
# tag: blue cyan brown green red violet ochre gray, like in the dialogue box
func open(speaker: String, choices: Array, tag := "brown") -> void:
	for r in _rows:
		r.queue_free()
	_rows.clear()
	_ids.clear()
	var wide := ROW.x
	for c in choices:
		wide = maxf(wide, _up(TEXT_X + _wide(c[1]) + 24.0))
	var name_wide := _wide(speaker)
	wide = maxf(wide, _up(name_wide + 44.0))
	for i in choices.size():
		_rows.append(_make_row(i, choices[i][0], choices[i][1], wide))
		_ids.append(choices[i][0])
	_box = Vector2(wide + SIDE * 2, TOP + STEP * choices.size() + BOTTOM)
	$Box.size = _box
	$NameTag.visible = speaker != ""
	$NameTag.texture = load(DIR + "name_%s.png" % tag)
	$NameTag/Name.text = speaker
	$NameTag/Name.size.x = name_wide
	$NameTag.size.x = _up(name_wide + 44.0)
	$NameTag.position = Vector2(roundf((_box.x - $NameTag.size.x) / 2 / PX) * PX, -28)
	visible = true
	_opened = Engine.get_process_frames()
	select(0)
	_place()

func close() -> void:
	visible = false

# Call it every frame if he or the camera moves
func point_at(screen_position: Vector2) -> void:
	_target = screen_position
	_place()

func select(i: int) -> void:
	selected = posmod(i, _rows.size())
	for n in _rows.size():
		var on := n == selected
		_rows[n].get_node("Plank").visible = on
		var t: Label = _rows[n].get_node("Text")
		t.add_theme_color_override("font_color", LIGHT if on else DARK)
		t.add_theme_color_override("font_shadow_color", Color(DARK, 1.0 if on else 0.0))
	_move_pointer()

func _choose(i: int) -> void:
	close()
	chosen.emit(_ids[i])

func _unhandled_input(event: InputEvent) -> void:
	if not visible or _rows.is_empty() or Engine.get_process_frames() == _opened:
		return
	if event.is_action_pressed(up_action, true) or _key(event, KEY_W):
		select(selected - 1)
	elif event.is_action_pressed(down_action, true) or _key(event, KEY_S):
		select(selected + 1)
	elif event.is_action_pressed(accept_action):
		_choose(selected)
	elif event.is_action_pressed(cancel_action) and "cancel" in _ids:
		_choose(_ids.find("cancel"))
	else:
		return
	get_viewport().set_input_as_handled()

func _key(event: InputEvent, key: Key) -> bool:
	return event is InputEventKey and event.pressed and event.physical_keycode == key

func _process(delta: float) -> void:
	if visible:
		_time += delta
		_move_pointer()

func _move_pointer() -> void:
	$Pointer.position = Vector2(-24 - (PX if fmod(_time, 0.8) > 0.4 else 0), TOP + STEP * selected + 16)

func _make_row(i: int, id: String, text: String, wide: float) -> Control:
	var row := Control.new()
	row.position = Vector2(SIDE, TOP + STEP * i)
	row.size = Vector2(wide, ROW.y)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.mouse_entered.connect(func() -> void: select(i))
	row.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			row.accept_event()
			_choose(i))
	var plank := NinePatchRect.new()
	plank.name = "Plank"
	plank.texture = load(DIR + "row_selected.png")
	plank.size = row.size
	plank.patch_margin_left = 16
	plank.patch_margin_right = 16
	plank.patch_margin_top = 16
	plank.patch_margin_bottom = 16
	plank.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE
	plank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(plank)
	if ResourceLoader.exists(DIR + "icon_%s.png" % id):
		var icon := TextureRect.new()
		icon.texture = load(DIR + "icon_%s.png" % id)
		icon.position = Vector2(24, 8)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
	var t := Label.new()
	t.name = "Text"
	t.text = text.to_upper()
	t.position = Vector2(TEXT_X, 8)
	t.size = Vector2(wide - TEXT_X, 40)
	t.add_theme_font_override("font", _font)
	t.add_theme_font_size_override("font_size", 40)
	t.add_theme_constant_override("shadow_offset_x", 0)
	t.add_theme_constant_override("shadow_offset_y", PX)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(t)
	add_child(row)
	return row

func _place() -> void:
	var screen := get_viewport_rect().size
	var bottom := minf(bottom_limit, screen.y) - EDGE
	var p := Vector2(_target.x - _box.x / 2, _target.y - _box.y - TAIL_REACH)
	p.x = clampf(p.x, EDGE + 24.0, maxf(EDGE + 24.0, screen.x - _box.x - EDGE))
	p.y = clampf(p.y, EDGE + 28.0, maxf(EDGE + 28.0, bottom - _box.y - TAIL_REACH))
	position = (p / PX).round() * PX
	var x := clampf(_target.x - position.x - 24.0, 32.0, _box.x - 80.0)      # the tail keeps pointing at him
	$Tail.position = Vector2(roundf(x / PX) * PX, _box.y - 12.0)

func _wide(text: String) -> float:
	return _font.get_string_size(text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x

func _up(v: float) -> float:
	return ceilf(v / PX) * PX
