extends Control
# Draws the lines between skills. Positions are in art pixels (4 screen pixels each).
# state per skill: 0 locked, 1 can learn, 2 learned. A line takes the state of the skill it leads to.
const PX := 4
const DARK := Color("14100c")
const COLORS := {
	"LIFE": [Color("94a878"), Color("62784a")],
	"AGILE": [Color("8fb2c4"), Color("557a90")],
	"ELEMENTAL": [Color("a594bc"), Color("6f5c92")],
	"POWER": [Color("c98a78"), Color("935046")],
	"TRUNK": [Color("94a878"), Color("62784a")],
	"ROOT": [Color("94a878"), Color("62784a")],
}
const CAN_LEARN := [Color("8a6a3c"), Color("5e4422")]
const LOCKED := [Color("5a534b"), Color("423d37")]
# [from, to, branch, points]
const LINKS := [
	["fortitude", "elem_resist", "LIFE", [[54, 129], [82, 129]]],
	["fortitude", "life_barrier_skill", "LIFE", [[54, 129], [54, 154]]],
	["luminosity_plus", "scouting_distance", "AGILE", [[178, 129], [206, 129]]],
	["casting_speed", "double_cast", "ELEMENTAL", [[246, 103], [246, 129]]],
	["freeze", "shield_wall_skill", "ELEMENTAL", [[274, 129], [274, 154]]],
	["chain_lightning", "storm_skill", "ELEMENTAL", [[330, 129], [330, 154]]],
	["bloodlust", "blood_fury_skill", "POWER", [[370, 129], [370, 154]]],
	["fortitude", "bulwark", "LIFE", [[54, 129], [54, 142], [110, 142], [110, 129]]],
	["herb_heal_plus", "fortitude", "LIFE", [[54, 103], [54, 129]]],
	["attack_speed_node", "flash_stun_skill", "AGILE", [[178, 103], [206, 103]]],
	["phantom_blur", "dodge_roll_skill", "AGILE", [[150, 129], [150, 154]]],
	["ice_potency", "freeze", "ELEMENTAL", [[274, 103], [274, 129]]],
	["burn", "fire_blast_skill", "ELEMENTAL", [[302, 129], [302, 154]]],
	["lightning_potency", "chain_lightning", "ELEMENTAL", [[330, 103], [330, 129]]],
	["power_potency", "anger_strikes", "POWER", [[370, 77], [398, 77]]],
	["penetration", "berserker", "POWER", [[370, 103], [398, 103]]],
	["penetration", "bloodlust", "POWER", [[370, 103], [370, 129]]],
	["herb_heal_plus", "last_stand", "LIFE", [[54, 103], [54, 116], [110, 116], [110, 103]]],
	["power_potency", "shockwave", "POWER", [[370, 77], [370, 90], [426, 90], [426, 77]]],
	["penetration", "executioner", "POWER", [[370, 103], [370, 116], [426, 116], [426, 103]]],
	["agility_herb_speed", "luminosity_plus", "AGILE", [[150, 103], [150, 116], [178, 116], [178, 129]]],
	["phantom_blur", "double_jump_skill", "AGILE", [[150, 129], [150, 141], [178, 141], [178, 154]]],
	["elemental_potency", "casting_speed", "ELEMENTAL", [[288, 77], [246, 77], [246, 103]]],
	["herb_mastery", "quick_digestion", "ROOT", [[240, 40], [211, 40]]],
	["herb_mastery", "vitality", "TRUNK", [[240, 40], [240, 52], [54, 52], [54, 77]]],
	["herb_mastery", "agility", "TRUNK", [[240, 40], [240, 52], [150, 52], [150, 77]]],
	["herb_mastery", "elemental_potency", "TRUNK", [[240, 40], [240, 52], [288, 52], [288, 77]]],
	["herb_mastery", "power_potency", "TRUNK", [[240, 40], [240, 52], [370, 52], [370, 77]]],
	["vitality", "iron_body", "LIFE", [[54, 77], [82, 77]]],
	["vitality", "herb_heal_plus", "LIFE", [[54, 77], [54, 103]]],
	["herb_heal_plus", "overheal_shield", "LIFE", [[54, 103], [82, 103]]],
	["agility", "wall_jump_skill", "AGILE", [[150, 77], [178, 77]]],
	["agility", "agility_herb_speed", "AGILE", [[150, 77], [150, 103]]],
	["agility_herb_speed", "attack_speed_node", "AGILE", [[150, 103], [178, 103]]],
	["agility_herb_speed", "phantom_blur", "AGILE", [[150, 103], [150, 129]]],
	["fire_potency", "burn", "ELEMENTAL", [[302, 103], [302, 129]]],
	["power_potency", "penetration", "POWER", [[370, 77], [370, 103]]],
	["elemental_potency", "ice_potency", "ELEMENTAL", [[288, 77], [274, 77], [274, 103]]],
	["elemental_potency", "fire_potency", "ELEMENTAL", [[288, 77], [302, 77], [302, 103]]],
	["elemental_potency", "lightning_potency", "ELEMENTAL", [[288, 77], [330, 77], [330, 103]]],
	]
var state := {"quick_digestion": 2, "herb_mastery": 2, "air_dash_node": 2, "elemental_potency": 2, "vitality": 2, "iron_body": 2, "herb_heal_plus": 2, "overheal_shield": 2, "last_stand": 1, "fortitude": 1, "elem_resist": 0, "bulwark": 0, "life_barrier_skill": 0, "agility": 2, "wall_jump_skill": 2, "agility_herb_speed": 2, "attack_speed_node": 2, "flash_stun_skill": 1, "phantom_blur": 2, "luminosity_plus": 1, "scouting_distance": 0, "dodge_roll_skill": 1, "double_jump_skill": 1, "casting_speed": 1, "ice_potency": 2, "fire_potency": 2, "lightning_potency": 2, "double_cast": 0, "freeze": 1, "burn": 2, "chain_lightning": 1, "shield_wall_skill": 0, "fire_blast_skill": 1, "storm_skill": 0, "power_potency": 2, "anger_strikes": 1, "shockwave": 1, "penetration": 2, "berserker": 1, "executioner": 1, "bloodlust": 1, "blood_fury_skill": 0}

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
