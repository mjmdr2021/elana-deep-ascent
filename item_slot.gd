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

const ITEM_ICONS = {
	"herbHeal": "res://assets/ui_windows/item_icons/icon_heal_herb.png",
	"herbPower": "res://assets/ui_windows/item_icons/icon_power_shroom.png",
	"herbAgility": "res://assets/ui_windows/item_icons/icon_agility_puffball.png",
	"herbElementalFire": "res://assets/ui_windows/item_icons/icon_fire_bloom.png",
	"herbElementalFrost": "res://assets/ui_windows/item_icons/icon_frost_fruits.png",
	"herbElementalElec": "res://assets/ui_windows/item_icons/icon_elec_coral.png",
	"ore1": "res://assets/ui_windows/item_icons/icon_sword_ore.png",
	"ore2": "res://assets/ui_windows/item_icons/icon_chain_claw_ore.png",
	"ore3": "res://assets/ui_windows/item_icons/icon_spear_ore.png",
	"ore4": "res://assets/ui_windows/item_icons/icon_warhammer_ore.png",
	"respecElana": "res://assets/ui_windows/item_icons/icon_elana_respec.png",
	"respecGlint": "res://assets/ui_windows/item_icons/icon_glint_respec.png",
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

const INVENTORY_SLOT_UI = "res://assets/ui_windows/inventory/"
const QUICKSLOT_UI = "res://assets/ui_windows/hud/"

var _icon: ColorRect
var _icon_tex: TextureRect
var _count_label: Label
var _cooldown_overlay: ColorRect
var _quickslot_view: Control
var _quickslot_selected: bool = false
var _inventory_bg: TextureRect

# First-ore-pickup tutorial highlight (HUD.start_first_ore_tutorial()) — a
# pulsing blue particle border around this slot while it waits for the
# player to feed the ore to Glint. Plain CPUParticles2D strips along the
# slot's 4 edges (Control children accept Node2D CanvasItems fine), pulsed
# via a looping Tween on the shared wrapper's modulate alpha rather than
# per-particle, since CPUParticles2D has no amount_ratio to animate.
const ORE_HIGHLIGHT_COLOR := Color(0.45, 0.75, 1.0)

# Additive blend so the sparkles actually glow against the slot's dark
# background instead of just looking like flat blue dots.
static var _glow_material: CanvasItemMaterial

var _ore_highlight_root: Node2D
var _ore_highlight_tween: Tween

func add_ore_highlight() -> void:
	if _ore_highlight_root != null:
		return
	if _glow_material == null:
		_glow_material = CanvasItemMaterial.new()
		_glow_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_ore_highlight_root = Node2D.new()
	_ore_highlight_root.z_index = 5
	add_child(_ore_highlight_root)
	# Bands straddle each edge (extending a few px outside the slot too) so
	# the glow reads as a thick ring framing the whole slot, not a thin line
	# traced on top of it.
	var edges := [
		[Vector2(28, 0), Vector2(64, 20)],   # top
		[Vector2(28, 56), Vector2(64, 20)],  # bottom
		[Vector2(0, 28), Vector2(20, 64)],   # left
		[Vector2(56, 28), Vector2(20, 64)],  # right
	]
	for edge in edges:
		var p := CPUParticles2D.new()
		p.position = edge[0]
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = edge[1] * 0.5
		p.amount = 28
		p.lifetime = 1.1
		p.preprocess = 1.1
		p.spread = 180.0
		p.gravity = Vector2.ZERO
		p.initial_velocity_min = 8.0
		p.initial_velocity_max = 24.0
		p.scale_amount_min = 3.0
		p.scale_amount_max = 5.5
		p.color = ORE_HIGHLIGHT_COLOR
		p.material = _glow_material
		_ore_highlight_root.add_child(p)
	_ore_highlight_tween = create_tween().set_loops()
	_ore_highlight_tween.tween_property(_ore_highlight_root, "modulate:a", 1.0, 0.5)
	_ore_highlight_tween.tween_property(_ore_highlight_root, "modulate:a", 0.35, 0.5)

func remove_ore_highlight() -> void:
	if _ore_highlight_tween != null:
		_ore_highlight_tween.kill()
		_ore_highlight_tween = null
	if _ore_highlight_root != null:
		_ore_highlight_root.queue_free()
		_ore_highlight_root = null

# Flat-color fallback for quickslot items with no real icon art (e.g. respec
# potions) — quickslot.tscn's set_item() only takes a texture, no color-rect
# option like the inventory slot's own _icon fallback below, so this bakes
# ITEM_COLORS into a tiny generated texture instead of leaving the slot blank.
static var _flat_color_tex_cache: Dictionary = {}

static func _flat_color_texture(color: Color) -> ImageTexture:
	if not _flat_color_tex_cache.has(color):
		var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
		img.fill(color)
		_flat_color_tex_cache[color] = ImageTexture.create_from_image(img)
	return _flat_color_tex_cache[color]

func _ready():
	if slot_type == SlotType.QUICKSLOT:
		# quickslot.tscn draws slot/icon/key/count itself, in the right
		# order — this node just feeds it data and keeps handling the mouse,
		# same as before. mouse_filter=IGNORE so every click/hover still
		# reaches this Panel's own gui_input/mouse_entered/mouse_exited
		# (connected below), not the instanced scene.
		_quickslot_view = preload("res://assets/ui_windows/hud/quickslot.tscn").instantiate()
		_quickslot_view.set_anchors_preset(Control.PRESET_FULL_RECT)
		_quickslot_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_quickslot_view)
		_quickslot_view.set_key(str((slot_index + 1) % 10))

		gui_input.connect(_on_quickslot_gui_input)
		mouse_entered.connect(_on_quickslot_mouse_entered)
		mouse_exited.connect(_on_quickslot_mouse_exited)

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
	else:
		# Same idea for the inventory window's own slot-border art — this
		# pack only has hover/selected borders (no "normal" art), so the
		# idle state is just no border at all, over the pocket grid baked
		# into the window's own background texture.
		_inventory_bg = TextureRect.new()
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

		_icon_tex = TextureRect.new()
		_icon_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		_icon_tex.offset_left = 4
		_icon_tex.offset_top = 4
		_icon_tex.offset_right = -4
		_icon_tex.offset_bottom = -4
		_icon_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_icon_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_icon_tex.visible = false
		add_child(_icon_tex)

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

		mouse_entered.connect(_on_mouse_entered)
		mouse_exited.connect(_on_mouse_exited)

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
	_inventory_bg.texture = null

# Same shape as the inventory hover pair above, but for quickslots — lets
# HUD's number-key handler swap the hovered quickslot into whichever number
# gets pressed, instead of only supporting inventory-to-quickslot assignment.
# quickslot.tscn only exposes set_selected() (normal vs selected) — no hover
# state of its own — so hover is handled here by reaching into its Slot
# TextureRect directly, same as before, then restored via set_selected() on
# exit so normal/selected stays in sync with what we're tracking.
func _on_quickslot_mouse_entered() -> void:
	HUD.hovered_quickslot_slot = slot_index
	_quickslot_view.get_node("Slot").texture = load(QUICKSLOT_UI + "slot_hover.png")

func _on_quickslot_mouse_exited() -> void:
	if HUD.hovered_quickslot_slot == slot_index:
		HUD.hovered_quickslot_slot = -1
	_quickslot_view.set_selected(_quickslot_selected)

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
		_quickslot_view.set_selected(selected)
	else:
		_inventory_bg.texture = load(INVENTORY_SLOT_UI + "slot_selected.png") if selected else null

func refresh() -> void:
	var data = _get_slot_data()
	var item_id: String = data["item"]

	if slot_type == SlotType.QUICKSLOT:
		if item_id == "":
			tooltip_text = ""
			_quickslot_view.set_item(null)
			return
		tooltip_text = HUD.ITEM_DESCRIPTIONS.get(item_id, ITEM_NAMES.get(item_id, item_id))
		var tex: Texture2D
		if ITEM_ICONS.has(item_id):
			var path: String = ITEM_ICONS[item_id]
			tex = load(path.replace(".png", "_empty.png") if data["count"] <= 0 else path)
		else:
			tex = _flat_color_texture(ITEM_COLORS.get(item_id, Color(0.5, 0.5, 0.5)))
		_quickslot_view.set_item(tex, data["count"])
		return

	if item_id == "":
		_icon.visible = true
		_icon.color = Color.TRANSPARENT
		_icon_tex.visible = false
		_count_label.text = ""
		tooltip_text = ""
		return

	# Full description on hover — falls back to the short name (then the raw
	# item id) for anything not in HUD's ITEM_DESCRIPTIONS yet.
	tooltip_text = HUD.ITEM_DESCRIPTIONS.get(item_id, ITEM_NAMES.get(item_id, item_id))
	_count_label.text = str(data["count"]) if data["count"] > 1 else ""

	if ITEM_ICONS.has(item_id):
		_icon.visible = false
		_icon_tex.visible = true
		var path: String = ITEM_ICONS[item_id]
		_icon_tex.texture = load(path.replace(".png", "_empty.png") if data["count"] <= 0 else path)
	else:
		_icon.visible = true
		_icon_tex.visible = false
		_icon.color = ITEM_COLORS.get(item_id, Color(0.5, 0.5, 0.5))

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
