extends Area2D

# Petrified Stone Being — grants Elana the Corruption Core quest and the air
# dash ability the first time she gets close. One-shot, tracked by
# GameData.stone_being_met so it never retriggers on later visits.
# assets/intro_scene/README.md -- runs through IntroScene.STONE_BEING via
# elana.gd's shared run_intro_scene(); see its own comment for how the
# cutscene lock and Glint's follow-pause are handled.

@onready var _sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	if GameData.stone_being_met:
		return
	if not body.is_in_group("player"):
		return
	GameData.stone_being_met = true
	_start_cutscene(body)

func _start_cutscene(elana: Node) -> void:
	HUD.set_hud_visible(false)
	await elana.run_intro_scene(IntroScene.STONE_BEING, _sprite)
	_finish_cutscene()

func _finish_cutscene() -> void:
	GameData.air_dash_enabled = true
	GameData.received_stone_being_power = true
	HUD.set_hud_visible(true)

	# Acts as an implicit first checkpoint — reuses the exact same respawn
	# fields Ritual Nodes write to, so die()'s existing logic just naturally
	# respawns here until a real Ritual Node overwrites it. Only set if no
	# Ritual Node has been touched yet, so this never clobbers a real one.
	# Saved here too (same GameData.save_game() ritual_node.gd calls) — only
	# after the cutscene has actually finished, not the moment she first
	# touches the Stone Being, so an interrupted/quit-mid-cutscene session
	# doesn't save a half-finished state.
	if GameData.respawn_scene == "":
		GameData.respawn_scene = get_tree().current_scene.scene_file_path
		GameData.respawn_position = global_position
		GameData.save_game()
