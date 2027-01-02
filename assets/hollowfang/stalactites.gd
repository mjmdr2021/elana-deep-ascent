class_name Stalactites
extends Node2D
# Put FallingStalactite nodes under this one. drop() picks some of them.

@export var near_first := 1              # this many fall closest to the player, the rest is random
@export var spread := 0.3                # they do not all fall at once: seconds between the first and the last

func drop(count: int, player_at: Vector2) -> void:
	var all := get_children().filter(func(c): return c is FallingStalactite and c.is_ready())
	all.shuffle()
	var by_distance := all.duplicate()
	by_distance.sort_custom(func(a, b): return absf(a.global_position.x - player_at.x) < absf(b.global_position.x - player_at.x))
	var picked: Array = by_distance.slice(0, mini(near_first, count))
	for c in all:
		if picked.size() >= count:
			break
		if not picked.has(c):
			picked.append(c)
	picked.shuffle()
	for i in picked.size():
		picked[i].drop(spread * i / maxf(picked.size() - 1, 1))
