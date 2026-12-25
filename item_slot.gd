extends Panel

enum SlotType { INVENTORY, QUICKSLOT }

const ITEM_NAMES = {
	"herbElementalFire":  "Fire Herb",
	"herbElementalFrost": "Frost Herb",
	"herbElementalElec":  "Elec Herb",
	"herbAgility":        "Agility Herb",
	"herbHeal":           "Heal Herb",
	"herbPower":          "Power Herb",
	"ore":        "Ore",
	"ore1":       "Sword Ore",
	"ore2":       "Chain Ore",
	"ore3":       "Spear Ore",
	"ore4":       "Hammer Ore",
	"respecElana": "Elana's Respec Potion",
	"respecGlint": "Glint's Respec Potion",
	"note1": "Note #1",
}

const ITEM_COLORS = {
	"herb": Color(0.2, 0.7, 0.2),
	"herbElementalFire": Color(0.95, 0.35, 0.1),
	"herbElementalFrost": Color(0.4, 0.75, 0.95),
	"herbElementalElec": Color(0.95, 0.9, 0.15),
	"herbAgility": Color(0.2, 0.85, 0.85),
	"herbHeal": Color(0.15, 0.9, 0.4),
	"herbPower": Color(0.7, 0.2, 0.9),
	"ore": Color(0.55, 0.45, 0.25),
	"ore1": Color(0.85, 0.75, 0.3),
	"ore2": Color(0.8, 0.45, 0.15),
	"ore3": Color(0.35, 0.65, 0.9),
	"ore4": Color(0.7, 0.2, 0.2),
	"respecElana": Color(0.75, 0.3, 0.75),
	"respecGlint": Color(0.3, 0.75, 0.75),
	"note1": Color(0.85, 0.8, 0.65),
}

var slot_index: int = 0
var slot_type: SlotType = SlotType.INVENTORY

const UI = "res://assets/ui_assets/4x_ready_to_use/04_quickslots/"
const INVENTORY_SLOT_UI = "res://assets/inventory_roll_assets/slots/"

var _icon: ColorRect
var _count_label: Label
var _cooldown_overlay: ColorRect
var _quickslot_bg: TextureRect
var _quickslot_number: TextureRect
var _quickslot_selected: bool = false
var _inventory_bg: TextureRect

func _ready():
	if slot_type == SlotType.QUICKSLOT:
		# Real art background instead of the flat-color inventory look —
		# normal/hover/selected swapped in directly, no StyleBoxFlat at all.
		_quickslot_bg = TextureRect.new()
		_quickslot_bg.texture = load(UI + "slot_normal.png")
		_quickslot_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		_quickslot_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_quickslot_bg)
	else:
		# Same idea for the inventory roll's own pocket-slot art (normal/
		# hover swapped by hand) — sits over the pocket grid already baked
		# into the roll's background texture.
		_inventory_bg = TextureRect.new()
		_inventory_bg.texture = load(INVENTORY_SLOT_UI + "slot_normal.png")
		_inventory_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		_inventory_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_inventory_bg)

	# 48x48 icon with a 4px margin inside the 56x56 slot (both slot types
	# share that same native size — inventory_roll_assets/positions.txt:
	# "item icon 48x48, 4 px inside each slot").
	_icon = ColorRect.new()
	_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_icon.offset_left = 4
	_icon.offset_top = 4
	_icon.offset_right = -4
	_icon.offset_bottom = -4
	_icon.color = Color.TRANSPARENT
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_icon)

	_count_label = Label.new()
	_count_label.anchor_left = 0.0
	_count_label.anchor_right = 0.95
	_count_label.anchor_top = 0.55
	_count_label.anchor_bottom = 1.0
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_count_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_count_label.add_theme_font_size_override("font_size", 11)
	_count_label.add_theme_color_override("font_color", Color.WHITE)
	add_child(_count_label)

	if slot_type == SlotType.INVENTORY:
		mouse_entered.connect(_on_mouse_entered)
		mouse_exited.connect(_on_mouse_exited)
	else:
		gui_input.connect(_on_quickslot_gui_input)
		mouse_entered.connect(_on_quickslot_mouse_entered)
		mouse_exited.connect(_on_quickslot_mouse_exited)

		_quickslot_number = TextureRect.new()
		_quickslot_number.texture = load(UI + "numbers/number_%d.png" % ((slot_index + 1) % 10))
		_quickslot_number.set_anchors_preset(Control.PRESET_FULL_RECT)
		_quickslot_number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_quickslot_number)

		_cooldown_overlay = ColorRect.new()
		_cooldown_overlay.color = Color(0, 0, 0, 0.65)
		_cooldown_overlay.anchor_left = 0.0
		_cooldown_overlay.anchor_right = 1.0
		_cooldown_overlay.anchor_top = 1.0
		_cooldown_overlay.anchor_bottom = 1.0
		_cooldown_overlay.offset_bottom = 0
		_cooldown_overlay.offset_top = 0
		_cooldown_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cooldown_overlay.visible = false
		add_child(_cooldown_overlay)

	refresh()

# Click = use. Fires on release, so drag-to-rearrange (press + move,
# release swallowed by the drag system) never consumes the item.
func _on_quickslot_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		HUD.use_quickslot(slot_index)

func _on_mouse_entered() -> void:
	HUD.hovered_inventory_slot = slot_index
	_inventory_bg.texture = load(INVENTORY_SLOT_UI + "slot_hover.png")

func _on_mouse_exited() -> void:
	if HUD.hovered_inventory_slot == slot_index:
		HUD.hovered_inventory_slot = -1
	_inventory_bg.texture = load(INVENTORY_SLOT_UI + "slot_normal.png")

# Same shape as the inventory hover pair above, but for quickslots — lets
# HUD's number-key handler swap the hovered quickslot into whichever number
# gets pressed, instead of only supporting inventory-to-quickslot assignment.
func _on_quickslot_mouse_entered() -> void:
	HUD.hovered_quickslot_slot = slot_index
	_quickslot_bg.texture = load(UI + "slot_hover.png")

func _on_quickslot_mouse_exited() -> void:
	if HUD.hovered_quickslot_slot == slot_index:
		HUD.hovered_quickslot_slot = -1
	_quickslot_bg.texture = load(UI + ("slot_selected.png" if _quickslot_selected else "slot_normal.png"))

func set_cooldown_ratio(ratio: float) -> void:
	if _cooldown_overlay == null:
		return
	ratio = clamp(ratio, 0.0, 1.0)
	if ratio <= 0.0:
		_cooldown_overlay.visible = false
	else:
		_cooldown_overlay.visible = true
		_cooldown_overlay.offset_top = -size.y * ratio

func set_selected(selected: bool) -> void:
	if slot_type == SlotType.QUICKSLOT:
		_quickslot_selected = selected
		_quickslot_bg.texture = load(UI + ("slot_selected.png" if selected else "slot_normal.png"))
		_quickslot_number.texture = load(UI + "numbers/number_%d%s.png" % [(slot_index + 1) % 10, "_selected" if selected else ""])
	else:
		_inventory_bg.texture = load(INVENTORY_SLOT_UI + ("slot_selected.png" if selected else "slot_normal.png"))

func refresh() -> void:
	var data = _get_slot_data()
	if data["item"] == "":
		_icon.color = Color.TRANSPARENT
		_count_label.text = ""
		tooltip_text = ""
	else:
		_icon.color = ITEM_COLORS.get(data["item"], Color(0.5, 0.5, 0.5))
		_count_label.text = str(data["count"])
		# Full description on hover — falls back to the short name (then the
		# raw item id) for anything not in HUD's ITEM_DESCRIPTIONS yet.
		tooltip_text = HUD.ITEM_DESCRIPTIONS.get(data["item"], ITEM_NAMES.get(data["item"], data["item"]))

func _get_slot_data() -> Dictionary:
	if slot_type == SlotType.INVENTORY:
		return GameData.inventory_slots[slot_index]
	return GameData.quickslot_slots[slot_index]

func _set_slot_data(data: Dictionary) -> void:
	if slot_type == SlotType.INVENTORY:
		GameData.inventory_slots[slot_index] = data
	else:
		GameData.quickslot_slots[slot_index] = data

func _get_drag_data(_at_position) -> Variant:
	var data = _get_slot_data()
	if data["item"] == "":
		return null
	var preview = ColorRect.new()
	preview.size = Vector2(36, 36)
	preview.color = ITEM_COLORS.get(data["item"], Color(0.5, 0.5, 0.5))
	set_drag_preview(preview)
	return {"item": data["item"], "count": data["count"], "from_slot": slot_index, "from_type": slot_type}

func _can_drop_data(_at_position, data) -> bool:
	return data is Dictionary and data.has("item")

func _drop_data(_at_position, data) -> void:
	if data["from_type"] == slot_type and data["from_slot"] == slot_index:
		return

	var target = _get_slot_data().duplicate()
	var source_slots = GameData.inventory_slots if data["from_type"] == SlotType.INVENTORY else GameData.quickslot_slots
	var source = source_slots[data["from_slot"]].duplicate()

	if target["item"] == "":
		_set_slot_data(source)
		source_slots[data["from_slot"]] = {"item": "", "count": 0}
	elif target["item"] == source["item"] and target["count"] < GameData.MAX_STACK:
		var space = GameData.MAX_STACK - target["count"]
		var to_move = min(source["count"], space)
		target["count"] += to_move
		_set_slot_data(target)
		var remaining = source["count"] - to_move
		if remaining == 0:
			source_slots[data["from_slot"]] = {"item": "", "count": 0}
		else:
			source_slots[data["from_slot"]]["count"] = remaining
	else:
		_set_slot_data(source)
		source_slots[data["from_slot"]] = target

	HUD.refresh_slots()
