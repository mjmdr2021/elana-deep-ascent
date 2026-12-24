# Registry for the "V" dictionary (Items & Monsters). Keyed by monster_id —
# matches each enemy's leaf script filename (base_enemy.gd's get_monster_id()),
# or an explicit monster_id override on scenes that share enemy.gd/enemy.tscn
# under different identities (swarmer, crystal_golem, shellback, warrior_ant).
# "category" drives the dictionary's tabs — "boss" or "monster" for now;
# "human"/"other" are reserved for whenever a monster actually fits them.
const MONSTER_REGISTRY: Dictionary = {
	# Bosses / minibosses
	"ant_queen": {"name": "Ant Queen", "category": "boss", "desc": "Rules the colony from below — slow, armored, and never alone for long."},
	"cobblecroak": {"name": "Cobblecroak", "category": "boss", "desc": "A stone-skinned frog that leaps hard and pulls prey in with a sticky tongue."},
	"voltangler": {"name": "Voltangler", "category": "boss", "desc": "An anglerfish-like predator that lures with its own lantern before the shock hits."},
	"wyrmbat": {"name": "Wyrmbat", "category": "boss", "desc": "Half wyrm, half bat — screeches to disorient before diving in with its tail spike."},
	"graniteus": {"name": "Graniteus", "category": "boss", "desc": "Wyrmbat's stone-bound twin — slower, heavier, and happy to just outlast you."},
	"elemander": {"name": "Elemander", "category": "boss", "desc": "A salamander wreathed in flame, never quite as harmless as it looks curled up."},
	"broodspawner": {"name": "Broodspawner", "category": "boss", "desc": "Sits still and lets its brood do the work — the real danger is the weak spot it hides."},

	# Regular enemies
	"burrower": {"name": "Burrower", "category": "monster", "desc": "Tunnels underground and surfaces right where you least expect it."},
	"ceiling_dropper": {"name": "Ceiling Dropper", "category": "monster", "desc": "Clings to the ceiling until something walks underneath."},
	"ceiling_grabber": {"name": "Ceiling Grabber", "category": "monster", "desc": "Hangs overhead and snatches at anything that strays too close."},
	"charger": {"name": "Charger", "category": "monster", "desc": "Short wind-up, then a straight-line rush with everything behind it."},
	"elemental_golem": {"name": "Elemental Golem", "category": "monster", "desc": "A construct that shifts its attacks between whatever element suits the moment."},
	"exploder": {"name": "Exploder", "category": "monster", "desc": "Closes the distance on purpose — it only has one real attack, and it's final."},
	"herb_mimic": {"name": "Herb Mimic", "category": "monster", "desc": "Looks exactly like a herb worth picking up. It isn't."},
	"ice_slug": {"name": "Ice Slug", "category": "monster", "desc": "Slow and unbothered — the cold radiating off it does the discouraging."},
	"lava_golem": {"name": "Lava Golem", "category": "monster", "desc": "A molten-cored construct that leaves the ground scorched wherever it steps."},
	"magma_slug": {"name": "Magma Slug", "category": "monster", "desc": "Trails molten residue behind it, slow but relentless."},
	"mantrap": {"name": "Mantrap", "category": "monster", "desc": "Looks rooted in place right up until it isn't."},
	"pollen_puffer": {"name": "Pollen Puffer", "category": "monster", "desc": "Puffs out clouds of spores that linger long after it's gone."},
	"shield_bearer": {"name": "Shield Bearer", "category": "monster", "desc": "Blocks whatever comes from the direction it's actually facing — approach from the side."},
	"snap_vine": {"name": "Snap Vine", "category": "monster", "desc": "Coiled and patient, until something wanders into range of the snap."},
	"splitter": {"name": "Splitter", "category": "monster", "desc": "Breaks into smaller copies of itself the moment it goes down."},

	# Ranged enemies
	"fire_plant_spitter": {"name": "Fire Plant Spitter", "category": "monster", "desc": "A rooted plant that spits globs of fire at range."},
	"ice_plant_spitter": {"name": "Ice Plant Spitter", "category": "monster", "desc": "A rooted plant that spits shards of frost at range."},
	"seed_mortar": {"name": "Seed Mortar", "category": "monster", "desc": "Keeps its distance and lobs seed pods in an arc."},
	"spitting_bloom": {"name": "Spitting Bloom", "category": "monster", "desc": "A flowering ranged attacker that spits on sight."},

	# Flying enemies
	"flying_enemy": {"name": "Flying Bat", "category": "monster", "desc": "A basic flier that swoops in short, unpredictable passes."},
	"crazed_bat": {"name": "Crazed Bat", "category": "monster", "desc": "Erratic and aggressive — faster and far less cautious than its calmer cousins."},
	"healer_wisp": {"name": "Healer Wisp", "category": "monster", "desc": "Drifts near other enemies, quietly mending whatever's already been hurt."},
	"ice_wisp": {"name": "Ice Wisp", "category": "monster", "desc": "A small drifting light trailing frost wherever it floats."},
	"spark_eel": {"name": "Spark Eel", "category": "monster", "desc": "An electric eel that slips through the air like it's still swimming."},
	"spark_flies": {"name": "Spark Flies", "category": "monster", "desc": "A swarm that's individually harmless and collectively not."},
	"spark_jelly": {"name": "Spark Jelly", "category": "monster", "desc": "Floats quietly until disturbed, then discharges all at once."},

	# Shared enemy.gd/enemy.tscn variants (explicit monster_id set on the scene)
	"swarmer": {"name": "Swarmer", "category": "monster", "desc": "Small, fast, and never alone — one swarmer just means more are close by."},
	"crystal_golem": {"name": "Crystal Golem", "category": "monster", "desc": "Armored in crystal, heavy enough that its hits land before you can react."},
	"shellback": {"name": "Shellback", "category": "monster", "desc": "Hunkers behind a thick shell — brute force barely scratches it."},
	"warrior_ant": {"name": "Warrior Ant", "category": "monster", "desc": "Bigger, meaner, and far more willing to fight than the colony's regular workers."},
}
