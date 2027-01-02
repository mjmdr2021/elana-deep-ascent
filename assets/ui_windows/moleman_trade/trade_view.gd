extends Control
# Only the look of Moleman's trade window. Your own code decides what can be traded and moves the items.
# list is "bag", "stash", "get" or "give". index is the place in the Array you gave to that list.
signal item_pressed(list: String, index: int, mouse_button: int)
signal item_hovered(list: String, index: int)      # index is -1 when nothing is under the mouse
signal trade_pressed
signal close_pressed

const DIR := "res://assets/ui_windows/moleman_trade/"
const FONT := preload("res://assets/ui_windows/shared/miner_label.tres")
const HOVER := preload("res://assets/ui_windows/moleman_trade/slot_hover.png")
const TEXT := Color("fff6e4")
const TEXT_OFF := Color("8a817a")
const EDGE := Color("140c08")
const ENOUGH := Color("9ad65a")
const MISSING := Color("ff9a5c")

@onready var _grids := {"bag": $BagSlots, "stash": $StashSlots, "get": $GetSlots, "give": $GiveSlots}
@onready var _row_y := [$Need1.position.y, $Need2.position.y]
var _size := {"bag": 25, "stash": 25, "get": 16, "give": 16}

func _ready() -> void:
	for list: String in _grids:
		for i: int in _size[list]:
			_grids[list].add_child(_make_slot(list, i))
	$TradeButton.pressed.connect(func(): trade_pressed.emit())
	$CloseButton.pressed.connect(func(): close_pressed.emit())
	set_note("bag", "", "")
	set_note("stash", "", "")
	set_needs([])
	set_trade_enabled(false)

# items: Array of {"icon": Texture2D, "count": int}
func set_items(list: String, items: Array) -> void:
	if items.size() > _size[list]:
		push_warning("Moleman trade: %d items do not fit in %s" % [items.size() - _size[list], list])
	for i: int in _size[list]:
		var slot: Control = _grids[list].get_child(i)
		var filled := i < items.size()
		slot.get_node("Icon").texture = items[i].icon if filled else null
		slot.get_node("Count").text = str(items[i].count) if filled else ""
		slot.set_meta("filled", filled)
		slot.focus_mode = Control.FOCUS_ALL if filled else Control.FOCUS_NONE
		slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if filled else Control.CURSOR_ARROW
		if not filled:
			slot.get_node("Hover").hide()

# What he wants. One or two rows of {"name": String, "have": int, "need": int, "icon": Texture2D}
# Without "icon", the row called HERBS or ORES uses its own small icon. Give an item's icon when he wants that one item.
func set_needs(rows: Array) -> void:
	for i in 2:
		var row: Control = get_node("Need%d" % (i + 1))
		row.visible = i < rows.size()
		if not row.visible:
			continue
		var r: Dictionary = rows[i]
		row.position.y = _row_y[i] if rows.size() > 1 else _row_y[0] + 20
		var title: Label = row.get_node("Name")
		title.text = r.name
		var fits := FONT.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x <= 100.0
		row.get_node("Bar").visible = fits      # a long name takes the place of the bar
		title.size.x = 96.0 if fits else 320.0
		row.get_node("Count").text = "%d / %d" % [r.have, r.need]
		row.get_node("Count").add_theme_color_override("font_color", ENOUGH if r.have >= r.need else MISSING)
		row.get_node("Bar").set_values(r.have, r.need)
		var icon: Texture2D = r.get("icon")
		if icon == null:
			icon = load(DIR + ("need_ores.png" if r.get("kind", "") == "ores" else "need_herbs.png"))
		var pic: TextureRect = row.get_node("Icon")
		pic.texture = icon
		pic.stretch_mode = TextureRect.STRETCH_SCALE
		var small := icon.get_width() <= 28
		pic.size = Vector2(28, 28) if small else Vector2(24, 24)
		pic.position = Vector2(16, 0) if small else Vector2(20, 0)

func set_trade_enabled(on: bool) -> void:
	$TradeButton.disabled = not on
	$TradeButton.focus_mode = Control.FOCUS_ALL if on else Control.FOCUS_NONE
	$LabelTrade.add_theme_color_override("font_color", TEXT if on else TEXT_OFF)

# The paper note under a bag. list is "bag" or "stash".
func set_note(list: String, title: String, text: String) -> void:
	var n := "Bag" if list == "bag" else "Stash"
	get_node(n + "NoteName").text = title
	get_node(n + "NoteText").text = text

# Call this each time the window opens, so keyboard and gamepad work.
func focus_first() -> void:
	for list: String in ["stash", "bag"]:
		if _grids[list].get_child(0).get_meta("filled", false):
			_grids[list].get_child(0).grab_focus()
			return

func _make_slot(list: String, i: int) -> Control:
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(56, 56)
	slot.name = "Slot%d" % (i + 1)
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.position = Vector2(4, 4)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(icon)
	var hover := TextureRect.new()
	hover.name = "Hover"
	hover.texture = HOVER
	hover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hover.hide()
	slot.add_child(hover)
	var count := Label.new()
	count.name = "Count"
	count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	count.position = Vector2(-20, 20)
	count.size = Vector2(80, 40)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count.add_theme_font_override("font", FONT)
	count.add_theme_font_size_override("font_size", 40)
	count.add_theme_color_override("font_color", TEXT)
	count.add_theme_color_override("font_outline_color", EDGE)
	count.add_theme_constant_override("outline_size", 8)
	slot.add_child(count)
	slot.mouse_entered.connect(_point_at.bind(slot, list, i, true))
	slot.mouse_exited.connect(_point_at.bind(slot, list, i, false))
	slot.focus_entered.connect(_point_at.bind(slot, list, i, true))
	slot.focus_exited.connect(_point_at.bind(slot, list, i, false))
	slot.gui_input.connect(_on_slot_input.bind(slot, list, i))
	return slot

func _point_at(slot: Control, list: String, i: int, on: bool) -> void:
	if not slot.get_meta("filled", false):
		return
	slot.get_node("Hover").visible = on
	item_hovered.emit(list, i if on else -1)

func _on_slot_input(event: InputEvent, slot: Control, list: String, i: int) -> void:
	if not slot.get_meta("filled", false):
		return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		slot.accept_event()
		item_pressed.emit(list, i, event.button_index)
	elif event.is_action_pressed("ui_accept"):
		slot.accept_event()
		item_pressed.emit(list, i, MOUSE_BUTTON_LEFT)
