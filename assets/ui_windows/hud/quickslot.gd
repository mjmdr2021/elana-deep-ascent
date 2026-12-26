extends Control
# One quickslot: slot, item, key and count, always drawn in that order.
const DIR := "res://assets/ui_windows/hud/"

func set_key(text: String) -> void:
	$KeyLabel.text = text

# Pass null for an empty slot. The count shows from 2 up.
func set_item(icon: Texture2D, count := 0) -> void:
	$Icon.texture = icon
	$Count.text = str(count) if icon != null and count > 1 else ""

func set_selected(on: bool) -> void:
	$Slot.texture = load(DIR + ("slot_selected.png" if on else "slot_normal.png"))
	$Key.texture = load(DIR + ("key_selected.png" if on else "key.png"))
