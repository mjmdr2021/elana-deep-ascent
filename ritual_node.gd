extends Area2D

# Auto-derived from this instance's own path in the scene, so placing
# multiple copies just works — no manual per-instance ID to remember to set.
# (Used to be an @export defaulting to "rn_1" on every copy unless
# hand-edited — every placed Ritual Node was silently sharing that same ID,
# which is why touching one made all of them show as active.)
var node_id: String = ""
var _sparkles: Sparkles

func _ready():
	node_id = str(get_tree().current_scene.get_path_to(self))
	add_to_group("ritual_node")
	body_entered.connect(_on_body_entered)
	# assets/effects_update README part 2 — sits `on = false` always; the
	# persistent "lit" look is this sprite's own yellow modulate below, not a
	# continuous glow. Only ever shows sparkles once, via burst() in
	# _activate() — never on a node that was already active before this
	# room loaded.
	_sparkles = Sparkles.new()
	_sparkles.color = Color("ffd84a")
	_sparkles.area = Rect2(-8, -16, 16, 30)
	_sparkles.pixel_size = 1.0
	_sparkles.on = false
	add_child(_sparkles)
	if GameData.active_ritual_node == node_id:
		$Sprite2D.modulate = Color.YELLOW

func _on_body_entered(body):
	if body.is_in_group("player") and GameData.active_ritual_node != node_id:
		GameData.active_ritual_node = node_id
		GameData.respawn_scene = get_tree().current_scene.scene_file_path
		GameData.respawn_position = global_position
		GameData.save_game()
		_activate()

# A beat of weight to actually activating one — freezes her for 1s (matching
# the color tween's own duration) while the node eases from white to yellow,
# instead of the instant color-snap this used to be.
func _activate() -> void:
	GameData.in_cutscene = true
	_sparkles.burst(22)
	$Sprite2D.modulate = Color.WHITE
	var tween := create_tween()
	tween.tween_property($Sprite2D, "modulate", Color.YELLOW, 1.0)
	await get_tree().create_timer(1.0).timeout
	# GameData is an autoload, so clearing in_cutscene here is safe even if
	# this node got freed during the wait (e.g. a scene reload from dying
	# mid-activation) — no is_instance_valid(self) guard needed since
	# nothing below touches self (unlike dialog_marker.gd's cutscenes,
	# which do read/write self after their own equivalent wait).
	GameData.in_cutscene = false
