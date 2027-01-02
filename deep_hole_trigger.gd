extends Area2D

# assets/intro_scene/README.md -- one-shot trigger for the new Deep Hole
# story scene, at the edge of the pit the Stone Being told her leads
# straight to the core. Only reachable once his own scene has actually
# finished ("only after STONE_BEING was played"); one-shot, tracked by
# GameData.deep_hole_intro_done, same pattern as stone_being_met.
# stone_path: NodePath, not a typed Sprite2D export -- elana.gd's own
# _ready() has the same note: Node-typed exports across branches of the
# same .tscn don't reliably resolve in this project, NodePath does.

@export var stone_path: NodePath      # the Stone Being's Sprite2D, for speaker position

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	if GameData.deep_hole_intro_done or not GameData.received_stone_being_power:
		return
	if not body.is_in_group("player"):
		return
	GameData.deep_hole_intro_done = true
	var stone: Sprite2D = get_node_or_null(stone_path)
	await body.run_intro_scene(IntroScene.DEEP_HOLE, stone)
