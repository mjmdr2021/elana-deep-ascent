extends Control

const ItemSlotScript = preload("res://item_slot.gd")

const STOCK_ITEMS = [
	"herbElementalFire", "herbElementalFrost", "herbElementalElec",
	"herbAgility", "herbHeal", "herbPower",
	"ore1", "ore2", "ore3", "ore4",
	"respecElana", "respecGlint",
]

const TRADE_RATE: int = 3
const RESPEC_ORE_COST: int = 5
const RESPEC_HERB_COST: int = 5
const STOCK_LIMIT: int = 10

@onready var _view: Control = $TradeView

var _moleman: Node = null
var _wanted_items: Dictionary = {}   # item_id -> count, staged in "get"
var _offered_items: Dictionary = {}  # item_id -> count, reserved from player inventory, staged in "give"

# index -> item_id for whatever's currently shown in "bag"/"stash" — trade_view.gd's
# item_pressed/item_hovered only know list+index, so these map back to a real item.
# "get"/"give" don't need their own since _wanted_items/_offered_items.keys() already
# gives that order and nothing mutates between a refresh and the next click/hover.
var _bag_ids: Array = []
var _stash_ids: Array = []

func _ready() -> void:
	_view.item_pressed.connect(_on_item_pressed)
	_view.item_hovered.connect(_on_item_hovered)
	_view.trade_pressed.connect(_on_trade_pressed)
	_view.close_pressed.connect(func(): get_parent().queue_free())
	add_to_group("moleman_trade_ui")

func open(moleman: Node) -> void:
	_moleman = moleman
	_wanted_items.clear()
	_offered_items.clear()
	_refresh_all()
	_view.focus_first()

func _refresh_all() -> void:
	_refresh_stash()
	_refresh_bag()
	_refresh_staging("get", _wanted_items)
	_refresh_staging("give", _offered_items)
	_update_needs()

func _refresh_stash() -> void:
	_stash_ids.clear()
	var items: Array = []
	for item_id in STOCK_ITEMS:
		var remaining = _remaining_stock(item_id) - _wanted_items.get(item_id, 0)
		if remaining <= 0:
			continue
		_stash_ids.append(item_id)
		items.append({"icon": _icon_for(item_id), "count": remaining})
	_view.set_items("stash", items)

func _refresh_bag() -> void:
	_bag_ids.clear()
	var items: Array = []
	var seen: Dictionary = {}
	for slot in GameData.inventory_slots:
		if slot["item"] == "":
			continue
		seen[slot["item"]] = seen.get(slot["item"], 0) + slot["count"]
	for slot in GameData.quickslot_slots:
		if slot["item"] == "":
			continue
		seen[slot["item"]] = seen.get(slot["item"], 0) + slot["count"]
	for item_id in seen.keys():
		var avail = _available_count(item_id)
		if avail <= 0:
			continue
		_bag_ids.append(item_id)
		items.append({"icon": _icon_for(item_id), "count": avail})
	_view.set_items("bag", items)

func _refresh_staging(list: String, items_dict: Dictionary) -> void:
	var items: Array = []
	for item_id in items_dict.keys():
		items.append({"icon": _icon_for(item_id), "count": items_dict[item_id]})
	_view.set_items(list, items)

func _icon_for(item_id: String) -> Texture2D:
	if ItemSlotScript.ITEM_ICONS.has(item_id):
		return load(ItemSlotScript.ITEM_ICONS[item_id])
	return ItemSlotScript._flat_color_texture(ItemSlotScript.ITEM_COLORS.get(item_id, Color(0.5, 0.5, 0.5)))

func _on_item_pressed(list: String, index: int, mouse_button: int) -> void:
	if mouse_button != MOUSE_BUTTON_LEFT:
		return
	match list:
		"stash":
			if index < _stash_ids.size():
				_on_stock_item_clicked(_stash_ids[index])
		"bag":
			if index < _bag_ids.size():
				_on_player_item_clicked(_bag_ids[index])
		"get":
			var keys = _wanted_items.keys()
			if index < keys.size():
				_wanted_items[keys[index]] -= 1
				if _wanted_items[keys[index]] <= 0:
					_wanted_items.erase(keys[index])
				_refresh_all()
		"give":
			var keys = _offered_items.keys()
			if index < keys.size():
				_offered_items[keys[index]] -= 1
				if _offered_items[keys[index]] <= 0:
					_offered_items.erase(keys[index])
				_refresh_all()

# Hover note under the bag/stash art: item name, and how many she has (bag)
# or the price (stash) — using the real price from the project.
func _on_item_hovered(list: String, index: int) -> void:
	if list == "bag":
		if index == -1 or index >= _bag_ids.size():
			_view.set_note("bag", "", "")
			return
		var item_id = _bag_ids[index]
		_view.set_note("bag", ItemSlotScript.ITEM_NAMES.get(item_id, item_id), "Have: %d" % _available_count(item_id))
	elif list == "stash":
		if index == -1 or index >= _stash_ids.size():
			_view.set_note("stash", "", "")
			return
		var item_id = _stash_ids[index]
		_view.set_note("stash", ItemSlotScript.ITEM_NAMES.get(item_id, item_id), _price_text(item_id))

func _price_text(item_id: String) -> String:
	if GameData.RESPEC_REGISTRY.has(item_id):
		return "%d Ore, %d Herb" % [RESPEC_ORE_COST, RESPEC_HERB_COST]
	if GameData.HERB_REGISTRY.has(item_id):
		return "%d Ore" % TRADE_RATE
	if GameData.ORE_REGISTRY.has(item_id):
		return "%d Herb" % TRADE_RATE
	return ""

# Player's real inventory count minus whatever's currently staged in "give"
func _available_count(item_id: String) -> int:
	return _count_of(item_id) - _offered_items.get(item_id, 0)

# "respec" is its own category — those two items don't belong to either
# registry, and cost differently (both ore AND herb, not one or the other).
func _category_of(item_id: String) -> String:
	if GameData.RESPEC_REGISTRY.has(item_id):
		return "respec"
	if GameData.HERB_REGISTRY.has(item_id):
		return "herb"
	if GameData.ORE_REGISTRY.has(item_id):
		return "ore"
	return ""

func _on_stock_item_clicked(item_id: String) -> void:
	var already_wanted = _wanted_items.get(item_id, 0)
	if already_wanted >= _remaining_stock(item_id):
		return
	_wanted_items[item_id] = already_wanted + 1
	_refresh_all()

func _on_player_item_clicked(item_id: String) -> void:
	if not _is_valid_offer_item(item_id):
		return
	if _available_count(item_id) <= 0:
		return
	var cat = _category_of(item_id)
	var needed = _needed_ore() if cat == "ore" else _needed_herb()
	var have = _offered_count_of_category(cat)
	if have >= needed:
		return
	_offered_items[item_id] = _offered_items.get(item_id, 0) + 1
	_refresh_all()

# Only accept an item as payment if the "get" box currently needs that category —
# stops staging herbs when nothing wanted actually costs herbs, and vice versa.
func _is_valid_offer_item(item_id: String) -> bool:
	var cat = _category_of(item_id)
	if cat == "herb":
		return _needed_herb() > 0
	if cat == "ore":
		return _needed_ore() > 0
	return false

# Moleman's stock is finite and doesn't replenish — Respec Potions cap at 1
# (already tracked via mark_removed), regular herbs/ores cap at STOCK_LIMIT.
func _remaining_stock(item_id: String) -> int:
	if GameData.RESPEC_REGISTRY.has(item_id):
		return 0 if _is_respec_sold(item_id) else 1
	var scene_path = _moleman.get_tree().current_scene.scene_file_path
	var purchased = GameData.get_purchased_count(scene_path, _shop_key(item_id))
	return STOCK_LIMIT - purchased

# Ores cost herbs, herbs cost ores, respec potions cost both — summed across
# everything currently staged in "get", however mixed it is.
func _needed_ore() -> int:
	var total = 0
	for item_id in _wanted_items.keys():
		match _category_of(item_id):
			"herb": total += _wanted_items[item_id] * TRADE_RATE
			"respec": total += _wanted_items[item_id] * RESPEC_ORE_COST
	return total

func _needed_herb() -> int:
	var total = 0
	for item_id in _wanted_items.keys():
		match _category_of(item_id):
			"ore": total += _wanted_items[item_id] * TRADE_RATE
			"respec": total += _wanted_items[item_id] * RESPEC_HERB_COST
	return total

func _count_of(item_id: String) -> int:
	var total = 0
	for slot in GameData.inventory_slots:
		if slot["item"] == item_id:
			total += slot["count"]
	for slot in GameData.quickslot_slots:
		if slot["item"] == item_id:
			total += slot["count"]
	return total

func _total_wanted() -> int:
	var total = 0
	for c in _wanted_items.values():
		total += c
	return total

func _offered_count_of_category(category: String) -> int:
	var total = 0
	for item_id in _offered_items.keys():
		if _category_of(item_id) == category:
			total += _offered_items[item_id]
	return total

func _update_needs() -> void:
	if _total_wanted() == 0:
		_view.set_needs([])
		_view.set_trade_enabled(false)
		return
	var ore_needed = _needed_ore()
	var herb_needed = _needed_herb()
	var ore_have = _offered_count_of_category("ore")
	var herb_have = _offered_count_of_category("herb")
	var rows: Array = []
	if herb_needed > 0:
		rows.append({"name": "HERBS", "have": herb_have, "need": herb_needed})
	if ore_needed > 0:
		rows.append({"name": "ORES", "kind": "ores", "have": ore_have, "need": ore_needed})
	_view.set_needs(rows)
	# Exact match required — over-offering blocks the trade the same as under-offering
	_view.set_trade_enabled(ore_have == ore_needed and herb_have == herb_needed)

func _on_trade_pressed() -> void:
	if _total_wanted() == 0:
		return
	if _offered_count_of_category("ore") != _needed_ore() or _offered_count_of_category("herb") != _needed_herb():
		return
	for item_id in _offered_items.keys():
		_deduct_item(item_id, _offered_items[item_id])
	var scene_path = _moleman.get_tree().current_scene.scene_file_path
	for item_id in _wanted_items.keys():
		for i in _wanted_items[item_id]:
			GameData.add_item(item_id)
		if GameData.RESPEC_REGISTRY.has(item_id):
			GameData.mark_removed(scene_path, _shop_key(item_id))
		else:
			GameData.add_purchased_count(scene_path, _shop_key(item_id), _wanted_items[item_id])
	_wanted_items.clear()
	_offered_items.clear()
	_refresh_all()
	HUD.refresh_slots()

func _deduct_item(item_id: String, amount: int) -> void:
	var remaining = amount
	for slot in GameData.inventory_slots:
		if remaining <= 0:
			break
		if slot["item"] == item_id:
			var take = min(slot["count"], remaining)
			slot["count"] -= take
			remaining -= take
			if slot["count"] <= 0:
				slot["item"] = ""
				slot["count"] = 0
	for slot in GameData.quickslot_slots:
		if remaining <= 0:
			break
		if slot["item"] == item_id:
			var take = min(slot["count"], remaining)
			slot["count"] -= take
			remaining -= take
			if slot["count"] <= 0:
				slot["item"] = ""
				slot["count"] = 0

# Unique key per Moleman-instance-per-item, for both the respec sold-out flag
# and the regular stock purchase counter.
func _shop_key(item_id: String) -> String:
	return _moleman.name + "::" + item_id

func _is_respec_sold(item_id: String) -> bool:
	if _moleman == null:
		return false
	return GameData.is_removed(_moleman.get_tree().current_scene.scene_file_path, _shop_key(item_id))
