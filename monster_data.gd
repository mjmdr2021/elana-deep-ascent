# Registry for the "V" dictionary (Items & Monsters). Keyed by monster_id —
# matches each enemy's leaf script filename (base_enemy.gd's get_monster_id()),
# or an explicit monster_id override on scenes that share enemy.gd/enemy.tscn
# under different identities (swarmer, crystal_golem, shellback, warrior_ant).
# Fill in "name"/"desc" as you go — entries left blank still show as "???"
# once discovered (hud.gd falls back to the id itself only if you forget to
# fill a name in after unlocking it).
const MONSTER_REGISTRY: Dictionary = {
	# Bosses / minibosses
	"ant_queen": {"name": "", "desc": ""},
	"cobblecroak": {"name": "", "desc": ""},
	"voltangler": {"name": "", "desc": ""},
	"wyrmbat": {"name": "", "desc": ""},
	"graniteus": {"name": "", "desc": ""},
	"elemander": {"name": "", "desc": ""},
	"broodspawner": {"name": "", "desc": ""},

	# Regular enemies
	"burrower": {"name": "", "desc": ""},
	"ceiling_dropper": {"name": "", "desc": ""},
	"ceiling_grabber": {"name": "", "desc": ""},
	"charger": {"name": "", "desc": ""},
	"elemental_golem": {"name": "", "desc": ""},
	"exploder": {"name": "", "desc": ""},
	"herb_mimic": {"name": "", "desc": ""},
	"ice_slug": {"name": "", "desc": ""},
	"lava_golem": {"name": "", "desc": ""},
	"magma_slug": {"name": "", "desc": ""},
	"mantrap": {"name": "", "desc": ""},
	"pollen_puffer": {"name": "", "desc": ""},
	"shield_bearer": {"name": "", "desc": ""},
	"snap_vine": {"name": "", "desc": ""},
	"splitter": {"name": "", "desc": ""},

	# Ranged enemies
	"fire_plant_spitter": {"name": "", "desc": ""},
	"ice_plant_spitter": {"name": "", "desc": ""},
	"seed_mortar": {"name": "", "desc": ""},
	"spitting_bloom": {"name": "", "desc": ""},

	# Flying enemies
	"flying_enemy": {"name": "", "desc": ""},
	"crazed_bat": {"name": "", "desc": ""},
	"healer_wisp": {"name": "", "desc": ""},
	"ice_wisp": {"name": "", "desc": ""},
	"spark_eel": {"name": "", "desc": ""},
	"spark_flies": {"name": "", "desc": ""},
	"spark_jelly": {"name": "", "desc": ""},

	# Shared enemy.gd/enemy.tscn variants (explicit monster_id set on the scene)
	"swarmer": {"name": "", "desc": ""},
	"crystal_golem": {"name": "", "desc": ""},
	"shellback": {"name": "", "desc": ""},
	"warrior_ant": {"name": "", "desc": ""},
}
