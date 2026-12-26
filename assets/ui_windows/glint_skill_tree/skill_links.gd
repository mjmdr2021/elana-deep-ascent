extends Control
# Draws the lines between skills. Positions are in art pixels (4 screen pixels each).
# state per skill: 0 locked, 1 can learn, 2 learned. A line takes the state of the skill it leads to.
const PX := 4
const DARK := Color("14100c")
const COLORS := {
	"WEAPON": [Color("cc9c5c"), Color("94642c")],
	"HERB": [Color("94a878"), Color("62784a")],
	"TRUNK": [Color("8fb2c4"), Color("557a90")],
	"ROOT": [Color("8fb2c4"), Color("557a90")],
}
const CAN_LEARN := [Color("8a6a3c"), Color("5e4422")]
const LOCKED := [Color("5a534b"), Color("423d37")]
# [from, to, branch, points]
const LINKS := [
	["g_lethal_striker", "g_overcharge", "WEAPON", [[175, 86], [214, 86]]],
	["g_lethal_striker", "g_executioner", "WEAPON", [[175, 86], [175, 132]]],
	["g_weapon_mastery", "g_lethal_striker", "WEAPON", [[136, 86], [175, 86]]],
	["g_weapon_mastery", "g_prime_form", "WEAPON", [[136, 86], [136, 119], [150, 119], [150, 132]]],
	["g_herb_integration", "g_lifesteal", "HERB", [[343, 79], [343, 99], [378, 99], [378, 112]]],
	["g_herb_integration", "g_phantom", "HERB", [[343, 79], [343, 99], [413, 99], [413, 112]]],
	["g_herb_elemental", "g_slow", "HERB", [[294, 112], [294, 133], [266, 133], [266, 146]]],
	["g_herb_elemental", "g_chain", "HERB", [[294, 112], [294, 133], [322, 133], [322, 146]]],
	["g_ore_mastery", "g_quick_feed", "ROOT", [[240, 40], [211, 40]]],
	["g_ore_mastery", "g_weapon_damage", "TRUNK", [[240, 40], [240, 52], [58, 52], [58, 86]]],
	["g_ore_mastery", "g_herb_integration", "TRUNK", [[240, 40], [240, 52], [343, 52], [343, 79]]],
	["g_weapon_damage", "g_crit_chance", "WEAPON", [[58, 86], [97, 86]]],
	["g_crit_chance", "g_weapon_mastery", "WEAPON", [[97, 86], [136, 86]]],
	["g_crit_chance", "g_crit_damage", "WEAPON", [[97, 86], [97, 132]]],
	["g_herb_integration", "g_toxic", "HERB", [[343, 79], [343, 112]]],
	["g_herb_elemental", "g_burn", "HERB", [[294, 112], [294, 146]]],
	["g_weapon_mastery", "g_combo_strike", "WEAPON", [[136, 86], [136, 119], [122, 119], [122, 132]]],
	["g_herb_integration", "g_herb_elemental", "HERB", [[343, 79], [343, 99], [294, 99], [294, 112]]],
	]
var state := {"g_quick_feed": 2, "g_ore_mastery": 2, "g_weapon_damage": 2, "g_crit_chance": 2, "g_weapon_mastery": 2, "g_lethal_striker": 1, "g_overcharge": 0, "g_crit_damage": 2, "g_combo_strike": 2, "g_prime_form": 1, "g_executioner": 0, "g_herb_integration": 2, "g_herb_elemental": 2, "g_toxic": 2, "g_lifesteal": 1, "g_phantom": 1, "g_slow": 1, "g_burn": 2, "g_chain": 1}

func _r(x: int, y: int, w: int, h: int, c: Color) -> void:
	draw_rect(Rect2(x * PX, y * PX, w * PX, h * PX), c)

func _draw() -> void:
	for s in [0, 1, 2]:
		for l in LINKS:
			if state.get(l[1], 0) == s:
				_line(l[3], COLORS[l[2]] if s == 2 or l[2] == "TRUNK" else (CAN_LEARN if s == 1 else LOCKED))

func _line(p: Array, c: Array) -> void:
	for pass_i in 2:
		for i in p.size() - 1:
			var u0: int = min(p[i][0], p[i + 1][0])
			var u1: int = max(p[i][0], p[i + 1][0])
			var v0: int = min(p[i][1], p[i + 1][1])
			var v1: int = max(p[i][1], p[i + 1][1])
			if v0 == v1:
				if pass_i == 0:
					_r(u0, v0 - 1, u1 - u0 + 2, 4, DARK)
				else:
					_r(u0, v0, u1 - u0 + 2, 1, c[0])
					_r(u0, v0 + 1, u1 - u0 + 2, 1, c[1])
					for q in range(u0, u1 + 1):
						if q % 4 == 0:
							_r(q, v0, 1, 1, c[1])
			else:
				if pass_i == 0:
					_r(u0 - 1, v0, 4, v1 - v0 + 2, DARK)
				else:
					_r(u0, v0, 1, v1 - v0 + 2, c[0])
					_r(u0 + 1, v0, 1, v1 - v0 + 2, c[1])
					for q in range(v0, v1 + 1):
						if q % 4 == 0:
							_r(u0, q, 1, 1, c[1])
