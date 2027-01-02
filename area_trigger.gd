extends Area2D

# Invisible marker: place one wherever Elana actually crosses into a named
# area (a cave mouth, a gate, a ledge) -- whichever side of the border needs
# the banner to show. hud.gd handles the "don't show it twice" logic (same
# area as she's already in, or shown again within 10s), so just drop these
# at real area boundaries and pick the area from the dropdown; no need to
# worry about re-triggering.
#
# Add a new area here (both the enum entry and its AREA_NAMES text) when a
# new one gets designed -- this is the one place that needs editing, the
# dropdown in the Inspector picks it up automatically.
enum Area {
	STONE_BEING_AREA,
	ABANDONED_MINING_AREA,
	ANT_INFESTED_AREA,
	ANT_COLONY,
	ELEMENTAL_GOLEMS_AREA,
	HOLLOWFANGS_NEST,
}

const AREA_NAMES := {
	Area.STONE_BEING_AREA: "Stone Being Area",
	Area.ABANDONED_MINING_AREA: "Abandoned Mining Area",
	Area.ANT_INFESTED_AREA: "Ant Infested Area",
	Area.ANT_COLONY: "Ant Colony",
	Area.ELEMENTAL_GOLEMS_AREA: "Elemental Golem's Area",
	Area.HOLLOWFANGS_NEST: "Hollowfang's Nest",
}

# Which cave_air look each area uses. Stone Being and Elemental Golem's areas
# have no distinct look of their own yet, so they just stay on the plain cave look.
const CAVE_AIR_ROOM := {
	Area.STONE_BEING_AREA: CaveAir.Room.CAVE,
	Area.ABANDONED_MINING_AREA: CaveAir.Room.MINE,
	Area.ANT_INFESTED_AREA: CaveAir.Room.ANT_NEST,
	Area.ANT_COLONY: CaveAir.Room.ANT_COLONY,
	Area.ELEMENTAL_GOLEMS_AREA: CaveAir.Room.CAVE,
	Area.HOLLOWFANGS_NEST: CaveAir.Room.HOLLOWFANG,
}

@export var area: Area = Area.STONE_BEING_AREA

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	if AREA_NAMES[area] == GameData.current_area:
		return
	HUD.show_area_name(AREA_NAMES[area])
	var cave_air := get_tree().get_first_node_in_group("cave_air")
	if cave_air:
		cave_air.change_to(CAVE_AIR_ROOM[area])
