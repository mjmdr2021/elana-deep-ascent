extends Node

const TS_UI = "res://assets/title_screen/"
const BUTTON_FONT_SIZE = 40
const BUTTON_TEXT_COLOR = Color(1.0, 0.941, 0.812)   # #fff0cf
const BUTTON_SHADOW_COLOR = Color(0.169, 0.094, 0.047) # #2b180c
const BUTTON_SIZE = Vector2(384, 68)
const GLINT_FLOAT_AMPLITUDE = 8.0
const GLINT_FLOAT_DURATION = 1.6

var _settings_overlay: ColorRect
var _menu_buttons: Array = []
var _glint_float_node: Node2D

func _ready():
	HUD.set_hud_visible(false)
	var layer = CanvasLayer.new()
	layer.layer = 0
	add_child(layer)

	var bg = _build_background(layer)
	_build_logo(bg)
	_build_chains(bg)
	_build_buttons(bg)
	_build_settings(layer)
	_build_test_zone_button(bg)
	_build_practice_room_button(bg)
	_build_elana(layer)
	_build_glint(layer)
	_setup_menu_navigation()

func _build_background(layer: CanvasLayer) -> Control:
	var bg = TextureRect.new()
	bg.texture = load(TS_UI + "title_background_the_drop.png")
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.position = Vector2.ZERO
	bg.size = Vector2(1920, 1080)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(bg)
	return bg

func _build_logo(parent: Control) -> void:
	var logo = TextureRect.new()
	logo.texture = load(TS_UI + "logo_gold.png")
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	logo.position = Vector2(592, 52)
	logo.size = Vector2(736, 252)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(logo)

func _build_chains(parent: Control) -> void:
	for x in [1488, 1788]:
		var chain = TextureRect.new()
		chain.texture = load(TS_UI + "chain_tile.png")
		chain.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		chain.stretch_mode = TextureRect.STRETCH_TILE
		chain.position = Vector2(x, 0)
		chain.size = Vector2(8, 688)
		chain.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(chain)

# Elana has no standalone "title screen" sprite — reuses the same 2-frame
# idle_normal loop her own AnimatedSprite2D plays in-game (elana.tscn's
# SpriteFrames: normal_idle-1/2.png, 2 frames, 1 FPS, looping) rather than
# inventing new art.
func _build_elana(parent: Node) -> void:
	var frames = SpriteFrames.new()
	frames.add_animation("idle")
	frames.set_animation_loop("idle", true)
	frames.set_animation_speed("idle", 1.0)
	frames.add_frame("idle", load("res://elana_Sprites/normal_idle-1.png"))
	frames.add_frame("idle", load("res://elana_Sprites/normal_idle-2.png"))

	var sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	sprite.animation = "idle"
	sprite.centered = false
	sprite.position = Vector2(696, 508)
	sprite.scale = Vector2(4, 4)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(sprite)
	sprite.play()

# Glint has no idle animation of his own (just a single static texture), so
# the "alive" look here is a code-driven float instead of a sprite animation.
func _build_glint(parent: Node) -> void:
	_glint_float_node = Node2D.new()
	_glint_float_node.position = Vector2(800, 432)
	parent.add_child(_glint_float_node)

	var glow = Sprite2D.new()
	glow.texture = load(TS_UI + "glint_glow.png")
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	glow.centered = false
	_glint_float_node.add_child(glow)

	var glint_sprite = Sprite2D.new()
	glint_sprite.texture = load("res://glint.png")
	glint_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	glint_sprite.centered = false
	glint_sprite.position = Vector2(16, 16) # (816,448) minus the Node2D's own (800,432)
	glint_sprite.scale = Vector2(4, 4)
	_glint_float_node.add_child(glint_sprite)

	_start_glint_float()

func _start_glint_float() -> void:
	var base_y: float = _glint_float_node.position.y
	var tween := create_tween()
	tween.set_loops()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_glint_float_node, "position:y", base_y - GLINT_FLOAT_AMPLITUDE, GLINT_FLOAT_DURATION)
	tween.tween_property(_glint_float_node, "position:y", base_y, GLINT_FLOAT_DURATION)

func _build_buttons(parent: Control) -> void:
	_menu_buttons.clear()
	var has_save: bool = GameData.has_save_file()

	var continue_btn := _make_texture_button("continue", "CONTINUE", Vector2(1448, 448), true)
	continue_btn.disabled = not has_save
	continue_btn.pressed.connect(_on_continue)
	parent.add_child(continue_btn)
	_menu_buttons.append(continue_btn)

	var new_game_btn := _make_texture_button("new_game", "NEW GAME", Vector2(1448, 528))
	new_game_btn.pressed.connect(_on_new_game)
	parent.add_child(new_game_btn)
	_menu_buttons.append(new_game_btn)

	var settings_btn := _make_texture_button("settings", "SETTINGS", Vector2(1448, 608))
	settings_btn.pressed.connect(_on_settings)
	parent.add_child(settings_btn)
	_menu_buttons.append(settings_btn)

	var exit_btn := _make_texture_button("exit", "EXIT", Vector2(1448, 688))
	exit_btn.pressed.connect(_on_exit)
	parent.add_child(exit_btn)
	_menu_buttons.append(exit_btn)

# TextureButton with normal/hover/pressed(/disabled) art plus a hand-built
# label + drop shadow on top (the art has no text baked in) that nudges down
# 4px while the button is held, per the art pack's own README spec.
func _make_texture_button(name_prefix: String, text: String, pos: Vector2, has_disabled: bool = false) -> TextureButton:
	var btn := TextureButton.new()
	btn.texture_normal = load(TS_UI + name_prefix + "_normal.png")
	btn.texture_hover = load(TS_UI + name_prefix + "_hover.png")
	btn.texture_pressed = load(TS_UI + name_prefix + "_pressed.png")
	btn.texture_focused = load(TS_UI + name_prefix + "_hover.png")
	if has_disabled:
		btn.texture_disabled = load(TS_UI + name_prefix + "_disabled.png")
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.position = pos
	btn.size = BUTTON_SIZE
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	# Label area: x 68 to 372, full button height, centered both ways.
	var label_area := Control.new()
	label_area.position = Vector2(68, 0)
	label_area.size = Vector2(372 - 68, BUTTON_SIZE.y)
	label_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(label_area)

	var shadow := Label.new()
	shadow.text = text
	shadow.set_anchors_preset(Control.PRESET_FULL_RECT)
	shadow.offset_top += 4
	shadow.offset_bottom += 4
	shadow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shadow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	shadow.add_theme_font_override("font", load(TS_UI + "cave_pixel.tres"))
	shadow.add_theme_font_size_override("font_size", BUTTON_FONT_SIZE)
	shadow.add_theme_color_override("font_color", BUTTON_SHADOW_COLOR)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label_area.add_child(shadow)

	var label := Label.new()
	label.text = text
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", load(TS_UI + "cave_pixel.tres"))
	label.add_theme_font_size_override("font_size", BUTTON_FONT_SIZE)
	label.add_theme_color_override("font_color", BUTTON_TEXT_COLOR)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label_area.add_child(label)

	btn.button_down.connect(func(): label_area.position.y = 4)
	btn.button_up.connect(func(): label_area.position.y = 0)

	return btn

# Up/Down (keyboard or gamepad) cycles through the enabled buttons, skipping
# Continue when there's no save to load — Godot's default Control focus
# system handles the actual ui_up/ui_down input once focus_neighbor_* and
# focus_mode are set, no custom input handling needed.
func _setup_menu_navigation() -> void:
	var focusable: Array = _menu_buttons.filter(func(b): return not b.disabled)
	for i in focusable.size():
		var prev = focusable[(i - 1 + focusable.size()) % focusable.size()]
		var next = focusable[(i + 1) % focusable.size()]
		focusable[i].focus_neighbor_top = focusable[i].get_path_to(prev)
		focusable[i].focus_neighbor_bottom = focusable[i].get_path_to(next)
	if focusable.size() > 0:
		focusable[0].grab_focus()

func _build_settings(layer: CanvasLayer) -> void:
	_settings_overlay = ColorRect.new()
	_settings_overlay.color = Color(0.06, 0.06, 0.09, 0.97)
	_settings_overlay.anchor_left = 0.25
	_settings_overlay.anchor_right = 0.75
	_settings_overlay.anchor_top = 0.15
	_settings_overlay.anchor_bottom = 0.85
	_settings_overlay.visible = false
	layer.add_child(_settings_overlay)

	var title = Label.new()
	title.text = "SETTINGS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.anchor_left = 0.0
	title.anchor_right = 1.0
	title.offset_top = 24
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(0.92, 0.87, 0.72))
	_settings_overlay.add_child(title)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	vbox.anchor_left = 0.08
	vbox.anchor_right = 0.92
	vbox.offset_top = 70
	_settings_overlay.add_child(vbox)

	var res_opt = OptionButton.new()
	for i in GameData.RESOLUTIONS.size():
		res_opt.add_item(GameData.RESOLUTION_LABELS[i])
		if GameData.RESOLUTIONS[i] == GameData.window_resolution:
			res_opt.selected = i
	res_opt.disabled = GameData.window_mode != 0
	res_opt.focus_mode = Control.FOCUS_NONE
	res_opt.item_selected.connect(func(idx): GameData.set_window_resolution(GameData.RESOLUTIONS[idx]))

	var mode_label = Label.new()
	mode_label.text = "Window Mode"
	mode_label.add_theme_color_override("font_color", Color.WHITE)
	vbox.add_child(mode_label)

	var mode_row = HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 6)
	vbox.add_child(mode_row)

	var btn_group = ButtonGroup.new()
	for entry in [["Windowed", 0], ["Fullscreen", 1]]:
		var btn = Button.new()
		btn.text = entry[0]
		btn.toggle_mode = true
		btn.button_group = btn_group
		btn.focus_mode = Control.FOCUS_NONE
		btn.button_pressed = GameData.window_mode == entry[1]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var mode = entry[1]
		btn.toggled.connect(func(on):
			if on:
				GameData.set_window_mode(mode)
				res_opt.disabled = mode != 0
		)
		mode_row.add_child(btn)

	var res_label = Label.new()
	res_label.text = "Resolution"
	res_label.add_theme_color_override("font_color", Color.WHITE)
	vbox.add_child(res_label)
	vbox.add_child(res_opt)

	for placeholder in ["Master Volume — coming soon", "SFX Volume — coming soon", "Controls — coming soon"]:
		var lbl = Label.new()
		lbl.text = placeholder
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.add_theme_color_override("font_color", Color(0.38, 0.38, 0.5))
		vbox.add_child(lbl)

	var back = _make_button("Back")
	back.pressed.connect(_on_settings_back)
	vbox.add_child(back)

func _make_button(label: String) -> Button:
	return GameData.make_styled_button(label, Vector2(220, 46), 16)

# Dev shortcut — off to the side of the real menu stack, deliberately
# smaller/muted so it doesn't read as an actual game option. Warps straight
# into light_test.tscn for quick iteration without a real save/New Game.
func _build_test_zone_button(parent: Control) -> void:
	var btn = GameData.make_styled_button("Load Test Zone", Vector2(160, 32), 12)
	btn.anchor_left = 0.0
	btn.anchor_top = 1.0
	btn.anchor_right = 0.0
	btn.anchor_bottom = 1.0
	btn.offset_left = 24
	btn.offset_top = -56
	btn.offset_right = 184
	btn.offset_bottom = -24
	btn.modulate = Color(1.0, 1.0, 1.0, 0.6)
	btn.pressed.connect(_on_load_test_zone)
	parent.add_child(btn)

func _on_load_test_zone() -> void:
	# Bypasses the normal received_stone_being_power gate — this is a dev
	# warp, not real progression, so the HUD should just be usable.
	HUD.set_hud_visible(true)
	# Same threaded hand-off as New Game/Continue — see their comments above.
	GameData.pending_scene_load = "res://light_test.tscn"
	get_tree().change_scene_to_file("res://loading_screen.tscn")

# 2026-12-23, user explicit: "can you just code a new tscn... i want to
# access it in main menu" -- same dev-shortcut shape as Load Test Zone
# above, just warping into practice_room.tscn (open floor + TrainingDummy
# instances) instead of light_test.tscn.
func _build_practice_room_button(parent: Control) -> void:
	var btn = GameData.make_styled_button("Practice Room", Vector2(160, 32), 12)
	btn.anchor_left = 0.0
	btn.anchor_top = 1.0
	btn.anchor_right = 0.0
	btn.anchor_bottom = 1.0
	btn.offset_left = 24
	btn.offset_top = -96
	btn.offset_right = 184
	btn.offset_bottom = -64
	btn.modulate = Color(1.0, 1.0, 1.0, 0.6)
	btn.pressed.connect(_on_load_practice_room)
	parent.add_child(btn)

func _on_load_practice_room() -> void:
	# 2026-12-23, real bug found (user: "no dev toggle. i cant attack.") --
	# elana.gd's whole attack-input gate (_process()) requires
	# received_stone_being_power, AND loading_screen.gd unconditionally
	# re-applies HUD visibility from this same flag right before the scene
	# switch -- so just calling set_hud_visible(true) here wasn't enough,
	# it got silently stomped back to false by that flag being unset.
	# Setting the flag itself fixes both at once.
	GameData.received_stone_being_power = true
	HUD.set_hud_visible(true)
	# 2026-12-23, user explicit: "have elena on max lvl and unlocked all
	# skills including air dash and toggle hitbox and logs on too... also
	# have complete ores in quickslot" -- reuses the same dev-cheat/toggle
	# functions the manual dev-panel buttons already call, just fired once
	# automatically on entry instead of needing to click each one by hand.
	GameData.dev_set_max_level()
	GameData.dev_max_all_skills()
	GameData.air_dash_enabled = true
	if not GameData.dev_show_hitboxes:
		HUD._on_show_hitboxes_toggled()
	if not GameData.dev_show_logs:
		HUD._on_show_dev_logs_toggled()
	HUD._on_fill_ores()
	GameData.pending_scene_load = "res://practice_room.tscn"
	get_tree().change_scene_to_file("res://loading_screen.tscn")

func _on_new_game() -> void:
	GameData.reset()
	# Same reason Continue needs this — reset() clears the data, but the
	# slot icons only repaint when something explicitly calls this; without
	# it, a New Game right after a previous session still shows that old
	# inventory until an unrelated action happens to trigger a refresh.
	HUD.refresh_slots()
	GameData.pending_intro = true
	# Stays hidden through the intro cutscene and the walk to the Stone
	# Being — HUD.set_hud_visible(true) only fires once she's actually
	# granted the power (see stone_being.gd), not at New Game.
	HUD.set_hud_visible(false)
	# Routed through loading_screen.tscn instead of a direct
	# change_scene_to_file() — that call is synchronous and blocks the main
	# thread for the whole load+instantiate of full_map.tscn (a noticeable
	# freeze with zero feedback); the loading screen threads it instead.
	GameData.pending_scene_load = "res://full_map.tscn"
	get_tree().change_scene_to_file("res://loading_screen.tscn")

func _on_continue() -> void:
	# Loads the save and prepares target_scene/use_default_spawn/just_died —
	# see GameData.load_and_prepare_respawn()'s own comment; elana.gd's
	# die() shares this same helper now instead of a hand-copy of it.
	if not GameData.load_and_prepare_respawn():
		return
	# load_game() sets GameData's inventory/quickslot data directly — the
	# HUD's slot icons don't repaint themselves from that alone (they only
	# update when something explicitly calls refresh_slots(), e.g. picking
	# up an item), so without this they'd stay stuck showing empty/stale
	# slots until any unrelated inventory action happened to trigger one.
	HUD.refresh_slots()
	# Matches whatever state was actually saved — the HUD stays hidden if the
	# save predates the Stone Being (shouldn't normally happen since saves
	# only happen at Ritual Nodes, but keeps this correct either way).
	HUD.set_hud_visible(GameData.received_stone_being_power)
	# Same threaded hand-off as _on_new_game() — see its comment above.
	get_tree().change_scene_to_file("res://loading_screen.tscn")

func _on_settings() -> void:
	_settings_overlay.visible = true

func _on_settings_back() -> void:
	_settings_overlay.visible = false

func _on_exit() -> void:
	get_tree().quit()
