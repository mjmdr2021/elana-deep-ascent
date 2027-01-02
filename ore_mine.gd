extends "res://ore_node.gd"

# Never destroyed — bursts out ore whenever the current threshold is hit,
# then the NEXT threshold grows by THRESHOLD_GROWTH (60 -> 80 -> 100 -> ...)
# instead of resetting to the same amount every cycle. Reuses ore_node.gd's
# OreType dropdown/ORE_TYPE_IDS/drop_ores()/show_break_hint entirely as-is,
# overriding only the one seam ore_node.gd exposes for what happens when hp
# reaches 0 (_on_threshold_reached()) — same "extends + override one hook"
# pattern wood_debris.gd uses on vine_gate.gd.
const THRESHOLD_GROWTH: int = 20
const BASE_THRESHOLD: int = 60  # 2x ore_node.gd's own base of 30

# Tracked separately from hp — hp gets consumed down to <=0 each cycle, this
# is the "full" value it gets reset to, which itself grows every burst.
var _threshold: int = BASE_THRESHOLD

# assets/ore_vein -- one picture per real drop type (RANDOM never reaches
# here: super._ready() below resolves it to a concrete OreType first).
const ORE_TEXTURES: Dictionary = {
	OreType.SWORD: preload("res://assets/ore_vein/ore_vein_sword.png"),
	OreType.CHAIN_CLAW: preload("res://assets/ore_vein/ore_vein_chain_claw.png"),
	OreType.SPEAR: preload("res://assets/ore_vein/ore_vein_spear.png"),
	OreType.WARHAMMER: preload("res://assets/ore_vein/ore_vein_warhammer.png"),
}

func _ready() -> void:
	super._ready()
	hp = _threshold
	var sprite := get_node_or_null("Sprite2D")
	if sprite:
		sprite.texture = ORE_TEXTURES[ore_type]

func _on_threshold_reached(_hit_direction: int = 0) -> void:
	drop_ores()
	_threshold += THRESHOLD_GROWTH
	hp = _threshold

func _spawn_hit_debris(hit_direction: int) -> void:
	var sprite := get_node_or_null("Sprite2D")
	if sprite:
		Shatter.chips(sprite, "ore", Vector2.INF, Vector2(hit_direction, 0))
