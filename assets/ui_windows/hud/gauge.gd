extends Control
# The herb or ore box on the right side of the bar.
const DIR := "res://assets/ui_windows/hud/"
const ICONS := "res://assets/ui_windows/item_icons/"

# id is one of: heal_herb power_shroom agility_puffball fire_bloom frost_fruits elec_coral
# sword_ore chain_claw_ore spear_ore warhammer_ore. An empty id shows an empty box.
# level is 0.0 to 1.0.
func show_item(id: String, level := 0.0, amount := "") -> void:
	var has := id != ""
	$Icon.visible = has
	$Clip.visible = has and level > 0.0
	$Amount.text = amount if has else ""
	if not has:
		return
	$Icon.texture = load(ICONS + "icon_%s%s.png" % [id, "" if level > 0.0 else "_empty"])
	$Clip/Fill.texture = load(DIR + "fill_%s.png" % id)
	$Clip/Top.texture = load(DIR + "fill_top_%s.png" % id)
	var high := clampf(ceilf(level * 20.0), 0.0, 20.0) * 4.0
	$Clip/Fill.position.y = 80.0 - high
	$Clip/Top.position.y = 80.0 - high
