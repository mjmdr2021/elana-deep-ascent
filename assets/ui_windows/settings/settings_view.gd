extends Control
# Only the look of the settings window. Your own code does the real work and saves the settings.
signal window_mode_picked(fullscreen: bool)
signal resolution_picked(index: int)
signal master_volume_changed(value: float)  # 0.0 to 1.0
signal sfx_volume_changed(value: float)  # 0.0 to 1.0
signal change_keys_pressed
signal back_pressed  # BACK and the X

const DIR := "res://assets/ui_windows/settings/"
const TEXT := Color("fff6e4")
const TEXT_LIT := Color("f7d25c")
const TEXT_OFF := Color("8a817a")

var _fullscreen := false
var _names: Array = []
var _picked := 0
var _plain := {}

func _ready() -> void:
	$WindowedButton.pressed.connect(func(): window_mode_picked.emit(false))
	$FullscreenButton.pressed.connect(func(): window_mode_picked.emit(true))
	$ResolutionButton.pressed.connect(_toggle_list)
	$ChangeKeysButton.pressed.connect(func(): change_keys_pressed.emit())
	$BackButton.pressed.connect(func(): back_pressed.emit())
	$CloseButton.pressed.connect(func(): back_pressed.emit())
	$ListCatcher.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: close_list())
	$MasterSlider.value_changed.connect(func(v): _show_volumes(); master_volume_changed.emit(v))
	$SfxSlider.value_changed.connect(func(v): _show_volumes(); sfx_volume_changed.emit(v))
	for b: TextureButton in [$WindowedButton, $FullscreenButton, $ResolutionButton, $ChangeKeysButton, $BackButton]:
		_plain[b] = b.texture_normal
		b.focus_entered.connect(_refresh)
		b.focus_exited.connect(_refresh)
		b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus())
	for s: HSlider in [$MasterSlider, $SfxSlider]:
		s.mouse_entered.connect(s.grab_focus)
	set_resolutions(["1920×1080"], 0)
	set_fullscreen(false)

# Call this each time the window opens, so keyboard and gamepad work.
func focus_first() -> void:
	($FullscreenButton if _fullscreen else $WindowedButton).grab_focus()

func set_fullscreen(on: bool) -> void:
	_fullscreen = on
	_refresh()

# names are shown as they are, for example "1920×1080". Does not send a signal.
func set_resolutions(names: Array, picked: int) -> void:
	_names = names
	_picked = picked
	$ResolutionText.text = str(names[picked]) if picked >= 0 and picked < names.size() else ""

func set_resolution_enabled(on: bool) -> void:
	$ResolutionButton.disabled = not on
	$ResolutionText.add_theme_color_override("font_color", TEXT if on else TEXT_OFF)

func set_change_keys_enabled(on: bool) -> void:
	$ChangeKeysButton.disabled = not on
	$ChangeKeysButton.focus_mode = Control.FOCUS_ALL if on else Control.FOCUS_NONE
	$LabelChangeKeys.add_theme_color_override("font_color", TEXT if on else TEXT_OFF)

# 0.0 to 1.0. Does not send a signal.
func set_volumes(master: float, sfx: float) -> void:
	$MasterSlider.set_value_no_signal(master)
	$SfxSlider.set_value_no_signal(sfx)
	_show_volumes()

func is_list_open() -> bool:
	return $ResolutionList.visible

func close_list() -> void:
	if $ResolutionList.visible:
		$ResolutionList.hide()
		$ListCatcher.hide()
		$ResolutionButton.grab_focus()

# Esc closes the open list first, and only then the window.
func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and is_list_open() and event.is_action_pressed("ui_cancel"):
		close_list()
		get_viewport().set_input_as_handled()

func _toggle_list() -> void:
	if is_list_open():
		close_list()
		return
	var rows := $ResolutionList/Rows
	for r in rows.get_children():
		rows.remove_child(r)
		r.queue_free()
	for i in _names.size():
		rows.add_child(_row(i))
	$ResolutionList.size = Vector2($ResolutionButton.size.x, 0)
	$ListCatcher.show()
	$ResolutionList.show()
	# The list loops, so focus cannot slip out behind it.
	var n := rows.get_child_count()
	for i in n:
		var r: Control = rows.get_child(i)
		r.focus_neighbor_top = r.get_path_to(rows.get_child((i - 1 + n) % n))
		r.focus_neighbor_bottom = r.get_path_to(rows.get_child((i + 1) % n))
		r.focus_neighbor_left = NodePath(".")
		r.focus_neighbor_right = NodePath(".")
		r.focus_next = r.focus_neighbor_bottom
		r.focus_previous = r.focus_neighbor_top
	if n > 0:
		rows.get_child(clampi(_picked, 0, n - 1)).grab_focus()

func _row(i: int) -> Button:
	var b := Button.new()
	b.text = str(_names[i])
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 48)
	b.add_theme_font_override("font", $ResolutionText.get_theme_font("font"))
	b.add_theme_font_size_override("font_size", 40)
	var c := TEXT_LIT if i == _picked else TEXT
	for k in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, c)
	for k in ["normal", "hover", "pressed", "focus"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color("1c1918")
		s.anti_aliasing = false
		s.content_margin_left = 16
		s.content_margin_top = 0
		s.content_margin_bottom = 8
		if k == "focus":
			s.draw_center = false
			s.set_border_width_all(4)
			s.border_color = Color("e0a326")
		b.add_theme_stylebox_override(k, s)
	b.mouse_entered.connect(b.grab_focus)
	b.pressed.connect(func():
		set_resolutions(_names, i)
		close_list()
		resolution_picked.emit(i))
	return b

func _show_volumes() -> void:
	$MasterValue.text = "%d%%" % roundi($MasterSlider.value * 100)
	$SfxValue.text = "%d%%" % roundi($SfxSlider.value * 100)

func _refresh() -> void:
	for b: TextureButton in _plain:
		if b == $WindowedButton or b == $FullscreenButton:
			var on: bool = (b == $FullscreenButton) == _fullscreen
			b.texture_normal = load(DIR + ("mode_selected" if on else "mode_normal") + ".png")
			b.texture_hover = load(DIR + ("mode_selected_hover" if on else "mode_hover") + ".png")
			if b.has_focus():
				b.texture_normal = b.texture_hover
		else:
			b.texture_normal = b.texture_hover if b.has_focus() else _plain[b]
