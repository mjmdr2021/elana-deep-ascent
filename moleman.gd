extends "res://player_proximity_area.gd"

const TRADE_UI_SCENE = preload("res://moleman_trade_ui.tscn")
const DialogueData = preload("res://dialogue_data.gd")
const ChoiceMenuScene = preload("res://assets/ui_windows/choice_menu/choice_menu.tscn")

# assets/moleman_update/README.md: "plum", "grey" and "brown" are the same
# drawing in other colors — Jeff hasn't picked one yet, so this is the one
# place to swap it.
const IDLE_COLOR := "blue"
const IDLE_FRAME_SIZE := Vector2(24, 24)
const IDLE_FRAME_COUNT := 10
const IDLE_FRAME_TIME := 0.11

# Per-instance — set this in the Inspector for other Molemen to give each one
# their own conversation. This first one's default lines live in dialogue_data.gd.
@export var talk_lines: Array = DialogueData.MOLEMAN_FIRST_TALK

var _choice_canvas: CanvasLayer = null
var _choice_menu: Control = null
var _trade_ui: Control = null

func _ready():
	super._ready()
	add_to_group("moleman")
	_setup_idle_animation()
	$AnimatedSprite2D.play("idle")

# Builds "idle" from the new 10-frame sheet (replaces the old 2-frame
# moleman1/moleman2 bake in moleman.tscn) — same AtlasTexture-slicing pattern
# as AntArt/elemander.gd use elsewhere. moleman1.png/moleman2.png themselves
# stay on disk: HUD.gd's bestiary entry still shows moleman1.png as his
# dex portrait.
func _setup_idle_animation() -> void:
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	sf.add_animation("idle")
	sf.set_animation_speed("idle", 1.0)
	sf.set_animation_loop("idle", true)
	var tex: Texture2D = load("res://assets/moleman_update/moleman_idle_%s.png" % IDLE_COLOR)
	for i in IDLE_FRAME_COUNT:
		var t := AtlasTexture.new()
		t.atlas = tex
		t.region = Rect2(Vector2(i * IDLE_FRAME_SIZE.x, 0.0), IDLE_FRAME_SIZE)
		t.filter_clip = true
		sf.add_frame("idle", t, IDLE_FRAME_TIME)
	$AnimatedSprite2D.sprite_frames = sf
	$AnimatedSprite2D.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(_delta):
	if player_inside and player and Input.is_action_just_pressed("interact") \
			and _choice_canvas == null and _trade_ui == null and not GameData.in_cutscene:
		_show_choice()
	if _choice_menu:
		_choice_menu.point_at(_head_screen_position())

# ~8px above the top of his 24-tall sprite, in screen space.
func _head_screen_position() -> Vector2:
	return get_global_transform_with_canvas() * Vector2(0, -20)

func _show_choice() -> void:
	_choice_canvas = CanvasLayer.new()
	_choice_canvas.layer = 30  # same CanvasLayer as the dialogue box
	get_tree().current_scene.add_child(_choice_canvas)
	_choice_menu = ChoiceMenuScene.instantiate()
	_choice_canvas.add_child(_choice_menu)
	_choice_menu.chosen.connect(_on_choice)
	_choice_menu.open("MOLEMAN", [["talk", tr("Talk")], ["trade", tr("Trade")], ["cancel", tr("Cancel")]], "brown")
	_choice_menu.point_at(_head_screen_position())

func _on_choice(id: String) -> void:
	match id:
		"talk":
			_on_talk_pressed()
		"trade":
			_on_trade_pressed()
		_:
			_close_choice()

func _close_choice() -> void:
	if _choice_canvas:
		_choice_canvas.queue_free()
		_choice_canvas = null
	_choice_menu = null

func _on_talk_pressed() -> void:
	_close_choice()
	# Reuses the same room_state dict mark_removed/is_removed already persist
	# through save/load — "_talked" suffix keeps this key distinct from an
	# actual removal flag for a node of the same name.
	var scene_path = get_tree().current_scene.scene_file_path
	var talked_key = name + "_talked"
	if GameData.is_removed(scene_path, talked_key):
		HUD.show_dialogue(DialogueData.MOLEMAN_REPEAT_TALK, true, {"Moleman": self})
		return
	GameData.mark_removed(scene_path, talked_key)
	if talk_lines.is_empty():
		GameData.spawn_float_text("...", global_position, Color(0.85, 0.75, 0.6))
		return
	HUD.show_dialogue(talk_lines, true, {"Moleman": self})

func _on_trade_pressed() -> void:
	_close_choice()
	var canvas = CanvasLayer.new()
	canvas.layer = 20
	get_tree().current_scene.add_child(canvas)
	_trade_ui = TRADE_UI_SCENE.instantiate()
	canvas.add_child(_trade_ui)
	canvas.tree_exited.connect(func(): _trade_ui = null)
	_trade_ui.open(self)
