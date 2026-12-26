extends Control
# Only the look of the character window. Your own code calls these with real values.
signal close_pressed

@export_dir var folder: String

func _ready() -> void:
	$CloseButton.pressed.connect(func(): close_pressed.emit())

# stat is one of: max_hp attack_dmg magic_dmg speed attack_speed hp_regen defense
# dodge_chance elemental_resist hazard_resist crit_chance crit_damage
func set_stat(stat: String, value: String) -> void:
	get_node("Value_" + stat).text = value

func set_xp(xp: int, needed: int) -> void:
	$XpAmount.text = "%d / %d" % [xp, needed]
	$XpFill.size.x = snappedf(clampf(float(xp) / maxi(needed, 1), 0.0, 1.0) * 300.0, 4.0)

# row is 1 to 7
func set_buff(row: int, id: String, title: String, effect: String, found: bool) -> void:
	var s := "found" if found else "not_found"
	get_node("BuffRow%d" % row).texture = load(folder.path_join("buff_row_%s.png" % s))
	get_node("BuffIcon%d" % row).texture = load(folder.path_join("buff_%s_%s.png" % [id, s]))
	var n: Label = get_node("BuffName%d" % row)
	n.text = title if found else "???"
	n.add_theme_color_override("font_color", Color("dcebf7") if found else Color("86a3c2"))
	var e: Label = get_node("BuffEffect%d" % row)
	e.text = effect if found else "Not found yet"
	e.add_theme_color_override("font_color", Color("b9d3ea") if found else Color("6d88a8"))
