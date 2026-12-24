extends Node2D

# 2026-12-23, user explicit: "add a button in practice room to add
# training dummy. it adds in front of elana" -- spawns a fresh infinite-hp
# dummy at a fixed distance in front of wherever she's currently facing,
# same pattern as the ones already placed by hand in the scene.
const TRAINING_DUMMY_SCENE: PackedScene = preload("res://training_dummy.tscn")
const SPAWN_DISTANCE: float = 100.0

func _ready() -> void:
	_build_add_dummy_button()

func _build_add_dummy_button() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)

	var btn := GameData.make_styled_button("Add Training Dummy", Vector2(180, 36), 13)
	btn.anchor_left = 1.0
	btn.anchor_right = 1.0
	btn.offset_left = -200.0
	btn.offset_right = -20.0
	btn.offset_top = 20.0
	btn.offset_bottom = 56.0
	btn.pressed.connect(_on_add_dummy_pressed)
	layer.add_child(btn)

func _on_add_dummy_pressed() -> void:
	var elana := get_node_or_null("Elana")
	if elana == null:
		return
	var dummy := TRAINING_DUMMY_SCENE.instantiate()
	dummy.infinite_hp = true
	add_child(dummy)
	dummy.global_position = elana.global_position + Vector2(elana.facing * SPAWN_DISTANCE, 0.0)
