extends Control
# Short notes at the top right, for example "+2  Spear Ore".
@export var font: Font
@export var hold := 2.5       # seconds before a note fades
@export var most := 5         # notes on screen at once

const RIGHT := 40.0           # gap to the right edge
const TOP := 32.0
const STEP := 64.0
const ICON := 48.0

var _rows: Array[Dictionary] = []

# Picking up more of the same item adds to its note instead of making a new one.
func add_pickup(title: String, icon: Texture2D, amount := 1) -> void:
	for r in _rows:
		if r.title == title and not r.leaving:
			r.amount += amount
			r.time = hold
			_write(r)
			_bump(r)
			return
	var staying := _rows.filter(func(r): return not r.leaving)
	if staying.size() >= most:
		_leave(staying[0])
	var n := Control.new()
	n.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(n)
	var i := TextureRect.new()
	i.texture = icon
	i.mouse_filter = MOUSE_FILTER_IGNORE
	n.add_child(i)
	var l := Label.new()
	l.auto_translate = false
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", 24)
	l.add_theme_color_override("font_color", Color("fff0cf"))
	l.add_theme_color_override("font_shadow_color", Color("100c0a"))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 3)
	n.add_child(l)
	var r := {title = title, amount = amount, time = hold, leaving = false, node = n, label = l}
	_rows.append(r)
	_write(r)
	n.position = Vector2(_x() + 24.0, TOP + STEP * (_rows.size() - 1))
	n.modulate.a = 0.0
	create_tween().tween_property(n, "modulate:a", 1.0, 0.15)

func _write(r: Dictionary) -> void:
	r.label.text = "+%d  %s" % [r.amount, r.title]
	r.label.size = r.label.get_minimum_size()
	r.label.position = Vector2(-24.0 - r.label.size.x, (ICON - r.label.size.y) / 2.0).round()

func _bump(r: Dictionary) -> void:
	r.label.modulate = Color("ffd45c")
	create_tween().tween_property(r.label, "modulate", Color.WHITE, 0.3)

func _leave(r: Dictionary) -> void:
	r.leaving = true
	var t := create_tween()
	t.tween_property(r.node, "modulate:a", 0.0, 0.3)
	t.tween_callback(func(): _rows.erase(r); r.node.queue_free())

func _x() -> float:
	return size.x - RIGHT - ICON

func _process(delta: float) -> void:
	for i in _rows.size():
		var r := _rows[i]
		var to := Vector2(_x(), TOP + STEP * i)
		r.node.position = r.node.position.lerp(to, minf(delta * 14.0, 1.0))
		if r.node.position.distance_to(to) < 1.0:
			r.node.position = to
		if not r.leaving:
			r.time -= delta
			if r.time <= 0.0:
				_leave(r)
