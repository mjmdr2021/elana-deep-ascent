extends Node

signal dialogue_finished

const ItemSlot = preload("res://item_slot.gd")
const MonsterData = preload("res://monster_data.gd")
const DialogueData = preload("res://dialogue_data.gd")
const ITEM_USE_COOLDOWN = 3

# Real UI art pack (bottom bar) — see assets/ui_assets/layout.txt for the
# original 1920x1080 reference positions these were measured against. Using
# the 4x_ready_to_use set directly: those files are already sized 1:1 against
# that reference resolution, no scale factor needed.
const UI = "res://assets/ui_assets/4x_ready_to_use/"
var _ui_tex_cache: Dictionary = {}

func _ui_tex(path: String) -> Texture2D:
	if not _ui_tex_cache.has(path):
		_ui_tex_cache[path] = load(UI + path)
	return _ui_tex_cache[path]

# A Godot-native TextureButton (handles normal/hover/pressed on its own) with
# a small key-letter graphic layered on top, mouse-transparent so clicks
# still reach the button beneath it.
func _make_textured_button(normal_path: String, hover_path: String, pressed_path: String, key_path: String) -> TextureButton:
	var btn = TextureButton.new()
	# TextureButton is focusable by default, and Space is Godot's built-in
	# alternate "ui_accept" key — without this, clicking the button leaves it
	# focused, and the next Space press (jump) re-fires it.
	btn.focus_mode = Control.FOCUS_NONE
	btn.texture_normal = _ui_tex(normal_path)
	btn.texture_hover = _ui_tex(hover_path)
	btn.texture_pressed = _ui_tex(pressed_path)
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_KEEP
	btn.custom_minimum_size = btn.texture_normal.get_size()
	if key_path != "":
		var key_icon = TextureRect.new()
		key_icon.texture = _ui_tex(key_path)
		key_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		key_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(key_icon)
	return btn

# Same shape as _make_textured_button() above, for the handful of buttons
# whose normal/hover/pressed art now lives in assets/ui_windows/hud/ instead
# of the older 4x_ready_to_use pack — the key-letter icon still comes from
# that older pack (unchanged, _ui_tex()), only the button background moved.
func _make_hud_button(base_name: String, key_path: String) -> TextureButton:
	const HUD_UI := "res://assets/ui_windows/hud/"
	var btn = TextureButton.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.texture_normal = load(HUD_UI + base_name + "_normal.png")
	btn.texture_hover = load(HUD_UI + base_name + "_hover.png")
	btn.texture_pressed = load(HUD_UI + base_name + "_pressed.png")
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_KEEP
	btn.custom_minimum_size = btn.texture_normal.get_size()
	if key_path != "":
		var key_icon = TextureRect.new()
		key_icon.texture = _ui_tex(key_path)
		key_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		key_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(key_icon)
	return btn

var hp_fill: TextureProgressBar
var hp_bg: TextureRect
var _hp_fill_tip: TextureRect
# Top-of-screen windows (assets/ui_windows/top): area name banner, pickup
# notes and the boss HP bar. Each boss's own floating HPBar (e.g.
# hollowfang.gd's) is hidden in favor of _boss_bar_window now.
var _area_name_window: Control = null
var _pickups_window: Control = null
var _boss_bar_window: Control = null
var _boss_bar_active: bool = false
var _current_boss: Node = null
var inventory_overlay: Control
var _inventory_desc_label: Label
var _inventory_last_hovered: int = -2
var char_overlay: Control
var skill_overlay: Control
var glint_skill_overlay: Control
var inventory_open = false
var char_screen_open = false
var skill_tree_open = false
var glint_tree_open = false
var item_monster_dex_open = false
var herb_ore_dex_open = false
var _item_monster_dex_overlay: Control
var _herb_ore_dex_overlay: Control
var _item_monster_dex_entries_all: Array = []
var _item_monster_dex_entries: Array = []
var _item_monster_dex_page: int = 0
var _item_monster_dex_category: String = "item"
var _codex_last_page: Dictionary = {} # category -> remembered page index, while the game runs
var _herb_ore_dex_entries_all: Array = []
var _herb_ore_dex_entries: Array = []
var _herb_ore_dex_page: int = 0
var _herb_ore_dex_category: String = "herb"

var _death_screen_active: bool = false
var _death_screen: DeathScreen = null
var _dialogue_layer: CanvasLayer
var _dialogue_box: Control
var _dialogue_lines: Array = []
var _dialogue_index: int = 0
var _dialogue_active: bool = false
var _dialogue_was_blocking: bool = false
var _dialogue_speaker_nodes: Dictionary = {}
var _dialogue_speaker_tags: Dictionary = {}
# Generic skip button, reused by any multi-beat cutscene coroutine (stone
# being intro, Elana's opening cutscene, etc.) — the button itself only
# knows how to raise a flag and force-close whatever dialogue line is
# currently up; each cutscene script is responsible for checking
# skip_requested after its own await points and jumping to its own finalize
# step, since only it knows what "the end state" of its sequence looks like.
var _skip_button: Button
var skip_requested: bool = false
var _flash_overlay: ColorRect
var _prompt_box: Control
var _prompt_active: bool = false
var _prompt_id: String = ""
var quickslot_slot_nodes: Array = []
# Set while start_first_ore_tutorial()'s freeze is active — the one quickslot
# index _unhandled_input() will still accept a number-key press for while
# GameData.in_cutscene otherwise blocks every other key. -1 when inactive.
var _ore_tutorial_slot_idx: int = -1
var inventory_slot_nodes: Array = []
var selected_slot = 0
var wall_jump_button: Button
var double_jump_button: Button
var hp_bars_button: Button
var dodge_button: Button
var air_dash_button: Button
var item_cooldown_button: Button
var elemander_pads_button: Button
var golden_cloak_button: Button
var hollowscale_button: Button
var danger_sense_button: Button
var ant_queen_buff_button: Button
var reset_cooldowns_button: Button
var fixed_zoom_button: Button
var fixed_zoom_0_1x_button: Button
var screen_shake_button: Button
var voltangler_buff_button: Button
var cobblecroak_buff_button: Button
var show_hitboxes_button: Button
var show_dev_logs_button: Button
var item_use_cooldown = 0.0
var hovered_inventory_slot: int = -1
var hovered_quickslot_slot: int = -1

var _hud_visible: bool = true
var _gameplay_layers: Array = []
var _options_layer: CanvasLayer
var _pause_scene: Control
var _options_settings_panel: Control
var _options_open: bool = false
var _skill_last_sp: int = -1
var _skill_selected_node: String = ""
var _glint_last_sp: int = -1
var _glint_selected_node: String = ""
var _herb_gauge: Control = null  # gauge.tscn instance (assets/ui_windows/hud)
var _ore_gauge: Control = null  # gauge.tscn instance (assets/ui_windows/hud)
var _xp_bg: TextureRect
var _xp_fill: TextureProgressBar
var _xp_fill_tip: TextureRect
var _shield_bg: TextureRect
var _shield_fill: TextureProgressBar
var _shield_fill_tip: TextureRect
var _last_stand_box: Control = null
var _last_stand_label: Label = null
var _last_stand_style: TextureRect = null
var _hollowscale_box: Control = null
var _hollowscale_label: Label = null
var _hollowscale_style: TextureRect = null
var _danger_sense_box: Control = null
var _danger_sense_label: Label = null
var _danger_sense_style: TextureRect = null
var _minimap_window: Control = null  # minimap.tscn instance (assets/ui_windows/hud)
var _minimap_fog_node: Node = null

var full_map_open: bool = false
var _full_map_window: Control = null  # InkMapWindow instance (assets/ui_windows/map)
var _full_map_known_kinds: Dictionary = {}  # Vector2i cell -> last-pushed InkMapWindow kind
var _full_map_built: bool = false  # true once the one-time full rebuild() has run
var _char_toggle_btn: TextureButton = null
var _glint_toggle_btn: TextureButton = null
var _skill_toggle_btn: TextureButton = null
var _inv_toggle_btn: TextureButton = null
var _glint_toggle_sparkles: Sparkles = null
var _skill_toggle_sparkles: Sparkles = null
var _stack_labels: Dictionary = {}
var _hp_text: Label = null
var _dev_toggle_canvas: CanvasLayer = null
var _level_label: Label = null
var _danger_sense_overlay: ColorRect = null
var _danger_sense_tween: Tween = null

var _damage_vignette_overlay: ColorRect = null
var _damage_vignette_tween: Tween = null
# GameData.current_weapon -> gauge.tscn's expected ore id (gauge.gd's own
# comment lists the full set it accepts) — "fist" has no entry on purpose,
# since the ore gauge only ever shows while GameData.glint_hp > 0 (i.e. an
# ore is actually applied), which fist never is.
const WEAPON_GAUGE_IDS = {
	"sword": "sword_ore", "chain_claw": "chain_claw_ore",
	"spear": "spear_ore", "warhammer": "warhammer_ore",
}

# GameData.active_herb.item_id -> gauge.tscn's expected herb id.
const HERB_GAUGE_IDS = {
	"herbHeal": "heal_herb", "herbPower": "power_shroom", "herbAgility": "agility_puffball",
	"herbElementalFire": "fire_bloom", "herbElementalFrost": "frost_fruits", "herbElementalElec": "elec_coral",
}

const ITEM_TOOLTIP_DURATION: float = 7.0
# Inventory hover description (item_slot.gd's tooltip_text) — unrelated to
# the on-first-consume popup below, keep this phrasing as the reference doc.
const ITEM_DESCRIPTIONS: Dictionary = {
	"herb": "Herb — a basic plant. No special effect.",
	"herbElementalFire": "Fire Herb — Consume to gain fire damage and fire resistance.",
	"herbElementalFrost": "Frost Herb — Consume to gain frost damage and frost resistance.",
	"herbElementalElec": "Elec Herb — Consume to gain electric damage and electric resistance.",
	"herbAgility": "Agility Herb — Consume to gain increased move speed and attack speed.",
	"herbHeal": "Heal Herb — Consume to gain gradual HP regeneration.",
	"herbPower": "Power Herb — Consume to gain increased attack damage.",
	"ore1": "Sword Ore — Consume to transform Glint into a Sword.",
	"ore2": "Chain Claw Ore — Consume to transform Glint into a Chain Claw.",
	"ore3": "Spear Ore — Consume to transform Glint into a Spear.",
	"ore4": "Warhammer Ore — Consume to transform Glint into a Warhammer.",
	"note1": "These \"Ritual Nodes\" that light up— they apparently store my soul. So when I die, these things revive me, and I start all over again.",
}
# On-first-consume popup text (_show_item_tooltip) — separate, in-character
# phrasing from Elana's POV, distinct from the inventory hover description.
const CONSUME_TOOLTIP_TEXT: Dictionary = {
	"herb": "Eating this herb gives me... nothing. No special abilities.",
	"herbElementalFire": "Eating this herb gives me fire abilities.",
	"herbElementalFrost": "Eating this herb gives me frost abilities.",
	"herbElementalElec": "Eating this herb gives me electric abilities.",
	"herbAgility": "Eating this herb gives me agility abilities.",
	"herbHeal": "Eating this herb gives me healing abilities.",
	"herbPower": "Eating this herb gives me power abilities.",
	"ore1": "Feeding this ore to Glint transforms her to a Sword.",
	"ore2": "Feeding this ore to Glint transforms her to a Chain Claw.",
	"ore3": "Feeding this ore to Glint transforms her to a Spear.",
	"ore4": "Feeding this ore to Glint transforms her to a Warhammer.",
}

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_toggles()
	_setup_bottom_hud()
	_setup_top_hud()
	_setup_inventory()
	_setup_character_screen()
	_setup_skill_tree()
	_setup_glint_skill_tree()
	_setup_item_monster_dex()
	_setup_herb_ore_dex()
	_setup_full_map()
	_setup_options()
	_setup_danger_sense_overlay()
	_setup_damage_vignette_overlay()
	_setup_dialogue_box()
	_setup_skip_button()
	_setup_flash_overlay()
	_setup_prompt_box()
	_setup_debug_overlay()
	_setup_dev_log_overlay()
	_setup_death_screen()

const DIALOGUE_WORLD_OFFSET: Vector2 = Vector2(0, -25)  # above Elana's head

# Screen-space debug readout — Elana's world position + current FPS, top
# right corner. Independent CanvasLayer/high layer number so it always
# draws on top of everything else, same convention as the dialogue/flash
# layers above.
var _debug_overlay_label: Label

func _setup_debug_overlay() -> void:
	var layer = CanvasLayer.new()
	layer.layer = 50
	add_child(layer)

	_debug_overlay_label = Label.new()
	_debug_overlay_label.anchor_left = 1.0
	_debug_overlay_label.anchor_right = 1.0
	_debug_overlay_label.offset_left = -220.0
	_debug_overlay_label.offset_right = -8.0
	_debug_overlay_label.offset_top = 8.0
	_debug_overlay_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_debug_overlay_label.add_theme_font_size_override("font_size", 16)
	_debug_overlay_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	_debug_overlay_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_debug_overlay_label)

func _update_debug_overlay() -> void:
	var player = get_tree().get_first_node_in_group("player")
	var pos_text = "pos: (n/a)"
	if player:
		pos_text = "pos: (%.1f, %.1f)" % [player.global_position.x, player.global_position.y]
	_debug_overlay_label.text = pos_text + "\nfps: %d" % Engine.get_frames_per_second()

# 2026-12-23, user explicit: "is it possible to show the logs on a section
# above the game. where visibility is toggleable via devtoggle" -- an
# in-game view of dev_log()-fed lines (currently just the AttackVariety
# indicator), separate from the pos/fps overlay above since this one needs
# to span wider for longer log text and sits top-left instead of top-right.
var _dev_log_label: Label

func _setup_dev_log_overlay() -> void:
	var layer = CanvasLayer.new()
	layer.layer = 50
	add_child(layer)

	_dev_log_label = Label.new()
	# 2026-12-23, user explicit: "move logs to the upper middle part of the
	# screen" -- was full-width/left-aligned at the top; now a centered band
	# instead.
	_dev_log_label.anchor_left = 0.25
	_dev_log_label.anchor_right = 0.75
	_dev_log_label.offset_left = 0.0
	_dev_log_label.offset_right = 0.0
	_dev_log_label.offset_top = 8.0
	_dev_log_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dev_log_label.add_theme_font_size_override("font_size", 15)
	_dev_log_label.add_theme_color_override("font_color", Color(0.3, 1.0, 0.4, 0.9))
	_dev_log_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_dev_log_label)

func _update_dev_log_overlay() -> void:
	_dev_log_label.visible = GameData.dev_show_logs
	if not GameData.dev_show_logs:
		return
	_dev_log_label.text = "\n".join(GameData.dev_log_lines)

func _setup_dialogue_box() -> void:
	_dialogue_layer = CanvasLayer.new()
	_dialogue_layer.layer = 30
	add_child(_dialogue_layer)

	_dialogue_box = preload("res://assets/ui_windows/dialogue/dialogue_box.tscn").instantiate()
	_dialogue_box.visible = false
	_dialogue_layer.add_child(_dialogue_box)

# lines: Array of {"speaker": String, "text": String}. blocking freezes Elana
# (GameData.in_cutscene) for the duration, cleared when this sequence closes.
# Pass false when an outer script (a multi-step cutscene) is already managing
# in_cutscene itself across several show_dialogue() calls — this box then
# leaves that flag alone entirely, on either end. Await dialogue_finished to
# know when the sequence closes either way.
# speaker_nodes: optional {String speaker_name: Node} map — the box floats
# above whichever node matches the current line's speaker instead of always
# tracking Elana. Any speaker not in the map (or if the map is empty) falls
# back to the "player" group node, so single-speaker calls need nothing extra.
# speaker_tags: optional {String speaker_name: String tag} map, tag being one
# of dialogue_box.gd's name-tag colors (blue/cyan/brown/green/red/violet/
# ochre/gray). Overrides DialogueData.SPEAKER_TAGS for this call only — most
# callers don't need this, since that default dict already covers the known
# cast.
func show_dialogue(lines: Array, blocking: bool = true, speaker_nodes: Dictionary = {}, speaker_tags: Dictionary = {}) -> void:
	if lines.is_empty():
		return
	_dialogue_lines = lines
	_dialogue_index = 0
	_dialogue_active = true
	_dialogue_was_blocking = blocking
	_dialogue_speaker_nodes = speaker_nodes
	_dialogue_speaker_tags = speaker_tags
	if blocking:
		GameData.in_cutscene = true
	_dialogue_box.visible = true
	_display_current_dialogue_line()
	_update_dialogue_position()

func _display_current_dialogue_line() -> void:
	var line: Dictionary = _dialogue_lines[_dialogue_index]
	var speaker: String = line.get("speaker", "")
	var text: String = line.get("text", "")
	var tag: String = _dialogue_speaker_tags.get(speaker, DialogueData.SPEAKER_TAGS.get(speaker, "gray"))
	_dialogue_box.say(speaker, text, tag)
	_dialogue_box.show_arrow(true)  # no typewriter effect — the full line is always up immediately

# Tracks the current line's speaker screen position every frame while the box
# is up, same projection technique the item tooltip uses, sitting just above
# their head. Falls back to Elana ("player" group) for any unmapped speaker.
func _update_dialogue_position() -> void:
	var speaker: String = _dialogue_lines[_dialogue_index].get("speaker", "") if _dialogue_index < _dialogue_lines.size() else ""
	var target: Node = _dialogue_speaker_nodes.get(speaker)
	if target == null:
		target = get_tree().get_first_node_in_group("player")
	if target == null:
		return
	var screen_pos = get_viewport().get_canvas_transform() * (target.global_position + DIALOGUE_WORLD_OFFSET)
	_dialogue_box.point_at(screen_pos)

# Full-screen flash for story beats (e.g. the Stone Being's power grant) —
# sits above the dialogue box on its own layer so it can fire independently
# of whether a dialogue line is currently up.
func _setup_flash_overlay() -> void:
	var layer = CanvasLayer.new()
	layer.layer = 31
	add_child(layer)
	_flash_overlay = ColorRect.new()
	_flash_overlay.color = Color(1, 1, 1, 0)
	_flash_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_flash_overlay)

# Fades the overlay in then out over `duration` total. Await this to block
# a cutscene script until the flash has fully finished.
func flash_screen(duration: float = 0.3, color: Color = Color.WHITE) -> void:
	var tween = create_tween()
	var flash_color = Color(color.r, color.g, color.b, 0.85)
	tween.tween_property(_flash_overlay, "color", flash_color, duration * 0.35)
	tween.tween_property(_flash_overlay, "color", Color(color.r, color.g, color.b, 0.0), duration * 0.65)
	await tween.finished

# A static stone sign for system tips (e.g. "Press {scout_glint} to make
# Glint scout") — sits top-center of the screen and deliberately does NOT
# advance on Space/Enter/Click. Callers decide when it closes (e.g. only once
# a specific input like scout_glint has actually fired), via hide_prompt().
# Characters talking use show_dialogue()/the dialogue box instead — this is
# only for system tips.
func _setup_prompt_box() -> void:
	_prompt_box = preload("res://assets/ui_windows/system_hint/system_hint.tscn").instantiate()
	_prompt_box.visible = false
	_dialogue_layer.add_child(_prompt_box)

# id: optional ownership tag. Two callers can both use the shared prompt box
# without one's hide_prompt() clobbering the other's prompt if a second
# show_prompt() has already taken it over in between (e.g. the scout-tutorial
# prompt and the "press X again" hint firing back-to-back off the same
# scout_glint press).
# Wrap a key name in { } (e.g. "Press {scout_glint} to scout") to show the
# actual key bound to that input action — see system_hint.gd.
func show_prompt(text: String, id: String = "") -> void:
	_prompt_id = id
	_prompt_active = true
	_prompt_box.show_hint(text)

# id: pass the same tag show_prompt() was called with — only closes if that
# prompt is still the one showing. Omit (default "") to force-close whatever
# is up regardless of owner, e.g. on death.
func hide_prompt(id: String = "") -> void:
	if id != "" and id != _prompt_id:
		return
	_prompt_active = false
	_prompt_box.hide_hint()

func _advance_dialogue() -> void:
	_dialogue_index += 1
	if _dialogue_index >= _dialogue_lines.size():
		_close_dialogue_box()
	else:
		_display_current_dialogue_line()
		_update_dialogue_position()
		_update_dialogue_position()

# Shared end-of-sequence cleanup — same steps _advance_dialogue() ran inline
# when it reached the last line, now also reused by the skip button to force
# a currently-open box closed immediately instead of waiting for the player
# to click through every remaining line.
func _close_dialogue_box() -> void:
	_dialogue_active = false
	_dialogue_box.visible = false
	if _dialogue_was_blocking:
		GameData.in_cutscene = false
	dialogue_finished.emit()

func _setup_skip_button() -> void:
	_skip_button = Button.new()
	_skip_button.text = "Skip ▶"
	_skip_button.anchor_left = 1.0
	_skip_button.anchor_right = 1.0
	_skip_button.offset_left = -90.0
	_skip_button.offset_right = -10.0
	_skip_button.offset_top = 10.0
	_skip_button.offset_bottom = 38.0
	_skip_button.visible = false
	_skip_button.pressed.connect(_on_skip_button_pressed)
	_dialogue_layer.add_child(_skip_button)

func _on_skip_button_pressed() -> void:
	skip_requested = true
	if _dialogue_active:
		_close_dialogue_box()
	hide_skip_button()

# Call at the start of a skippable cutscene; the calling script must check
# skip_requested after each of its own await points and jump straight to its
# own finalize step when it's true. Call hide_skip_button() again once the
# sequence actually ends (skipped or not) — this doesn't auto-hide itself
# except on the skip press.
func show_skip_button() -> void:
	skip_requested = false
	_skip_button.visible = true

func hide_skip_button() -> void:
	_skip_button.visible = false

func _setup_danger_sense_overlay() -> void:
	var canvas = CanvasLayer.new()
	canvas.layer = 15
	add_child(canvas)
	_gameplay_layers.append(canvas)
	_danger_sense_overlay = ColorRect.new()
	_danger_sense_overlay.color = Color(0.95, 0.85, 0.15, 0.0)
	_danger_sense_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_danger_sense_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(_danger_sense_overlay)

# Fades a yellow full-screen tint in, holds it, then fades out over `duration`.
func flash_danger_sense_overlay(duration: float) -> void:
	if _danger_sense_overlay == null:
		return
	if _danger_sense_tween != null and _danger_sense_tween.is_valid():
		_danger_sense_tween.kill()
	_danger_sense_tween = create_tween()
	_danger_sense_tween.tween_property(_danger_sense_overlay, "color:a", 0.25, 0.15)
	_danger_sense_tween.tween_interval(max(0.0, duration - 0.55))
	_danger_sense_tween.tween_property(_danger_sense_overlay, "color:a", 0.0, 0.4)

# Red border that fades inward from the screen edges — flashes whenever
# Elana takes a landed hit (elana.gd's take_damage()), on its own high
# CanvasLayer so it's visible over every other window (inventory, skill
# tree, etc.), same reasoning as the debug/flash overlays above. Layer 45
# sits above every normal UI window (big windows are 10-26, dialogue/
# options/story-flash are 30-31) but below the dev-only debug text (50).
func _setup_damage_vignette_overlay() -> void:
	var canvas = CanvasLayer.new()
	canvas.layer = 45
	add_child(canvas)
	_gameplay_layers.append(canvas)
	_damage_vignette_overlay = ColorRect.new()
	_damage_vignette_overlay.color = Color(0, 0, 0, 0)
	_damage_vignette_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_damage_vignette_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://damage_vignette.gdshader")
	_damage_vignette_overlay.material = mat
	canvas.add_child(_damage_vignette_overlay)

# Flashes the border to full strength, then fades it back out over duration.
# Killing/restarting the tween (rather than letting two overlap) means a
# fast follow-up hit restarts the flash at full strength instead of fighting
# a fade already in progress.
func flash_damage_vignette(duration: float = 0.5) -> void:
	if _damage_vignette_overlay == null:
		return
	if _damage_vignette_tween != null and _damage_vignette_tween.is_valid():
		_damage_vignette_tween.kill()
	var mat: ShaderMaterial = _damage_vignette_overlay.material
	mat.set_shader_parameter("intensity", 1.0)
	_damage_vignette_tween = create_tween()
	_damage_vignette_tween.tween_method(
		func(v): mat.set_shader_parameter("intensity", v), 1.0, 0.0, duration)

func set_hud_visible(show: bool) -> void:
	_hud_visible = show
	for layer in _gameplay_layers:
		layer.visible = show

func _make_toggle_button(text: String, pos: Vector2, callback: Callable) -> Button:
	var btn = Button.new()
	btn.text = text
	btn.position = pos
	btn.size = Vector2(110, 20)
	btn.add_theme_font_size_override("font_size", 12)
	btn.focus_mode = Control.FOCUS_NONE
	btn.pressed.connect(callback)
	return btn

# Builds a small bottom-HUD ability indicator (locked/cooldown/ready-pulse box).
# offset_left positions it; each box is 48px wide, same row as the others.
# Frame (static) + TextureProgressBar fill (native left-to-right reveal,
# driven by .value/.max_value instead of manually resizing a ColorRect) + a
# small bright "tip" sprite repositioned every frame at the fill's current
# leading edge. `fill_inset` is the fill texture's own top-left offset
# relative to the frame's top-left (all three of these bars use the same
# 4,4 inset between their frame art and fill art).
func _make_bar(empty_path: String, fill_path: String, tip_path: String) -> Dictionary:
	var bg = TextureRect.new()
	bg.texture = _ui_tex(empty_path)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE

	var fill = TextureProgressBar.new()
	fill.texture_progress = _ui_tex(fill_path)
	fill.fill_mode = TextureProgressBar.FILL_LEFT_TO_RIGHT
	fill.min_value = 0.0
	fill.max_value = 1.0
	fill.step = 0.001
	fill.position = Vector2(4, 4)
	fill.size = fill.texture_progress.get_size()
	fill.nine_patch_stretch = false
	bg.add_child(fill)

	var tip = TextureRect.new()
	tip.texture = _ui_tex(tip_path)
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(tip)

	return {"bg": bg, "fill": fill, "tip": tip}

# Repositions a bar's tip sprite at the fill's current leading (right) edge —
# called every frame alongside whatever sets fill.value.
func _update_bar_tip(fill: TextureProgressBar, tip: TextureRect) -> void:
	var ratio: float = fill.value / fill.max_value if fill.max_value > 0.0 else 0.0
	tip.position = fill.position + Vector2(fill.size.x * ratio - tip.texture.get_size().x, 0)
	tip.visible = ratio > 0.0

func _make_cooldown_box(offset_left: float, prefix: String) -> Dictionary:
	var box = Control.new()
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.offset_left = offset_left
	box.offset_top = 106
	box.offset_right = offset_left + 48
	box.offset_bottom = 154

	var icon = TextureRect.new()
	icon.texture = _ui_tex("03_abilities/%s_locked.png" % prefix)
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(icon)

	# Countdown-seconds overlay only — the art itself already has the
	# ability's own lettering/READY text baked in for the other two states.
	var label = Label.new()
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 3)
	box.add_child(label)
	return {"box": box, "label": label, "style": icon}

# Refreshes a cooldown box into one of 3 states: locked, counting down, or a
# 2-frame pulsing "ready" glow (ready_1/ready_2 alternate on a timer).
func _update_cooldown_box(icon: TextureRect, label: Label, prefix: String, unlocked: bool, cooldown: float) -> void:
	if not unlocked:
		icon.texture = _ui_tex("03_abilities/%s_locked.png" % prefix)
		label.text = ""
	elif cooldown <= 0.0:
		var frame = "1" if int(Time.get_ticks_msec() / 400) % 2 == 0 else "2"
		icon.texture = _ui_tex("03_abilities/%s_ready_%s.png" % [prefix, frame])
		label.text = ""
	else:
		icon.texture = _ui_tex("03_abilities/%s_cooldown.png" % prefix)
		label.text = "%d" % int(ceil(cooldown))

func _update_toggle_button_glow(style: StyleBoxFlat, lit: bool) -> void:
	if lit:
		var pulse = 0.75 + 0.25 * sin(Time.get_ticks_msec() / 200.0)
		style.border_color = Color(0.95, 0.85, 0.3, pulse)
		style.set_border_width_all(2)
	else:
		style.border_color = Color(0.32, 0.32, 0.44)
		style.set_border_width_all(1)

# Same idea as _update_toggle_button_glow() but for the textured M/V/H/C/G/K/I
# buttons — no StyleBoxFlat border to pulse anymore, so this tints the
# button's own modulate toward gold instead.
func _update_button_modulate_glow(btn: CanvasItem, lit: bool) -> void:
	if lit:
		var pulse = 0.75 + 0.25 * sin(Time.get_ticks_msec() / 200.0)
		btn.modulate = Color(1.0, 0.92, 0.55).lerp(Color.WHITE, 1.0 - pulse)
	else:
		btn.modulate = Color.WHITE

# assets/effects_update README part 2 — "Elana and Glint skill tree buttons
# on the HUD" row of its Sparkles table. Every image here is already 4x
# (see assets/ui_windows/hud/README.md), so pixel_size is 4 like the rest
# of that table's HUD/skill-tree entries. Added as a plain child, after the
# button's own texture, so it draws on top without taking mouse input
# (Sparkles is a Node2D, not a Control — it never participates in the
# button's own click handling).
func _make_button_sparkles(btn: TextureButton) -> Sparkles:
	var s := Sparkles.new()
	s.glow = true
	s.amount = 4
	s.area = Rect2(0, 0, 14, 14)
	s.pixel_size = 4.0
	s.on = false
	btn.add_child(s)
	return s

func _setup_toggles():
	var canvas = CanvasLayer.new()
	canvas.layer = 10
	add_child(canvas)
	_gameplay_layers.append(canvas)
	_dev_toggle_canvas = canvas

	wall_jump_button = _make_toggle_button(
		"Wall Jump: ON" if GameData.wall_jump_enabled else "Wall Jump: OFF",
		Vector2(10, 10), _on_wall_jump_toggled)
	canvas.add_child(wall_jump_button)

	double_jump_button = _make_toggle_button(
		"Double Jump: ON" if GameData.double_jump_enabled else "Double Jump: OFF",
		Vector2(10, 34), _on_double_jump_toggled)
	canvas.add_child(double_jump_button)

	hp_bars_button = _make_toggle_button(
		"HP Bars: ON" if GameData.show_hp_bars else "HP Bars: OFF",
		Vector2(10, 58), _on_hp_bars_toggled)
	canvas.add_child(hp_bars_button)

	dodge_button = _make_toggle_button(
		"Dodge Roll: ON" if GameData.dodge_enabled else "Dodge Roll: OFF",
		Vector2(10, 82), _on_dodge_toggled)
	canvas.add_child(dodge_button)

	air_dash_button = _make_toggle_button(
		"Air Dash: ON" if GameData.air_dash_enabled else "Air Dash: OFF",
		Vector2(10, 106), _on_air_dash_toggled)
	canvas.add_child(air_dash_button)

	item_cooldown_button = _make_toggle_button(
		"Item Cooldown: ON" if GameData.item_use_cooldown_enabled else "Item Cooldown: OFF",
		Vector2(10, 130), _on_item_cooldown_toggled)
	canvas.add_child(item_cooldown_button)

	canvas.add_child(_make_toggle_button("Fill Herbs (Dev)", Vector2(10, 154), _on_fill_herbs))
	canvas.add_child(_make_toggle_button("Fill Ores (Dev)", Vector2(10, 178), _on_fill_ores))
	canvas.add_child(_make_toggle_button("Give SP +10 (Dev)", Vector2(10, 202), func(): GameData.sp += 10))
	canvas.add_child(_make_toggle_button("Glint SP +10 (Dev)", Vector2(10, 226), func(): GameData.glint_sp += 10))

	elemander_pads_button = _make_toggle_button(
		"Elemander Pads: ON" if GameData.elemander_pads_unlocked else "Elemander Pads: OFF",
		Vector2(10, 250), _on_elemander_pads_toggled)
	canvas.add_child(elemander_pads_button)

	golden_cloak_button = _make_toggle_button(
		"Golden Cloak: ON" if GameData.golden_cloak_unlocked else "Golden Cloak: OFF",
		Vector2(10, 274), _on_golden_cloak_toggled)
	canvas.add_child(golden_cloak_button)

	hollowscale_button = _make_toggle_button(
		"Hollowscale: ON" if GameData.hollowscale_unlocked else "Hollowscale: OFF",
		Vector2(10, 298), _on_hollowscale_toggled)
	canvas.add_child(hollowscale_button)

	danger_sense_button = _make_toggle_button(
		"Danger Sense: ON" if GameData.danger_sense_unlocked else "Danger Sense: OFF",
		Vector2(10, 322), _on_danger_sense_toggled)
	canvas.add_child(danger_sense_button)

	reset_cooldowns_button = _make_toggle_button(
		"No Cooldowns: ON" if GameData.dev_no_cooldowns else "No Cooldowns: OFF",
		Vector2(10, 346), _on_reset_cooldowns_toggled)
	canvas.add_child(reset_cooldowns_button)

	canvas.add_child(_make_toggle_button("Give Respecs (Dev)", Vector2(10, 370), _on_give_respecs))
	canvas.add_child(_make_toggle_button("Max All Skills (Dev)", Vector2(10, 394), _on_max_all_skills))
	canvas.add_child(_make_toggle_button("Max Level 100 (Dev)", Vector2(10, 418), _on_max_level))

	fixed_zoom_button = _make_toggle_button(
		"Zoom 1x: ON" if GameData.dev_fixed_zoom_1x else "Zoom 1x: OFF",
		Vector2(10, 442), _on_fixed_zoom_toggled)
	canvas.add_child(fixed_zoom_button)

	screen_shake_button = _make_toggle_button(
		"Screen Shake: ON" if GameData.screen_shake_enabled else "Screen Shake: OFF",
		Vector2(10, 466), _on_screen_shake_toggled)
	canvas.add_child(screen_shake_button)

	canvas.add_child(_make_toggle_button("Level Up (Dev)", Vector2(10, 490), _on_level_up))

	ant_queen_buff_button = _make_toggle_button(
		"Ant Queen Buff: ON" if GameData.ant_queen_defeated else "Ant Queen Buff: OFF",
		Vector2(10, 514), _on_ant_queen_buff_toggled)
	canvas.add_child(ant_queen_buff_button)

	canvas.add_child(_make_toggle_button("Reset to Lvl 1 (Dev)", Vector2(10, 538), _on_reset_to_level_1))

	fixed_zoom_0_1x_button = _make_toggle_button(
		"Zoom 0.1x: ON" if GameData.dev_fixed_zoom_0_1x else "Zoom 0.1x: OFF",
		Vector2(10, 562), _on_fixed_zoom_0_1x_toggled)
	canvas.add_child(fixed_zoom_0_1x_button)

	voltangler_buff_button = _make_toggle_button(
		"Voltangler Buff: ON" if GameData.voltangler_defeated else "Voltangler Buff: OFF",
		Vector2(10, 586), _on_voltangler_buff_toggled)
	canvas.add_child(voltangler_buff_button)

	cobblecroak_buff_button = _make_toggle_button(
		"Cobblecroak Buff: ON" if GameData.cobblecroak_defeated else "Cobblecroak Buff: OFF",
		Vector2(10, 610), _on_cobblecroak_buff_toggled)
	canvas.add_child(cobblecroak_buff_button)

	show_hitboxes_button = _make_toggle_button(
		"Show Hitboxes: ON" if GameData.dev_show_hitboxes else "Show Hitboxes: OFF",
		Vector2(10, 634), _on_show_hitboxes_toggled)
	canvas.add_child(show_hitboxes_button)

	show_dev_logs_button = _make_toggle_button(
		"Show Dev Logs: ON" if GameData.dev_show_logs else "Show Dev Logs: OFF",
		Vector2(10, 658), _on_show_dev_logs_toggled)
	canvas.add_child(show_dev_logs_button)

	canvas.add_child(_make_toggle_button("Unlock Bestiary (Dev)", Vector2(10, 682), _on_unlock_bestiary))

# Marks every monster/boss/item/herb/ore as discovered so the Items & Monsters
# and Herbs & Ores books can be tested fully populated without playing through
# every real discovery trigger. Golden Cloak/Hollowscale included too — no
# acquisition trigger exists for either yet, so this is the only way to see
# their found state in the book at all right now.
func _on_unlock_bestiary():
	for monster_id in MonsterData.MONSTER_REGISTRY.keys():
		GameData.discovered_monsters[monster_id] = true
	for item_id in ItemSlot.ITEM_NAMES.keys():
		GameData.seen_items[item_id] = true
	GameData.ant_queen_defeated = true
	GameData.voltangler_defeated = true
	GameData.cobblecroak_defeated = true
	GameData.elemental_golem_defeated = true
	GameData.danger_sense_unlocked = true
	GameData.elemander_pads_unlocked = true
	GameData.golden_cloak_unlocked = true
	GameData.hollowscale_unlocked = true
	if item_monster_dex_open:
		_refresh_item_monster_dex()
	if herb_ore_dex_open:
		_refresh_herb_ore_dex()
	_refresh_character_buffs()

func _on_give_respecs():
	GameData.add_item("respecElana")
	GameData.add_item("respecGlint")
	refresh_slots()

func _on_max_all_skills():
	GameData.dev_max_all_skills()
	_refresh_skill_tree()
	_refresh_glint_skill_tree()

# Inverse of _on_max_all_skills()/_on_max_level() — back to level 1 with
# every skill point unspent. Same UI refresh calls as _on_max_all_skills()
# since the skill trees' button states need to reflect the now-zeroed levels.
func _on_reset_to_level_1():
	GameData.dev_reset_to_level_1()
	_refresh_skill_tree()
	_refresh_glint_skill_tree()

func _on_max_level():
	GameData.dev_set_max_level()

# Unlike _on_max_level()'s straight-to-100 cheat loop, this goes through
# the real gain_xp() path for exactly one level — same SP/max_hp rewards a
# real level-up grants, useful for testing that flow specifically without
# jumping the whole way to 100.
func _on_level_up():
	GameData.gain_xp(GameData.xp_to_next() - GameData.xp)

func _on_fill_herbs():
	for herb in ["herbElementalFire", "herbElementalFrost", "herbElementalElec", "herbAgility", "herbHeal", "herbPower"]:
		for i in 2:
			GameData.add_item(herb)
	refresh_slots()

func _on_fill_ores():
	for ore_id in GameData.ORE_REGISTRY.keys():
		for i in 2:
			GameData.add_item(ore_id)
	refresh_slots()

func _on_herb_icon_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		GameData.cancel_herb()

func _on_ore_icon_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		GameData.cancel_ore()

func _on_wall_jump_toggled():
	GameData.wall_jump_enabled = not GameData.wall_jump_enabled
	wall_jump_button.text = "Wall Jump: ON" if GameData.wall_jump_enabled else "Wall Jump: OFF"

func _on_double_jump_toggled():
	GameData.double_jump_enabled = not GameData.double_jump_enabled
	double_jump_button.text = "Double Jump: ON" if GameData.double_jump_enabled else "Double Jump: OFF"

func _on_hp_bars_toggled():
	GameData.show_hp_bars = not GameData.show_hp_bars
	hp_bars_button.text = "HP Bars: ON" if GameData.show_hp_bars else "HP Bars: OFF"

func _on_dodge_toggled():
	GameData.dodge_enabled = not GameData.dodge_enabled
	dodge_button.text = "Dodge Roll: ON" if GameData.dodge_enabled else "Dodge Roll: OFF"

func _on_item_cooldown_toggled():
	GameData.item_use_cooldown_enabled = not GameData.item_use_cooldown_enabled
	item_cooldown_button.text = "Item Cooldown: ON" if GameData.item_use_cooldown_enabled else "Item Cooldown: OFF"

func _on_air_dash_toggled():
	GameData.air_dash_enabled = not GameData.air_dash_enabled
	air_dash_button.text = "Air Dash: ON" if GameData.air_dash_enabled else "Air Dash: OFF"

func _on_elemander_pads_toggled():
	GameData.elemander_pads_unlocked = not GameData.elemander_pads_unlocked
	elemander_pads_button.text = "Elemander Pads: ON" if GameData.elemander_pads_unlocked else "Elemander Pads: OFF"

func _on_golden_cloak_toggled():
	GameData.golden_cloak_unlocked = not GameData.golden_cloak_unlocked
	golden_cloak_button.text = "Golden Cloak: ON" if GameData.golden_cloak_unlocked else "Golden Cloak: OFF"

func _on_hollowscale_toggled():
	GameData.hollowscale_unlocked = not GameData.hollowscale_unlocked
	hollowscale_button.text = "Hollowscale: ON" if GameData.hollowscale_unlocked else "Hollowscale: OFF"

func _on_danger_sense_toggled():
	GameData.danger_sense_unlocked = not GameData.danger_sense_unlocked
	danger_sense_button.text = "Danger Sense: ON" if GameData.danger_sense_unlocked else "Danger Sense: OFF"

# Ant Queen's death reward — +50% reduction to hazard damage (spikes, vine
# thorns, Hollowfang's falling rocks) — see elana.gd's take_damage() and
# GameData.HAZARD_DAMAGE_REDUCTION. Same dev-toggle pattern as the other
# boss blessings above, for testing without actually killing her first.
func _on_ant_queen_buff_toggled():
	GameData.ant_queen_defeated = not GameData.ant_queen_defeated
	ant_queen_buff_button.text = "Ant Queen Buff: ON" if GameData.ant_queen_defeated else "Ant Queen Buff: OFF"

# Voltangler's death reward — 1% max_hp/sec passive heal while touching
# water — see elana.gd's _tick_passives() and GameData.voltangler_defeated's
# own comment. Same dev-toggle pattern as the other boss blessings above.
func _on_voltangler_buff_toggled():
	GameData.voltangler_defeated = not GameData.voltangler_defeated
	voltangler_buff_button.text = "Voltangler Buff: ON" if GameData.voltangler_defeated else "Voltangler Buff: OFF"

# Cobblecroak's death reward — permanent jump height increase — see
# GameData.cobblecroak_defeated / get_jump_mult()'s own comments.
func _on_cobblecroak_buff_toggled():
	GameData.cobblecroak_defeated = not GameData.cobblecroak_defeated
	cobblecroak_buff_button.text = "Cobblecroak Buff: ON" if GameData.cobblecroak_defeated else "Cobblecroak Buff: OFF"

func _on_reset_cooldowns_toggled():
	GameData.dev_no_cooldowns = not GameData.dev_no_cooldowns
	reset_cooldowns_button.text = "No Cooldowns: ON" if GameData.dev_no_cooldowns else "No Cooldowns: OFF"

func _on_show_hitboxes_toggled():
	GameData.dev_show_hitboxes = not GameData.dev_show_hitboxes
	show_hitboxes_button.text = "Show Hitboxes: ON" if GameData.dev_show_hitboxes else "Show Hitboxes: OFF"

func _on_show_dev_logs_toggled():
	GameData.dev_show_logs = not GameData.dev_show_logs
	show_dev_logs_button.text = "Show Dev Logs: ON" if GameData.dev_show_logs else "Show Dev Logs: OFF"

func _on_fixed_zoom_toggled():
	GameData.dev_fixed_zoom_1x = not GameData.dev_fixed_zoom_1x
	fixed_zoom_button.text = "Zoom 1x: ON" if GameData.dev_fixed_zoom_1x else "Zoom 1x: OFF"
	# Mutually exclusive with the 0.1x toggle (2026-08-22) -- both flip
	# elana.gd's camera zoom into a fixed debug value, so leaving both on
	# would just mean whichever _update_camera_zoom() checks first silently
	# wins; turning the other off here keeps the button labels honest.
	if GameData.dev_fixed_zoom_1x and GameData.dev_fixed_zoom_0_1x:
		GameData.dev_fixed_zoom_0_1x = false
		fixed_zoom_0_1x_button.text = "Zoom 0.1x: OFF"

func _on_fixed_zoom_0_1x_toggled():
	GameData.dev_fixed_zoom_0_1x = not GameData.dev_fixed_zoom_0_1x
	fixed_zoom_0_1x_button.text = "Zoom 0.1x: ON" if GameData.dev_fixed_zoom_0_1x else "Zoom 0.1x: OFF"
	if GameData.dev_fixed_zoom_0_1x and GameData.dev_fixed_zoom_1x:
		GameData.dev_fixed_zoom_1x = false
		fixed_zoom_button.text = "Zoom 1x: OFF"

func _on_screen_shake_toggled():
	GameData.screen_shake_enabled = not GameData.screen_shake_enabled
	screen_shake_button.text = "Screen Shake: ON" if GameData.screen_shake_enabled else "Screen Shake: OFF"

# On-first-consume popup — same shared system-tip stone sign show_prompt()
# uses, held for ITEM_TOOLTIP_DURATION seconds then auto-dismissed. Shares
# the id-ownership rules those other callers rely on: if a real system hint
# (e.g. a pickup prompt) takes the sign over before this timer runs out, the
# hide_prompt() below is correctly a no-op instead of clobbering it.
func _show_item_tooltip(item_id: String) -> void:
	if not CONSUME_TOOLTIP_TEXT.has(item_id):
		return
	show_prompt(CONSUME_TOOLTIP_TEXT[item_id], "item_tooltip")
	await get_tree().create_timer(ITEM_TOOLTIP_DURATION).timeout
	hide_prompt("item_tooltip")

func _setup_bottom_hud():
	var slot_size = 56
	var slot_gap = 4
	var num_slots = 10
	var total_slots_width = num_slots * slot_size + (num_slots - 1) * slot_gap
	var panel_height = 180

	var hud_layer = CanvasLayer.new()
	hud_layer.layer = 5
	add_child(hud_layer)
	_gameplay_layers.append(hud_layer)

	# Full-width solid backing behind the panel art — panel_background.png is
	# only 1480px wide (the 220px margins on each side were always empty),
	# so without this the actual game world shows through there instead of
	# a clean edge. Barely noticeable while the world was dark; glaring now
	# that the cave itself reads brown.
	var full_width_backing = ColorRect.new()
	full_width_backing.color = Color(0.08, 0.07, 0.07, 1.0)
	full_width_backing.anchor_left = 0.0
	full_width_backing.anchor_right = 1.0
	full_width_backing.anchor_top = 1.0
	full_width_backing.anchor_bottom = 1.0
	full_width_backing.offset_top = -panel_height
	full_width_backing.offset_bottom = 0
	hud_layer.add_child(full_width_backing)

	var panel = TextureRect.new()
	panel.texture = _ui_tex("01_panel/panel_background.png")
	panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	panel.stretch_mode = TextureRect.STRETCH_SCALE
	panel.anchor_left = 0.0
	panel.anchor_right = 1.0
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 220
	panel.offset_right = -220
	panel.offset_top = -panel_height
	panel.offset_bottom = 0
	hud_layer.add_child(panel)

	# All content below is added to this instead of panel directly — shifts
	# everything down 2px without shrinking the panel_background art itself
	# (user explicit: content should move, not the container).
	var content_layer = Control.new()
	content_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	content_layer.offset_top = 2
	panel.add_child(content_layer)

	# Minimap (bottom-left) — same ink/paper style and tile data as the big
	# map window (assets/ui_windows/map/map.tscn): both are fed from the same
	# _full_map_known_kinds cache (see _rebuild_full_map()/_update_full_map())
	# so they never drift apart. No moleman/ritual icon markers any more —
	# minimap.tscn doesn't support them (too small/cluttered at this size),
	# and the new asset pack's own README doesn't ask for them.
	_minimap_window = preload("res://assets/ui_windows/hud/minimap.tscn").instantiate()
	_minimap_window.offset_left = 6
	_minimap_window.offset_top = 6
	_minimap_window.offset_right = 154
	_minimap_window.offset_bottom = 154
	content_layer.add_child(_minimap_window)

	# Expand arrow under the minimap — opens the same full map the M button
	# does (the paired expand/collapse art implies "make the minimap bigger",
	# and the full map screen already IS that bigger view).
	var expand_btn = TextureButton.new()
	expand_btn.focus_mode = Control.FOCUS_NONE
	expand_btn.texture_normal = load("res://assets/ui_windows/hud/arrow_expand.png")
	expand_btn.texture_hover = load("res://assets/ui_windows/hud/arrow_expand_hover.png")
	expand_btn.ignore_texture_size = true
	expand_btn.stretch_mode = TextureButton.STRETCH_KEEP
	expand_btn.custom_minimum_size = expand_btn.texture_normal.get_size()
	expand_btn.position = Vector2(56, 162)
	expand_btn.pressed.connect(_toggle_full_map)
	content_layer.add_child(expand_btn)

	# Ability indicators — Last Stand, Hollowscale, Danger Sense, in a row.
	# Locked/grey until obtained, pulses when ready, counts down on cooldown.
	var ls = _make_cooldown_box(-298, "LS")
	_last_stand_box = ls["box"]
	_last_stand_label = ls["label"]
	_last_stand_style = ls["style"]
	content_layer.add_child(_last_stand_box)

	var hs = _make_cooldown_box(-246, "HS")
	_hollowscale_box = hs["box"]
	_hollowscale_label = hs["label"]
	_hollowscale_style = hs["style"]
	content_layer.add_child(_hollowscale_box)

	var ds = _make_cooldown_box(-194, "DS")
	_danger_sense_box = ds["box"]
	_danger_sense_label = ds["label"]
	_danger_sense_style = ds["style"]
	content_layer.add_child(_danger_sense_box)

	# Right column x — shared by the toggle buttons, the Glint stack counters,
	# and the SP badge below them, all anchored to the right of the quickslot bar.
	var right_col_x = total_slots_width / 2.0 + 14
	var right_col_width = 4 * slot_size + 3 * 6

	# Glint stack counters (Overcharge / Combo / Executioner) — moved below the
	# C/G/S/I toggle buttons (which occupy y=6..62) instead of near the minimap.
	var stack_box_bg = TextureRect.new()
	stack_box_bg.texture = _ui_tex("09_stack_labels/stack_box_blank.png")
	stack_box_bg.anchor_left = 0.5
	stack_box_bg.anchor_right = 0.5
	stack_box_bg.offset_left = right_col_x
	stack_box_bg.offset_top = 78
	stack_box_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content_layer.add_child(stack_box_bg)

	# Stack names used to be images with "OVERCHARGE"/"COMBO"/"EXECUTIONER"
	# baked into them — now plain Labels per the shared text rules, so they
	# use the same font/color system as everything else instead of their own
	# baked-in art.
	var miner_font = preload("res://assets/ui_windows/shared/miner_label.tres")
	for entry in [["oc", "OVERCHARGE", 2], ["cb", "COMBO", 26], ["ex", "EXECUTIONER", 50]]:
		var name_lbl = Label.new()
		name_lbl.text = entry[1]
		name_lbl.position = Vector2(2, entry[2])
		name_lbl.size = Vector2(172, 24)
		name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_override("font", miner_font)
		name_lbl.add_theme_font_size_override("font_size", 28)
		name_lbl.add_theme_color_override("font_color", Color(0.5412, 0.5059, 0.4784))
		stack_box_bg.add_child(name_lbl)
		var lbl = Label.new()
		lbl.text = "×0"
		lbl.position = Vector2(172, entry[2])
		lbl.size = Vector2(62, 24)
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_override("font", miner_font)
		lbl.add_theme_font_size_override("font_size", 28)
		lbl.add_theme_color_override("font_color", Color(0.5412, 0.5059, 0.4784))
		stack_box_bg.add_child(lbl)
		_stack_labels[entry[0]] = {"name": name_lbl, "label": lbl}


	# Dictionary/map toggle buttons (M = Map, V = Items & Monsters, H = Herbs
	# & Ores), left of the quickslot bar, mirroring the C/G/S/I row on the right.
	var left_dex_hbox = HBoxContainer.new()
	left_dex_hbox.add_theme_constant_override("separation", 6)
	left_dex_hbox.anchor_left = 0.5
	left_dex_hbox.offset_right = -total_slots_width / 2.0 - 14
	left_dex_hbox.offset_left = left_dex_hbox.offset_right - (3 * slot_size + 12)
	left_dex_hbox.offset_top = 6
	content_layer.add_child(left_dex_hbox)

	var full_map_btn = _make_textured_button(
		"05_buttons_left/M_map_normal.png", "05_buttons_left/M_map_hover.png",
		"05_buttons_left/M_map_pressed.png", "05_buttons_left/keys/key_M.png")
	full_map_btn.pressed.connect(_toggle_full_map)
	left_dex_hbox.add_child(full_map_btn)

	var item_monster_dex_btn = _make_textured_button(
		"05_buttons_left/V_items_monsters_normal.png", "05_buttons_left/V_items_monsters_hover.png",
		"05_buttons_left/V_items_monsters_pressed.png", "05_buttons_left/keys/key_V.png")
	item_monster_dex_btn.pressed.connect(_toggle_item_monster_dex)
	left_dex_hbox.add_child(item_monster_dex_btn)

	var herb_ore_dex_btn = _make_textured_button(
		"05_buttons_left/H_herbs_ores_normal.png", "05_buttons_left/H_herbs_ores_hover.png",
		"05_buttons_left/H_herbs_ores_pressed.png", "05_buttons_left/keys/key_H.png")
	herb_ore_dex_btn.pressed.connect(_toggle_herb_ore_dex)
	left_dex_hbox.add_child(herb_ore_dex_btn)

	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", slot_gap)
	hbox.anchor_left = 0.5
	hbox.offset_left = -total_slots_width / 2.0
	hbox.offset_top = 6
	content_layer.add_child(hbox)

	for i in range(num_slots):
		var slot = ItemSlot.new()
		slot.slot_index = i
		slot.slot_type = ItemSlot.SlotType.QUICKSLOT
		slot.custom_minimum_size = Vector2(slot_size, slot_size)
		hbox.add_child(slot)
		quickslot_slot_nodes.append(slot)
	quickslot_slot_nodes[selected_slot].set_selected(true)

	# Overlay toggle buttons (Character / Glint / Skill tree / Inventory), right of the quickslot bar
	var toggle_hbox = HBoxContainer.new()
	toggle_hbox.add_theme_constant_override("separation", 6)
	toggle_hbox.anchor_left = 0.5
	toggle_hbox.offset_left = right_col_x
	toggle_hbox.offset_top = 6
	content_layer.add_child(toggle_hbox)

	_char_toggle_btn = _make_hud_button("button_character", "06_buttons_right/keys/key_C.png")
	_char_toggle_btn.pressed.connect(_toggle_character_screen)
	toggle_hbox.add_child(_char_toggle_btn)

	_glint_toggle_btn = _make_hud_button("button_glint", "06_buttons_right/keys/key_G.png")
	_glint_toggle_btn.pressed.connect(_toggle_glint_skill_tree)
	toggle_hbox.add_child(_glint_toggle_btn)
	_glint_toggle_sparkles = _make_button_sparkles(_glint_toggle_btn)

	_skill_toggle_btn = _make_textured_button(
		"06_buttons_right/K_skill_tree_normal.png", "06_buttons_right/K_skill_tree_hover.png",
		"06_buttons_right/K_skill_tree_pressed.png", "06_buttons_right/keys/key_K.png")
	_skill_toggle_btn.pressed.connect(_toggle_skill_tree)
	toggle_hbox.add_child(_skill_toggle_btn)
	_skill_toggle_sparkles = _make_button_sparkles(_skill_toggle_btn)

	_inv_toggle_btn = _make_hud_button("button_inventory", "06_buttons_right/keys/key_I.png")
	_inv_toggle_btn.pressed.connect(_toggle_inventory)
	toggle_hbox.add_child(_inv_toggle_btn)

	var hp_bar = _make_bar("07_hp_bar/hp_empty.png", "07_hp_bar/hp_fill.png", "07_hp_bar/hp_fill_tip.png")
	hp_bg = hp_bar["bg"]
	hp_fill = hp_bar["fill"]
	_hp_fill_tip = hp_bar["tip"]
	hp_bg.anchor_left = 0.5
	hp_bg.anchor_right = 0.5
	hp_bg.anchor_top = 0.0
	hp_bg.anchor_bottom = 0.0
	hp_bg.offset_left = -total_slots_width / 2.0
	hp_bg.offset_right = total_slots_width / 2.0
	hp_bg.offset_top = 70
	hp_bg.offset_bottom = 88
	content_layer.add_child(hp_bg)

	# A sibling of hp_bg, not a child of it — the bar itself stays 18px tall
	# (unchanged, per the README: bars stay where they are, at the same
	# size), but this text is now 40px per the shared text rules, so it needs
	# its own taller box, floating centered over/above the thin bar.
	_hp_text = Label.new()
	_hp_text.anchor_left = 0.5
	_hp_text.anchor_right = 0.5
	_hp_text.offset_left = -total_slots_width / 2.0
	_hp_text.offset_right = total_slots_width / 2.0
	_hp_text.offset_top = 54
	_hp_text.offset_bottom = 94
	_hp_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hp_text.add_theme_font_size_override("font_size", 40)
	_hp_text.add_theme_font_override("font", preload("res://assets/ui_windows/shared/miner_label.tres"))
	_hp_text.add_theme_color_override("font_color", Color(1, 0.9412, 0.8118))
	_hp_text.add_theme_color_override("font_outline_color", Color(0.0706, 0.051, 0.0431))
	_hp_text.add_theme_constant_override("outline_size", 16)
	content_layer.add_child(_hp_text)

	# Uses the glint_hp_* art (not glint_shield_*) — that's the one slot
	# layout.txt actually gives a position for at this Y, even though our own
	# variable here tracks GameData.passive_shield_hp, not Glint's HP. The
	# glint_shield_* set is still in the asset pack unused if that mapping's
	# wrong and you meant it for something else.
	var shield_bar = _make_bar("08_glint_bar/glint_hp_empty.png", "08_glint_bar/glint_hp_fill.png", "08_glint_bar/glint_hp_fill_tip.png")
	_shield_bg = shield_bar["bg"]
	_shield_fill = shield_bar["fill"]
	_shield_fill_tip = shield_bar["tip"]
	_shield_bg.anchor_left = 0.5
	_shield_bg.anchor_right = 0.5
	_shield_bg.anchor_top = 0.0
	_shield_bg.anchor_bottom = 0.0
	_shield_bg.offset_left = -total_slots_width / 2.0
	_shield_bg.offset_right = total_slots_width / 2.0
	_shield_bg.offset_top = 92
	_shield_bg.offset_bottom = 104
	content_layer.add_child(_shield_bg)

	var xp_bar = _make_bar("13_xp_bar/xp_empty.png", "13_xp_bar/xp_fill.png", "13_xp_bar/xp_fill_tip.png")
	_xp_bg = xp_bar["bg"]
	_xp_fill = xp_bar["fill"]
	_xp_fill_tip = xp_bar["tip"]
	_xp_fill.position = Vector2(0, 0)
	_xp_bg.anchor_left = 0.0
	_xp_bg.anchor_right = 1.0
	_xp_bg.anchor_top = 1.0
	_xp_bg.anchor_bottom = 1.0
	_xp_bg.offset_top = -8
	_xp_bg.offset_bottom = 0
	hud_layer.add_child(_xp_bg)

	var level_tag_bg = TextureRect.new()
	level_tag_bg.texture = _ui_tex("14_level_label/level_tag_lv.png")
	level_tag_bg.anchor_top = 1.0
	level_tag_bg.anchor_bottom = 1.0
	level_tag_bg.offset_left = 6
	level_tag_bg.offset_top = -36
	level_tag_bg.offset_bottom = -8
	hud_layer.add_child(level_tag_bg)

	_level_label = Label.new()
	_level_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_level_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_level_label.offset_right = -8
	_level_label.add_theme_font_size_override("font_size", 15)
	_level_label.add_theme_color_override("font_color", Color(0.95, 0.9, 1.0))
	level_tag_bg.add_child(_level_label)

	# Herb/ore boxes — gauge.tscn (same component for both, id picks the art).
	# Right-edge-anchored same as before; widened 54->56px (native gauge
	# width) by extending the right edge only, so the left edge stays exactly
	# where it already matched the new asset's own reference position.
	_herb_gauge = preload("res://assets/ui_windows/hud/gauge.tscn").instantiate()
	_herb_gauge.anchor_left = 1.0
	_herb_gauge.anchor_right = 1.0
	_herb_gauge.offset_left = -120
	_herb_gauge.offset_right = -64
	_herb_gauge.gui_input.connect(_on_herb_icon_input)
	content_layer.add_child(_herb_gauge)

	_ore_gauge = preload("res://assets/ui_windows/hud/gauge.tscn").instantiate()
	_ore_gauge.anchor_left = 1.0
	_ore_gauge.anchor_right = 1.0
	_ore_gauge.offset_left = -60
	_ore_gauge.offset_right = -4
	_ore_gauge.gui_input.connect(_on_ore_icon_input)
	content_layer.add_child(_ore_gauge)

func _setup_top_hud() -> void:
	var layer = CanvasLayer.new()
	layer.layer = 5  # same layer as the bottom bar's own CanvasLayer, below every big window (inventory/map/pause are all 10+)
	add_child(layer)
	_gameplay_layers.append(layer)

	_area_name_window = preload("res://assets/ui_windows/top/area_name.tscn").instantiate()
	layer.add_child(_area_name_window)

	_pickups_window = preload("res://assets/ui_windows/top/pickups.tscn").instantiate()
	layer.add_child(_pickups_window)

	_boss_bar_window = preload("res://assets/ui_windows/top/boss_bar.tscn").instantiate()
	layer.add_child(_boss_bar_window)

# Shows/hides and fills the top-of-screen bar based on whether a
# "bosses"-group member is currently in the scene and alive — works for
# any future boss, not just Hollowfang, as long as it exposes hp/max_hp
# (every boss so far does, same convention as regular enemies). Only
# re-searches the group when the cached reference goes stale (dies/frees),
# not every single frame. Edge-triggered (show_boss()/hide_boss() only fire
# on the visible<->hidden transition, set_hp() every active frame) rather
# than calling show_boss() every frame, since that would restart its fade
# tween continuously.
func _update_boss_hp_bar() -> void:
	# Only shows once the boss-arena reveal cutscene has actually started
	# (GameData.boss_zoom_active, set by dialog_marker.gd's CAMERA_PAN
	# cutscene) — not just whenever a "bosses"-group member happens to
	# exist in the scene, which could be well before the player's even
	# supposed to have seen it yet. boss_zoom_active only clears via
	# reset_boss_camera() (boss death or player respawn), so hiding follows
	# the same lifecycle automatically.
	if not GameData.boss_zoom_active:
		_deactivate_boss_bar()
		return
	if _current_boss == null or not is_instance_valid(_current_boss):
		_current_boss = get_tree().get_first_node_in_group("bosses")
	if _current_boss == null or not is_instance_valid(_current_boss) or _current_boss.hp <= 0:
		_deactivate_boss_bar()
		return
	if not _boss_bar_active:
		# The boss bar takes over the top-center spot — don't let an area
		# name banner be mid-fade there when the fight starts.
		_area_name_window.hide_now()
		_boss_bar_window.show_boss(tr(_current_boss.name), _current_boss.hp, _current_boss.max_hp)
		_boss_bar_active = true
		_prompt_box.top_margin = 152
	else:
		_boss_bar_window.set_hp(_current_boss.hp)

func _deactivate_boss_bar() -> void:
	if _boss_bar_active:
		_boss_bar_window.hide_boss()
		_boss_bar_active = false
		_prompt_box.top_margin = 64

# Called by area_trigger.gd whenever she walks through one of its markers.
# Shows the banner on every genuine area change: moving between triggers
# that share the same area_name is a no-op (same area, different marker),
# but crossing into any other area always shows it again, even if she was
# just there a moment ago and the banner is still mid-animation --
# show_area() on the window itself kills any in-flight tween and restarts
# clean, so this always overrides whatever's currently showing. Place a
# trigger wherever a room's own area border actually is -- not tied to
# room/scene boundaries, so one big room can span multiple named areas, or
# several rooms can share one.
# GameData.current_area (not a local var) holds which area she's in, since
# it's saved/loaded with the rest of her progress -- without that, reloading
# a save would forget it and treat her very next re-crossing of an already-
# visited trigger as a brand new area change.
func show_area_name(area: String) -> void:
	if area == "" or area == GameData.current_area:
		return
	GameData.current_area = area
	_area_name_window.show_area(tr(area))

func add_pickup_note(item_id: String) -> void:
	var title := tr(ItemSlot.ITEM_NAMES.get(item_id, item_id))
	var icon: Texture2D
	if ItemSlot.ITEM_ICONS.has(item_id):
		icon = load(ItemSlot.ITEM_ICONS[item_id])
	else:
		icon = ItemSlot._flat_color_texture(ItemSlot.ITEM_COLORS.get(item_id, Color(0.5, 0.5, 0.5)))
	_pickups_window.add_pickup(title, icon, 1)

# Current room's explored-area overview — now the same ink-map look as the
# big map window, fed from the same tile-kind cache (_full_map_known_kinds)
# so the two never disagree. Unlike the full map, the minimap is always on
# screen (not opt-in via M), so the one-time full rebuild() now happens here,
# the first time a fog node is found, instead of waiting for the first time
# the big map is opened.
func _update_minimap() -> void:
	if _minimap_fog_node == null or not is_instance_valid(_minimap_fog_node):
		_minimap_fog_node = get_tree().get_first_node_in_group("fog_of_war")
	var elana = get_tree().get_first_node_in_group("player")
	if _minimap_fog_node == null or elana == null:
		return
	if not _full_map_built:
		_rebuild_full_map()
	var depth := int(max(0.0, elana.global_position.y) / 16.0)
	_minimap_window.set_depth("-%d m" % depth if depth > 0 else "0 m")
	_update_full_map(elana)

func _select_slot(idx: int):
	quickslot_slot_nodes[selected_slot].set_selected(false)
	selected_slot = idx
	quickslot_slot_nodes[selected_slot].set_selected(true)

func _setup_inventory():
	var layer = CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_gameplay_layers.append(layer)

	inventory_overlay = preload("res://assets/ui_windows/inventory/inventory.tscn").instantiate()
	layer.add_child(inventory_overlay)
	inventory_overlay.visible = false
	# No script on this scene (unlike the other 6 windows) — wire its close
	# button directly instead of listening for a close_pressed signal.
	inventory_overlay.get_node("CloseButton").pressed.connect(_toggle_inventory)

	# The scene's 25 "Slot<N>" children are bare placeholders (no icon/count/
	# drag-drop) — swap each for a real ItemSlot in the same GridContainer
	# slot, same approach as every other slot grid in the game.
	var grid: GridContainer = inventory_overlay.get_node("Slots")
	for child in grid.get_children():
		child.queue_free()
	for i in 25:
		var slot = ItemSlot.new()
		slot.slot_index = i
		slot.slot_type = ItemSlot.SlotType.INVENTORY
		slot.custom_minimum_size = Vector2(56, 56)
		grid.add_child(slot)
		inventory_slot_nodes.append(slot)

	# "ItemNotes" — whichever slot is currently hovered, refreshed live from
	# _process() (same hover-driven text this project already used for the
	# old inventory, just retargeted at the new scene's own Label).
	_inventory_desc_label = inventory_overlay.get_node("ItemNotes")

func refresh_slots() -> void:
	for slot in inventory_slot_nodes:
		slot.refresh()
	for slot in quickslot_slot_nodes:
		slot.refresh()

func _setup_character_screen():
	var layer = CanvasLayer.new()
	layer.layer = 21
	add_child(layer)
	_gameplay_layers.append(layer)

	char_overlay = preload("res://assets/ui_windows/character/character.tscn").instantiate()
	layer.add_child(char_overlay)
	char_overlay.visible = false
	char_overlay.close_pressed.connect(_toggle_character_screen)

	# Elana's real idle animation (same 2-frame loop used on the title
	# screen) instead of the scene's sample still frame — "Portrait" is a
	# TextureRect, so swap it for an AnimatedSprite2D.
	var portrait_placeholder: Node = char_overlay.get_node("Portrait")
	var frames := SpriteFrames.new()
	frames.add_animation("idle")
	frames.set_animation_loop("idle", true)
	frames.set_animation_speed("idle", 1.0)
	frames.add_frame("idle", load("res://elana_Sprites/normal_idle-1.png"))
	frames.add_frame("idle", load("res://elana_Sprites/normal_idle-2.png"))
	var portrait := AnimatedSprite2D.new()
	portrait.sprite_frames = frames
	portrait.animation = "idle"
	portrait.centered = false
	portrait.scale = Vector2(4, 4)
	portrait.position = portrait_placeholder.position
	portrait_placeholder.get_parent().add_child(portrait)
	portrait.play()
	portrait_placeholder.visible = false

	char_overlay.get_node("PlayerName").text = "Elana"

func refresh_character_screen() -> void:
	if char_overlay == null:
		return
	char_overlay.get_node("Level").text = str(GameData.level)
	char_overlay.set_xp(GameData.xp, GameData.xp_to_next())
	char_overlay.set_stat("max_hp", str(GameData.max_hp))
	char_overlay.set_stat("attack_dmg", str(int(float(GameData.get_attack_damage()) * GameData.damage_multiplier)))
	char_overlay.set_stat("magic_dmg", str(int(float(GameData.get_magic_damage()) * GameData.damage_multiplier)))
	var boosted_speed = GameData.base_speed * (1.0 + GameData.move_speed_herb_bonus / 100.0)
	char_overlay.set_stat("speed", "%.0f" % boosted_speed)
	var spd_total = min(GameData.attack_speed_stat + GameData.weapon_attack_speed + GameData.attack_speed_herb_bonus, 100)
	char_overlay.set_stat("attack_speed", "%.2fs" % max(0.05, abs(spd_total - 100.0) / 100.0))
	char_overlay.set_stat("hp_regen", "%.1f / sec" % (GameData.hp_regen + GameData.hp_regen_herb_bonus))
	char_overlay.set_stat("defense", str(GameData.get_defense()))
	char_overlay.set_stat("dodge_chance", "%.0f%%" % (GameData.dodge_chance * 100.0))
	var resist_element := ""
	if GameData.active_herb != null:
		match GameData.active_herb.item_id:
			"herbElementalFire": resist_element = "fire"
			"herbElementalFrost": resist_element = "frost"
			"herbElementalElec": resist_element = "elec"
	char_overlay.set_stat("elemental_resist", "%.0f%%" % (GameData.get_elemental_resist_for(resist_element) * 100.0))
	# Ant Queen's death reward — see elana.gd's take_damage() and
	# GameData.HAZARD_DAMAGE_REDUCTION. 0% until she's actually defeated
	# (or the dev toggle is flipped on).
	var hazard_resist_pct = GameData.HAZARD_DAMAGE_REDUCTION * 100.0 if GameData.ant_queen_defeated else 0.0
	char_overlay.set_stat("hazard_resist", "%.0f%%" % hazard_resist_pct)
	char_overlay.set_stat("crit_chance", "%.0f%%" % (GameData.glint_crit_chance * 100.0))
	char_overlay.set_stat("crit_damage", "%.2fx" % GameData.glint_crit_dmg_mult)

	_refresh_character_buffs()

# Buff ids fixed by the scene (character.tscn has exactly 7 rows) — matches
# assets/ui_windows/README.md's own list. Elemental Golem's buff is real
# (see codex_book Items tab) but isn't one of these 7 rows, so it has no
# home on this screen; found buffs show first, per the README.
const CHARACTER_BUFFS: Array = [
	["ant_queen", "Hazard Resist", "+50% hazard damage reduction", "ant_queen_defeated"],
	["voltangler", "Water Regen", "+1% max HP/sec near water", "voltangler_defeated"],
	["cobblecroak", "Jump Boost", "+50% jump height", "cobblecroak_defeated"],
	["danger_sense", "Danger Sense", "Slows nearby enemies", "danger_sense_unlocked"],
	["elemander_pads", "Elemander Pads", "Stick to walls indefinitely", "elemander_pads_unlocked"],
	["golden_cloak", "Golden Cloak", "Floating descent while holding jump", "golden_cloak_unlocked"],
	["hollowscale", "Hollowscale", "+15% armor, one-hit ward (10s cooldown)", "hollowscale_unlocked"],
]

func _refresh_character_buffs() -> void:
	var found: Array = []
	var not_found: Array = []
	for b in CHARACTER_BUFFS:
		(found if GameData.get(b[3]) else not_found).append(b)
	var ordered: Array = found + not_found
	char_overlay.get_node("BuffCount").text = "%d / %d" % [found.size(), CHARACTER_BUFFS.size()]
	for i in ordered.size():
		var b = ordered[i]
		char_overlay.set_buff(i + 1, b[0], b[1], b[2], found.has(b))

# Scales the leading "/lvl" number in a node's desc text by `rank` (e.g.
# "+15% max HP/lvl" at rank 2 -> "+30% max HP"). Descriptions without an
# explicit "/lvl" marker aren't safe to scale (not every number in them is a
# per-level rate), so those are returned unchanged.
func _format_scaled_value(desc: String, rank: int) -> String:
	if not desc.contains("per level"):
		return desc
	var regex := RegEx.new()
	regex.compile("[+-]?\\d+(\\.\\d+)?")
	var m := regex.search(desc)
	if not m:
		return desc
	var matched: String = m.get_string()
	var per_level: float = matched.to_float()
	var value: float = per_level * rank
	var sign: String = "+" if matched.begins_with("+") and value >= 0 else ""
	var value_str: String = sign + (String.num(value, 0) if is_equal_approx(value, round(value)) else String.num(value, 1))
	var result: String = desc.substr(0, m.get_start()) + value_str + desc.substr(m.get_end())
	# Strip "per level" wherever it falls (trailing, or mid-sentence like
	# Chain Lightning's) now that the value is a concrete total, not a rate.
	var cleanup := RegEx.new()
	cleanup.compile("\\s*per level\\s*")
	result = cleanup.sub(result, " ", true)
	return result.strip_edges()

# ── Skill trees (assets/ui_windows/elana_skill_tree, glint_skill_tree) ──────
# Both windows share the same skill_tree_view.gd script — only the data,
# scene path, and layer differ. The view owns all of the visuals (frames,
# icons, rank badges, connector lines via its own Links node); this side
# only ever calls set_skill()/select() and reacts to its 3 signals.
const SKILL_LOCKED = 0
const SKILL_CAN_LEARN = 1
const SKILL_LEARNED = 2

func _setup_skill_tree_window(scene_path: String, layer_num: int) -> Control:
	var layer = CanvasLayer.new()
	layer.layer = layer_num
	add_child(layer)
	_gameplay_layers.append(layer)
	var view: Control = load(scene_path).instantiate()
	layer.add_child(view)
	view.visible = false
	return view

func _refresh_skill_tree_view(view: Control, data: Dictionary, get_level: Callable, can_spend_fn: Callable) -> void:
	for id in data.keys():
		var node: Dictionary = data[id]
		var cur_lvl: int = get_level.call(id)
		var max_lvl: int = int(node["max_level"])
		var can_spend: bool = can_spend_fn.call(id)
		var state: int = SKILL_LEARNED if cur_lvl > 0 else (SKILL_CAN_LEARN if can_spend else SKILL_LOCKED)
		view.set_skill(id, state, cur_lvl, max_lvl, can_spend)

# Fills the 6 info-panel labels + InvestButton for whichever skill is
# selected, and moves the corner marks/big icon via the view's own select().
func _update_skill_tree_info(view: Control, selected_id: String, data: Dictionary, get_level: Callable, can_spend_fn: Callable) -> void:
	var invest_btn: TextureButton = view.get_node("InvestButton")
	if selected_id == "" or not data.has(selected_id):
		view.get_node("SkillName").text = "Select a node"
		view.get_node("SkillRank").text = ""
		view.get_node("SkillText").text = ""
		view.get_node("SkillNext").text = ""
		view.get_node("SkillNeeds").text = ""
		invest_btn.disabled = true
		return

	view.select(selected_id)
	var node: Dictionary = data[selected_id]
	var cur_lvl: int = get_level.call(selected_id)
	var max_lvl: int = int(node["max_level"])
	var is_skill: bool = node["type"] == "skill"
	var is_maxed: bool = cur_lvl >= max_lvl
	var can_spend: bool = can_spend_fn.call(selected_id)

	view.get_node("SkillName").text = node["name"]
	if is_maxed:
		view.get_node("SkillRank").text = "MAXED"
	elif is_skill:
		view.get_node("SkillRank").text = "UNLOCKED" if cur_lvl >= 1 else "LOCKED"
	else:
		view.get_node("SkillRank").text = "Rank %d / %d" % [cur_lvl, max_lvl]

	if is_skill:
		view.get_node("SkillText").text = node.get("desc", "")
		view.get_node("SkillNext").text = ""
	else:
		view.get_node("SkillText").text = _format_scaled_value(node.get("desc", ""), max(cur_lvl, 1))
		view.get_node("SkillNext").text = "" if is_maxed else "Next: %s" % _format_scaled_value(node.get("desc", ""), cur_lvl + 1)

	var prereq: String = node.get("prereq", "")
	if prereq == "":
		view.get_node("SkillNeeds").text = ""
	else:
		var prereq_name: String = data[prereq]["name"] if data.has(prereq) else prereq
		var prereq_met: bool = get_level.call(prereq) > 0
		view.get_node("SkillNeeds").text = "Needs: %s%s" % [prereq_name, "" if prereq_met else " (locked)"]

	invest_btn.disabled = is_maxed or not can_spend

func _setup_skill_tree():
	skill_overlay = _setup_skill_tree_window("res://assets/ui_windows/elana_skill_tree/elana_skill_tree.tscn", 22)
	skill_overlay.skill_pressed.connect(_on_skill_node_pressed)
	skill_overlay.invest_pressed.connect(_on_skill_invest_pressed)
	skill_overlay.close_pressed.connect(_toggle_skill_tree)
	_refresh_skill_tree()

func _on_skill_node_pressed(node_id: String) -> void:
	_skill_selected_node = node_id
	_refresh_skill_info_panel()

func _on_skill_invest_pressed() -> void:
	if _skill_selected_node == "" or not GameData.can_spend_skill_point(_skill_selected_node):
		return
	GameData.spend_skill_point(_skill_selected_node)
	_refresh_skill_tree()

func _refresh_skill_info_panel() -> void:
	_update_skill_tree_info(skill_overlay, _skill_selected_node, GameData.SKILL_TREE_DATA,
		GameData.get_skill_level, GameData.can_spend_skill_point)

func _refresh_skill_tree() -> void:
	skill_overlay.get_node("SkillPoints").text = "%d SP Available" % GameData.sp
	_refresh_skill_tree_view(skill_overlay, GameData.SKILL_TREE_DATA, GameData.get_skill_level, GameData.can_spend_skill_point)
	_refresh_skill_info_panel()

func _setup_glint_skill_tree():
	glint_skill_overlay = _setup_skill_tree_window("res://assets/ui_windows/glint_skill_tree/glint_skill_tree.tscn", 23)
	glint_skill_overlay.skill_pressed.connect(_on_glint_node_pressed)
	glint_skill_overlay.invest_pressed.connect(_on_glint_invest_pressed)
	glint_skill_overlay.close_pressed.connect(_toggle_glint_skill_tree)
	_refresh_glint_skill_tree()

func _on_glint_node_pressed(node_id: String) -> void:
	_glint_selected_node = node_id
	_refresh_glint_info_panel()

func _on_glint_invest_pressed() -> void:
	if _glint_selected_node == "" or not GameData.can_spend_glint_skill_point(_glint_selected_node):
		return
	GameData.spend_glint_skill_point(_glint_selected_node)
	_refresh_glint_skill_tree()

func _refresh_glint_info_panel() -> void:
	_update_skill_tree_info(glint_skill_overlay, _glint_selected_node, GameData.GLINT_SKILL_TREE_DATA,
		GameData.get_glint_skill_level, GameData.can_spend_glint_skill_point)

func _refresh_glint_skill_tree() -> void:
	glint_skill_overlay.get_node("SkillPoints").text = "%d SP Available" % GameData.glint_sp
	_refresh_skill_tree_view(glint_skill_overlay, GameData.GLINT_SKILL_TREE_DATA, GameData.get_glint_skill_level, GameData.can_spend_glint_skill_point)
	_refresh_glint_info_panel()

# ── Item/Monster & Herb/Ore books (assets/ui_windows/items_and_monsters,
# herbs_and_ores — both use shared/book_view.gd) ────────────────────────────
# Entries are rebuilt fresh each time a book opens (unlock state only
# changes on a hit/pickup event, not continuously) and cached in an Array so
# flipping pages doesn't rebuild anything.

# Scene tab id (plural, matches Tab_<id>_closed/_open node names) -> this
# project's own category key, and that category's left-page section title.
const ITEM_MONSTER_TAB_TO_CATEGORY = {"items": "item", "monsters": "monster", "bosses": "boss", "others": "other", "humans": "human"}
const ITEM_MONSTER_SECTION_NAMES = {"item": "ITEMS", "monster": "MONSTERS", "boss": "BOSSES", "other": "OTHERS", "human": "HUMANS"}
const HERB_ORE_TAB_TO_CATEGORY = {"herbs": "herb", "ores": "ore"}
const HERB_ORE_SECTION_NAMES = {"herb": "HERBS", "ore": "ORES"}

# Real per-sprite picture for the monsters/bosses that have one — generic
# shared-sprite monsters all point at the same stock texture, placeholder-
# only bosses (no sprite at all, just a ColorRect/polygon in their own
# scene) are left out entirely so the book shows an empty frame for them,
# per the art pack's own "if an entry has no sprite, leave the frame empty"
# rule.
const BOOK_MONSTER_PICTURES: Dictionary = {
	"mantrap": "res://mantrap-1.png",
	"spark_eel": "res://sparkEel1.png",
	"spark_jelly": "res://sparkJelly1.png",
	"flying_enemy": "res://enemy2-1.png", "crazed_bat": "res://enemy2-1.png",
	"healer_wisp": "res://enemy2-1.png", "ice_wisp": "res://enemy2-1.png",
	"spark_flies": "res://enemy2-1.png",
	"burrower": "res://enemy1-idle1.png", "ceiling_dropper": "res://enemy1-idle1.png",
	"ceiling_grabber": "res://enemy1-idle1.png", "charger": "res://enemy1-idle1.png",
	"exploder": "res://enemy1-idle1.png", "herb_mimic": "res://enemy1-idle1.png",
	"ice_slug": "res://enemy1-idle1.png", "lava_golem": "res://enemy1-idle1.png",
	"magma_slug": "res://enemy1-idle1.png", "pollen_puffer": "res://enemy1-idle1.png",
	"shield_bearer": "res://enemy1-idle1.png", "snap_vine": "res://enemy1-idle1.png",
	"splitter": "res://enemy1-idle1.png", "fire_plant_spitter": "res://enemy1-idle1.png",
	"ice_plant_spitter": "res://enemy1-idle1.png", "seed_mortar": "res://enemy1-idle1.png",
	"spitting_bloom": "res://enemy1-idle1.png", "swarmer": "res://enemy1-idle1.png",
	"crystal_golem": "res://enemy1-idle1.png", "shellback": "res://enemy1-idle1.png",
	"warrior_ant": "res://enemy1-idle1.png",
	"voltangler": "res://voltangler-deflated_0000_Group-1-copy-3.png",
	"elemander": "res://elemander-sprite-head.png",
}

func _build_book_window(scene_path: String, layer_num: int) -> Control:
	var layer = CanvasLayer.new()
	layer.layer = layer_num
	add_child(layer)
	_gameplay_layers.append(layer)
	var view: Control = load(scene_path).instantiate()
	layer.add_child(view)
	view.visible = false
	# The scene's own sample EntryText uses hand-placed "\n"s (no autowrap
	# set on the node) — real descriptions vary in length, so wrap for real
	# instead of clipping/overflowing past the page edge.
	view.get_node("EntryText").autowrap_mode = TextServer.AUTOWRAP_WORD
	return view

# Left/Right (or gamepad d-pad/stick, already mapped to ui_left/ui_right by
# Godot's default input map) flips pages; the shoulder buttons (ui_page_up/
# down, also default-mapped — no InputMap edits needed) cycle tabs.
func _book_handle_input(event: InputEvent, tab_to_category: Dictionary, current_category: String,
		prev_fn: Callable, next_fn: Callable, filter_fn: Callable) -> void:
	if event.is_action_pressed("ui_left"):
		prev_fn.call()
	elif event.is_action_pressed("ui_right"):
		next_fn.call()
	elif event.is_action_pressed("ui_page_up") or event.is_action_pressed("ui_page_down"):
		var categories: Array = tab_to_category.values()
		var idx: int = categories.find(current_category)
		var delta: int = -1 if event.is_action_pressed("ui_page_up") else 1
		filter_fn.call(categories[(idx + delta + categories.size()) % categories.size()])

# Scale a native-size texture to the biggest whole number (4..1) that still
# fits "about 160x160", centered on (688, 428) — the art pack's own
# "Pictures" rule for both books.
func _place_book_picture(picture: TextureRect, tex: Texture2D, silhouette: bool = false) -> void:
	const CENTER = Vector2(688, 428)
	const MAX_SIZE = 160.0
	picture.texture = tex
	picture.visible = tex != null
	picture.self_modulate = Color("2e1a0c") if silhouette else Color.WHITE
	if tex == null:
		return
	var native: Vector2 = tex.get_size()
	var scale: int = 4
	while scale > 1 and (native.x * scale > MAX_SIZE or native.y * scale > MAX_SIZE):
		scale -= 1
	var scaled: Vector2 = native * scale
	picture.position = CENTER - scaled / 2.0
	picture.size = scaled

func _set_book_note_rows(view: Control, notes: Array) -> void:
	var row := 1
	while view.has_node("Row%dName" % row):
		var has_note: bool = notes.size() >= row
		var name_label: Label = view.get_node("Row%dName" % row)
		var value_label: Label = view.get_node("Row%dValue" % row)
		name_label.visible = has_note
		value_label.visible = has_note
		name_label.text = notes[row - 1][0] if has_note else ""
		value_label.text = notes[row - 1][1] if has_note else ""
		row += 1

func _render_book_page(view: Control, section_name: String, entries: Array, page: int) -> void:
	view.get_node("SectionName").text = section_name
	if entries.is_empty():
		view.get_node("EntryNumber").text = ""
		view.get_node("EntryName").text = ""
		view.get_node("EntryText").text = ""
		_set_book_note_rows(view, [])
		_place_book_picture(view.get_node("Picture"), null)
		view.set_page(0, 0)
		return

	var entry: Dictionary = entries[page]
	view.get_node("EntryNumber").text = "ENTRY %d" % (page + 1)
	view.set_page(page + 1, entries.size())

	if not entry["unlocked"]:
		view.get_node("EntryName").text = "???"
		view.get_node("EntryText").text = "Not yet discovered."
		_set_book_note_rows(view, [])
		var locked_pic: String = entry.get("picture_path", "") if entry.get("silhouette", false) else ""
		_place_book_picture(view.get_node("Picture"), load(locked_pic) if locked_pic != "" else null, true)
		return

	view.get_node("EntryName").text = "LORE NOTE" if entry.get("is_lore_note", false) else entry["name"]
	view.get_node("EntryText").text = entry["desc"]
	_set_book_note_rows(view, entry.get("notes", []))
	var pic_path: String = entry.get("picture_path", "")
	_place_book_picture(view.get_node("Picture"), load(pic_path) if pic_path != "" else null)

func _setup_item_monster_dex() -> void:
	_item_monster_dex_overlay = _build_book_window("res://assets/ui_windows/items_and_monsters/items_and_monsters.tscn", 24)
	_item_monster_dex_overlay.tab_pressed.connect(func(tab_id): _filter_item_monster_dex(ITEM_MONSTER_TAB_TO_CATEGORY[tab_id]))
	_item_monster_dex_overlay.prev_pressed.connect(_item_monster_dex_prev_page)
	_item_monster_dex_overlay.next_pressed.connect(_item_monster_dex_next_page)
	_item_monster_dex_overlay.close_pressed.connect(_toggle_item_monster_dex)

func _item_monster_dex_prev_page() -> void:
	if _item_monster_dex_entries.is_empty(): return
	_item_monster_dex_page = (_item_monster_dex_page - 1 + _item_monster_dex_entries.size()) % _item_monster_dex_entries.size()
	_render_book_page(_item_monster_dex_overlay, ITEM_MONSTER_SECTION_NAMES[_item_monster_dex_category], _item_monster_dex_entries, _item_monster_dex_page)

func _item_monster_dex_next_page() -> void:
	if _item_monster_dex_entries.is_empty(): return
	_item_monster_dex_page = (_item_monster_dex_page + 1) % _item_monster_dex_entries.size()
	_render_book_page(_item_monster_dex_overlay, ITEM_MONSTER_SECTION_NAMES[_item_monster_dex_category], _item_monster_dex_entries, _item_monster_dex_page)

func _filter_item_monster_dex(category: String) -> void:
	_codex_last_page[_item_monster_dex_category] = _item_monster_dex_page
	_item_monster_dex_category = category
	_item_monster_dex_entries = _item_monster_dex_entries_all.filter(func(e): return e["category"] == category)
	_item_monster_dex_page = clampi(_codex_last_page.get(category, 0), 0, max(0, _item_monster_dex_entries.size() - 1))
	var tab_id: String = ITEM_MONSTER_TAB_TO_CATEGORY.find_key(category)
	_item_monster_dex_overlay.open_tab(tab_id)
	_render_book_page(_item_monster_dex_overlay, ITEM_MONSTER_SECTION_NAMES[category], _item_monster_dex_entries, _item_monster_dex_page)

func _setup_herb_ore_dex() -> void:
	_herb_ore_dex_overlay = _build_book_window("res://assets/ui_windows/herbs_and_ores/herbs_and_ores.tscn", 25)
	_herb_ore_dex_overlay.tab_pressed.connect(func(tab_id): _filter_herb_ore_dex(HERB_ORE_TAB_TO_CATEGORY[tab_id]))
	_herb_ore_dex_overlay.prev_pressed.connect(_herb_ore_dex_prev_page)
	_herb_ore_dex_overlay.next_pressed.connect(_herb_ore_dex_next_page)
	_herb_ore_dex_overlay.close_pressed.connect(_toggle_herb_ore_dex)

func _herb_ore_dex_prev_page() -> void:
	if _herb_ore_dex_entries.is_empty(): return
	_herb_ore_dex_page = (_herb_ore_dex_page - 1 + _herb_ore_dex_entries.size()) % _herb_ore_dex_entries.size()
	_render_book_page(_herb_ore_dex_overlay, HERB_ORE_SECTION_NAMES[_herb_ore_dex_category], _herb_ore_dex_entries, _herb_ore_dex_page)

func _herb_ore_dex_next_page() -> void:
	if _herb_ore_dex_entries.is_empty(): return
	_herb_ore_dex_page = (_herb_ore_dex_page + 1) % _herb_ore_dex_entries.size()
	_render_book_page(_herb_ore_dex_overlay, HERB_ORE_SECTION_NAMES[_herb_ore_dex_category], _herb_ore_dex_entries, _herb_ore_dex_page)

func _filter_herb_ore_dex(category: String) -> void:
	_herb_ore_dex_category = category
	_herb_ore_dex_entries = _herb_ore_dex_entries_all.filter(func(e): return e["category"] == category)
	_herb_ore_dex_page = 0
	var tab_id: String = HERB_ORE_TAB_TO_CATEGORY.find_key(category)
	_herb_ore_dex_overlay.open_tab(tab_id)
	_render_book_page(_herb_ore_dex_overlay, HERB_ORE_SECTION_NAMES[category], _herb_ore_dex_entries, _herb_ore_dex_page)

const HERB_ORE_PICTURES: Dictionary = {
	"herbHeal": "res://assets/ui_windows/herbs_and_ores/picture_heal_herb.png",
	"herbPower": "res://assets/ui_windows/herbs_and_ores/picture_power_shroom.png",
	"herbAgility": "res://assets/ui_windows/herbs_and_ores/picture_agility_puffball.png",
	"herbElementalFire": "res://assets/ui_windows/herbs_and_ores/picture_fire_bloom.png",
	"herbElementalFrost": "res://assets/ui_windows/herbs_and_ores/picture_frost_fruits.png",
	"herbElementalElec": "res://assets/ui_windows/herbs_and_ores/picture_elec_coral.png",
	"ore1": "res://assets/ui_windows/herbs_and_ores/picture_sword_ore.png",
	"ore2": "res://assets/ui_windows/herbs_and_ores/picture_chain_claw_ore.png",
	"ore3": "res://assets/ui_windows/herbs_and_ores/picture_spear_ore.png",
	"ore4": "res://assets/ui_windows/herbs_and_ores/picture_warhammer_ore.png",
}

func _refresh_herb_ore_dex() -> void:
	_herb_ore_dex_entries_all.clear()
	for item_id in ItemSlot.ITEM_NAMES.keys():
		var category := "herb" if item_id.begins_with("herb") else ("ore" if item_id.begins_with("ore") else "")
		if category == "":
			continue
		_herb_ore_dex_entries_all.append({
			"category": category,
			"name": ItemSlot.ITEM_NAMES.get(item_id, item_id),
			"desc": ITEM_DESCRIPTIONS.get(item_id, ""),
			"picture_path": HERB_ORE_PICTURES.get(item_id, ""),
			"silhouette": true,
			"unlocked": GameData.seen_items.has(item_id), "notes": [],
		})
	_filter_herb_ore_dex(_herb_ore_dex_category)

func _refresh_item_monster_dex() -> void:
	_item_monster_dex_entries_all.clear()

	# Items tab — per the pack's README, this is lore notes plus boss-defeat
	# buff items ONLY (herbs/ores have their own separate notebook, and
	# regular inventory items like the respec potions aren't a boss buff, so
	# neither belongs here). These buffs aren't real inventory items — they
	# only exist as entries in this book.
	var lore_text: Array = DialogueData.LORE_RITUAL_NODE_EXPLANATION.slice(3).map(func(l): return l["text"])
	_item_monster_dex_entries_all.append({
		"category": "item", "is_lore_note": true,
		"name": "Note #1", "desc": " ".join(lore_text),
		"picture_path": "",
		"unlocked": GameData.seen_items.has("note1"), "notes": [],
	})
	var buff_items: Array = [
		{"name": "Hazard Resist", "flag": "ant_queen_defeated", "buff": "+50% hazard damage reduction", "boss": "Ant Queen"},
		{"name": "Water Regen", "flag": "voltangler_defeated", "buff": "+1% max HP/sec near water", "boss": "Voltangler"},
		{"name": "Jump Boost", "flag": "cobblecroak_defeated", "buff": "+50% jump height", "boss": "Cobblecroak"},
		{"name": "Elemental Resist", "flag": "elemental_golem_defeated", "buff": "+10% elemental resistance", "boss": "Elemental Golem"},
		{"name": "Danger Sense", "flag": "danger_sense_unlocked", "buff": "Slows nearby enemies", "boss": "Broodspawner"},
		{"name": "Elemander Pads", "flag": "elemander_pads_unlocked", "buff": "Stick to walls indefinitely", "boss": "Elemander"},
		{"name": "Golden Cloak", "flag": "golden_cloak_unlocked", "buff": "Floating descent while holding jump", "boss": ""},
		{"name": "Hollowscale", "flag": "hollowscale_unlocked", "buff": "+15% armor, one-hit ward (10s cooldown)", "boss": ""},
	]
	for b in buff_items:
		var notes: Array = [["Buff", b["buff"]]]
		if b["boss"] != "":
			notes.append(["Dropped by", b["boss"]])
		_item_monster_dex_entries_all.append({
			"category": "item", "is_lore_note": false,
			"name": b["name"], "desc": "A permanent boon earned by defeating %s." % b["boss"] if b["boss"] != "" else "A permanent boon of unknown origin.",
			"picture_path": "",
			"unlocked": GameData.get(b["flag"]), "notes": notes,
		})

	for monster_id in MonsterData.MONSTER_REGISTRY.keys():
		var entry = MonsterData.MONSTER_REGISTRY[monster_id]
		_item_monster_dex_entries_all.append({
			"category": entry.get("category", "monster"), "is_lore_note": false,
			"name": entry.get("name", "") if entry.get("name", "") != "" else monster_id,
			"desc": entry.get("desc", ""),
			"picture_path": BOOK_MONSTER_PICTURES.get(monster_id, ""),
			"unlocked": GameData.discovered_monsters.has(monster_id), "notes": [],
		})

	# "Others" — only Moleman exists as a non-human NPC right now. No
	# discovery-tracking flag exists for NPCs, so he's simply always known
	# (he's a persistent shop fixture, not something you "discover" by
	# hitting it the way monsters are).
	_item_monster_dex_entries_all.append({
		"category": "other", "is_lore_note": false,
		"name": "Moleman", "desc": "Runs a trade post deep in the tunnels, swapping ores for whatever he's got on hand.",
		"picture_path": "res://moleman1.png",
		"unlocked": true, "notes": [],
	})

	# "Humans" — only Elana (always discovered, she's the player). Bio text
	# drawn only from what the game's own intro cutscene actually establishes
	# (dialogue_data.gd: INTRO_PART1/2/3A/3B) — no invented backstory, role,
	# or family, since none of that exists in the project yet.
	_item_monster_dex_entries_all.append({
		"category": "human", "is_lore_note": false,
		"name": "Elana", "desc": "A colonist who found herself trapped deep underground. Lost in the dark, she came across a small glowing creature — she named him Glint, and asked him to help her find a way out.",
		"picture_path": "res://elana_Sprites/normal_idle-1.png",
		"unlocked": true, "notes": [["Companion", "Glint"]],
	})

	_filter_item_monster_dex(_item_monster_dex_category)

# Her sprite's origin sits at her vertical center, not her feet (confirmed by
# rendering a marker at her global_position — it landed on her chest, not the
# ground) — CollisionShape2D size.y/2 (23/2) converts that to a real feet
# position for the ink map, which draws characters standing on the floor.
const FULL_MAP_ELANA_FEET_OFFSET: Vector2 = Vector2(0, 11.5)
# Cells around Elana re-checked every frame the map is open, for tiles she
# explores while it's up (opening the map doesn't pause the game) — comfortably
# covers fog_of_war.gd's own erase-brush radius (56px / 16px tiles ≈ 3.5 cells).
const FULL_MAP_LIVE_SCAN_RADIUS: int = 6
const FULL_MAP_NEIGHBOR_OFFSETS: Array = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

func _setup_full_map() -> void:
	var layer = CanvasLayer.new()
	layer.layer = 26
	add_child(layer)
	_gameplay_layers.append(layer)

	_full_map_window = preload("res://assets/ui_windows/map/map.tscn").instantiate()
	_full_map_window.visible = false
	_full_map_window.close_pressed.connect(func():
		full_map_open = false
		_full_map_window.visible = false)
	layer.add_child(_full_map_window)

# Whole-level kind_of callback for InkMapWindow/minimap.gd's rebuild() — also
# caches each cell's kind into _full_map_known_kinds so the live per-frame
# scan below only has to push set_cell() for cells that actually changed
# since. Checks the cache first so rebuild()'s second call (the minimap,
# right after the big map window — same cells) doesn't recompute every
# cell's kind a second time, just replays what's already cached.
func _full_map_kind_of(cell: Vector2i) -> int:
	if _full_map_known_kinds.has(cell):
		return _full_map_known_kinds[cell]
	var kind := _compute_full_map_kind(cell)
	_full_map_known_kinds[cell] = kind
	return kind

# A wall touching an explored open tile counts as explored too (README: gets
# an ink line instead of a dotted "not explored yet" border) — checked here,
# not in fog_of_war.gd, since it's presentation logic for this map's ink
# style rather than a real fog-of-war concept.
func _compute_full_map_kind(cell: Vector2i) -> int:
	if _minimap_fog_node.is_cell_explored(cell):
		return InkMapWindow.WALL if _minimap_fog_node.is_cell_solid(cell) else InkMapWindow.OPEN
	if _minimap_fog_node.is_cell_solid(cell):
		for offset in FULL_MAP_NEIGHBOR_OFFSETS:
			var n: Vector2i = cell + offset
			if _minimap_fog_node.is_cell_explored(n) and not _minimap_fog_node.is_cell_solid(n):
				return InkMapWindow.WALL
	return InkMapWindow.UNKNOWN

# The vendor's rebuild() walks every tile in the world rect (~190k of them
# here, since the whole game is one TileMap) — far too slow to redo on every
# single open. So it only actually runs once, the first time the map opens;
# every open after that just repositions Elana/Glint/icons, since the
# always-on scan in _update_full_map() (see _process_full_map_live_scan)
# already keeps _full_map_known_kinds/the vendor's image caught up with
# exploration even while the window is closed.
func _rebuild_full_map() -> void:
	if _minimap_fog_node == null or not is_instance_valid(_minimap_fog_node):
		return
	var terrain: TileMap = _minimap_fog_node.get_terrain()
	if terrain == null:
		return
	if not _full_map_built:
		_full_map_known_kinds.clear()
		var rect := terrain.get_used_rect().grow(1)
		var tile_size := Vector2(terrain.tile_set.tile_size)
		_full_map_window.rebuild(rect, tile_size, _full_map_kind_of)
		_minimap_window.rebuild(rect, tile_size, _full_map_kind_of)
		_full_map_built = true
	var elana = get_tree().get_first_node_in_group("player")
	if elana != null:
		_full_map_window.set_elana(elana.global_position + FULL_MAP_ELANA_FEET_OFFSET)
		var glint = elana.get_node_or_null("Glint")
		if glint != null:
			_full_map_window.set_glint(glint.global_position)
	_refresh_full_map_icons()

# moleman/ritual_node/ore_nodes groups cover the whole world already (the
# entire game is one persistent scene, full_map.tscn — nothing ever unloads
# just because Elana walked away from it), so a fresh scan on every open is
# enough; no separate persisted icon-spot storage needed. Elana's own
# respawn points ARE her ritual nodes (ritual_node.gd sets
# GameData.respawn_position) — not a separate marker, per the user.
func _refresh_full_map_icons() -> void:
	_full_map_window.clear_icons()
	for node in get_tree().get_nodes_in_group("moleman"):
		_full_map_window.add_icon("moleman", node.global_position, "MOLEMAN")
	for node in get_tree().get_nodes_in_group("ritual_node"):
		_full_map_window.add_icon("ritual", node.global_position, "RITUAL NODE")
	for node in get_tree().get_nodes_in_group("ore_nodes"):
		var item_id: String = node.ORE_TYPE_IDS.get(node.ore_type, "")
		_full_map_window.add_icon("ore", node.global_position, ItemSlot.ITEM_NAMES.get(item_id, "ORE"))

# Called every frame regardless of full_map_open (from _update_minimap(),
# which already looked up the fog node this frame) — keeps the two character
# dots live and, via the bounded scan below, keeps _full_map_known_kinds (and
# the vendor's cached image) caught up with exploration even while the map
# window is closed, so reopening it never needs a full rebuild again.
func _update_full_map(elana: Node) -> void:
	var feet: Vector2 = elana.global_position + FULL_MAP_ELANA_FEET_OFFSET
	_full_map_window.set_elana(feet)
	_minimap_window.set_elana(feet)
	var glint = elana.get_node_or_null("Glint")
	if glint != null:
		_full_map_window.set_glint(glint.global_position)
	var terrain: TileMap = _minimap_fog_node.get_terrain()
	if terrain == null:
		return
	_scan_full_map_around(terrain.local_to_map(terrain.to_local(elana.global_position)))
	# fog_of_war.gd erases real fog around Glint's own position too (he can
	# scout off away from Elana — GameData.glint_scouting), so the map's own
	# live-reveal scan needs to follow him there as well, or tiles he
	# uncovers while scouting sit un-pushed until Elana later walks by them.
	if glint != null:
		_scan_full_map_around(terrain.local_to_map(terrain.to_local(glint.global_position)))

func _scan_full_map_around(origin_cell: Vector2i) -> void:
	for dy in range(-FULL_MAP_LIVE_SCAN_RADIUS, FULL_MAP_LIVE_SCAN_RADIUS + 1):
		for dx in range(-FULL_MAP_LIVE_SCAN_RADIUS, FULL_MAP_LIVE_SCAN_RADIUS + 1):
			var cell := origin_cell + Vector2i(dx, dy)
			var kind := _compute_full_map_kind(cell)
			if _full_map_known_kinds.get(cell, InkMapWindow.UNKNOWN) != kind:
				_full_map_known_kinds[cell] = kind
				_full_map_window.set_cell(cell, kind)
				_minimap_window.set_cell(cell, kind)

func _toggle_full_map():
	var opening = not full_map_open
	_close_all_overlays()
	if opening:
		full_map_open = true
		_full_map_window.visible = true
		_rebuild_full_map()
		_full_map_window.find_elana()

func _setup_options() -> void:
	_options_layer = CanvasLayer.new()
	_options_layer.layer = 30
	_options_layer.visible = false
	_options_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_options_layer)

	# Real pause window (assets/ui_windows/pause).
	_pause_scene = preload("res://assets/ui_windows/pause/pause.tscn").instantiate()
	_options_layer.add_child(_pause_scene)
	_pause_scene.close_pressed.connect(_toggle_options)
	_pause_scene.get_node("ResumeButton").pressed.connect(_toggle_options)
	_pause_scene.get_node("SettingsButton").pressed.connect(_open_options_settings)
	_pause_scene.get_node("ExitToTitleButton").pressed.connect(_exit_to_title)
	_pause_scene.get_node("ExitToDesktopButton").pressed.connect(get_tree().quit)

	# Real settings window (assets/ui_windows/settings) — shared look with the
	# title screen's own instance (title_screen.gd), each a separate instance
	# so "back" naturally returns to whichever one opened it.
	_options_settings_panel = preload("res://assets/ui_windows/settings/settings.tscn").instantiate()
	_options_layer.add_child(_options_settings_panel)
	_options_settings_panel.visible = false
	wire_settings_view(_options_settings_panel)
	_options_settings_panel.back_pressed.connect(_close_options_settings)

func _toggle_options() -> void:
	_options_open = not _options_open
	_options_layer.visible = _options_open
	_pause_scene.visible = true
	_options_settings_panel.visible = false
	if _options_open:
		_close_all_overlays()
		_pause_scene.get_node("ResumeButton").grab_focus()
	get_tree().paused = _options_open

func _open_options_settings() -> void:
	_pause_scene.visible = false
	_options_settings_panel.visible = true
	refresh_settings_view(_options_settings_panel)
	_options_settings_panel.focus_first()

func _close_options_settings() -> void:
	_options_settings_panel.visible = false
	_pause_scene.visible = true
	_pause_scene.get_node("SettingsButton").grab_focus()

# Shared wiring for both the pause-opened and title-screen-opened settings
# instances — only the signal handlers differ (both call the same GameData
# setters), so one function wires either instance identically.
func wire_settings_view(view: Control) -> void:
	view.window_mode_picked.connect(func(fullscreen: bool):
		GameData.set_window_mode(1 if fullscreen else 0)
		view.set_fullscreen(fullscreen)
		view.set_resolution_enabled(not fullscreen))
	view.resolution_picked.connect(func(idx: int): GameData.set_window_resolution(GameData.RESOLUTIONS[idx]))
	view.master_volume_changed.connect(GameData.set_master_volume)
	view.sfx_volume_changed.connect(GameData.set_sfx_volume)
	# No key-rebind screen exists in the project yet — disabled, not invented.
	view.set_change_keys_enabled(false)

func refresh_settings_view(view: Control) -> void:
	view.set_fullscreen(GameData.window_mode == 1)
	view.set_resolutions(GameData.RESOLUTION_LABELS, GameData.RESOLUTIONS.find(GameData.window_resolution))
	view.set_resolution_enabled(GameData.window_mode == 0)
	view.set_volumes(GameData.master_volume, GameData.sfx_volume)

func _exit_to_title() -> void:
	get_tree().paused = false
	_options_open = false
	_options_layer.visible = false
	set_hud_visible(false)
	# Dialogue/prompt/flash live on HUD (an autoload), not the scene tree, so
	# change_scene_to_file() alone won't touch them — a mid-cutscene bailout
	# would otherwise leave the dialogue box floating over the title screen.
	close_all_dialogue_ui()
	GameData.in_cutscene = false
	GameData.cutscene_scripted_move = false
	GameData.glint_position_locked = false
	GameData.glint_scouting = false
	GameData.glint_scout_returning = false
	get_tree().change_scene_to_file("res://title_screen.tscn")

# Force-closes the dialogue box, the system-tip stone sign, the skip
# button, and the flash overlay regardless of what state they were
# mid-sequence in. Used for hard bailouts (exit to title) where nothing else
# will clean them up — HUD is an autoload, so without this a skip button
# left visible mid-cutscene would still be sitting there after returning to
# the title screen and starting a fresh run.
func close_all_dialogue_ui() -> void:
	_dialogue_active = false
	_dialogue_box.visible = false
	_prompt_active = false
	_prompt_box.visible = false
	_flash_overlay.color.a = 0.0
	hide_skip_button()

# assets/effects_update death_screen.tscn -- full-screen "YOU DIED" overlay,
# dims the screen, title + a random hint below it, then waits for literally
# any key/mouse/joypad press (once DeathScreen's own fade-in finishes and
# ready_for_key goes true) before resolving (caught in _input(), see
# _death_screen_active). elana.gd's die() awaits this before it actually
# does any of the respawn logic. DeathScreen's own layer (100) is already
# above every other CanvasLayer this HUD uses (max elsewhere is 50), so
# nothing needs to be hidden out from under it while it's open.
func show_death_screen() -> void:
	_death_screen.open()
	_death_screen_active = true
	while _death_screen_active:
		await get_tree().process_frame
	_death_screen.close()

func _setup_death_screen() -> void:
	_death_screen = preload("res://assets/effects_update/death_screen.tscn").instantiate()
	add_child(_death_screen)


func _close_all_overlays():
	inventory_open = false
	inventory_overlay.visible = false
	char_screen_open = false
	char_overlay.visible = false
	skill_tree_open = false
	skill_overlay.visible = false
	glint_tree_open = false
	glint_skill_overlay.visible = false
	item_monster_dex_open = false
	_item_monster_dex_overlay.visible = false
	herb_ore_dex_open = false
	_herb_ore_dex_overlay.visible = false
	full_map_open = false
	_full_map_window.visible = false

func _toggle_item_monster_dex():
	var opening = not item_monster_dex_open
	_close_all_overlays()
	if opening:
		item_monster_dex_open = true
		_item_monster_dex_overlay.visible = true
		_refresh_item_monster_dex()

func _toggle_herb_ore_dex():
	var opening = not herb_ore_dex_open
	_close_all_overlays()
	if opening:
		herb_ore_dex_open = true
		_herb_ore_dex_overlay.visible = true
		_refresh_herb_ore_dex()

func _toggle_inventory():
	var opening = not inventory_open
	_close_all_overlays()
	if opening:
		inventory_open = true
		inventory_overlay.visible = true

func _toggle_character_screen():
	var opening = not char_screen_open
	_close_all_overlays()
	if opening:
		char_screen_open = true
		char_overlay.visible = true
		refresh_character_screen()

func _toggle_skill_tree():
	var opening = not skill_tree_open
	_close_all_overlays()
	if opening:
		skill_tree_open = true
		skill_overlay.visible = true
		_refresh_skill_tree()

func _toggle_glint_skill_tree():
	var opening = not glint_tree_open
	_close_all_overlays()
	if opening:
		glint_tree_open = true
		glint_skill_overlay.visible = true
		_refresh_glint_skill_tree()

# Dialogue advance is handled in _input(), not _unhandled_input() — it needs
# to win the race against "attack" (bound to the same left-click) regardless
# of whether attack itself is gated off during dialogue, and _input() fires
# before anything else gets a look at the event. set_input_as_handled() then
# stops it from reaching attack/anything else at all this frame.
func _input(event):
	if _death_screen_active:
		if not _death_screen.ready_for_key:
			return
		if (event is InputEventKey and event.pressed and not event.echo) \
				or (event is InputEventMouseButton and event.pressed) \
				or (event is InputEventJoypadButton and event.pressed):
			_death_screen_active = false
			get_viewport().set_input_as_handled()
		return
	if not _dialogue_active:
		return
	var advance = false
	if event.is_action_pressed("ui_accept"):
		advance = true
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ENTER:
		advance = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# A click landing on the visible Skip button is its own action, not a
		# dialogue-advance — since this function wins the race against every
		# other input handler (see comment above), left uncaught it would
		# consume the click here and set_input_as_handled() below would then
		# stop it from ever reaching the button's own "pressed" signal.
		if not (_skip_button.visible and _skip_button.get_global_rect().has_point(event.position)):
			advance = true
	if advance:
		_advance_dialogue()
		get_viewport().set_input_as_handled()

func _unhandled_input(event):
	# Dev toggle panel show/hide — like ESC below, never locked by cutscene/
	# dialogue state, it's a pure dev utility, not gameplay.
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
		if _dev_toggle_canvas:
			_dev_toggle_canvas.visible = not _dev_toggle_canvas.visible
		return
	# ESC/options is never locked — pausing should always work, cutscene or
	# prologue or not. Only guarded against the title screen itself (no
	# Elana in the tree yet means there's no gameplay to pause).
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if get_tree().get_first_node_in_group("player") == null:
			return
		var moleman_trade = get_tree().get_first_node_in_group("moleman_trade_ui")
		if moleman_trade:
			moleman_trade.get_parent().queue_free()
		elif _options_open:
			_toggle_options()
		elif inventory_open or char_screen_open or skill_tree_open or glint_tree_open \
				or item_monster_dex_open or herb_ore_dex_open or full_map_open:
			_close_all_overlays()
		else:
			_toggle_options()
		return

	if _dialogue_active:
		return
	# First-ore tutorial freeze — every other key stays locked (handled by
	# the in_cutscene return right below for everything else), but this one
	# specific quickslot's own number must still get through, or the player
	# could never actually press it to end the freeze.
	if _ore_tutorial_slot_idx >= 0:
		if event is InputEventKey and event.pressed and not event.echo:
			var pressed_idx := -1
			if event.keycode >= KEY_1 and event.keycode <= KEY_9:
				pressed_idx = event.keycode - KEY_1
			elif event.keycode == KEY_0:
				pressed_idx = 9
			if pressed_idx == _ore_tutorial_slot_idx:
				use_quickslot(pressed_idx)
				_end_ore_tutorial()
				get_viewport().set_input_as_handled()
		return
	# Between dialogue lines during a cutscene (e.g. a scripted walk beat, or
	# the gap right before a flash), _dialogue_active is briefly false — keep
	# menus locked for the whole cutscene, not just while a line is up. Also
	# locked for the whole prologue (game start through the Stone Being
	# cutscene), including the free-roam walk to reach her, not just the two
	# explicit cutscenes.
	if GameData.in_cutscene or not GameData.received_stone_being_power:
		return
	if item_monster_dex_open:
		_book_handle_input(event, ITEM_MONSTER_TAB_TO_CATEGORY, _item_monster_dex_category,
			_item_monster_dex_prev_page, _item_monster_dex_next_page, _filter_item_monster_dex)
	if herb_ore_dex_open:
		_book_handle_input(event, HERB_ORE_TAB_TO_CATEGORY, _herb_ore_dex_category,
			_herb_ore_dex_prev_page, _herb_ore_dex_next_page, _filter_herb_ore_dex)
	if event is InputEventKey and event.pressed and not event.echo:
		if not _options_open:
			if event.keycode == KEY_TAB or event.keycode == KEY_I:
				_toggle_inventory()
			elif event.keycode == KEY_C:
				_toggle_character_screen()
			elif event.keycode == KEY_K:
				_toggle_skill_tree()
			elif event.keycode == KEY_G:
				_toggle_glint_skill_tree()
			elif event.keycode == KEY_M:
				_toggle_full_map()
			elif event.keycode == KEY_V:
				_toggle_item_monster_dex()
			elif event.keycode == KEY_H:
				_toggle_herb_ore_dex()
			elif event.keycode >= KEY_1 and event.keycode <= KEY_9:
				var idx = event.keycode - KEY_1
				if hovered_quickslot_slot >= 0:
					_swap_quickslots(hovered_quickslot_slot, idx)
				elif hovered_inventory_slot >= 0:
					_assign_to_quickslot(hovered_inventory_slot, idx)
				elif not inventory_open and not char_screen_open and not skill_tree_open and not glint_tree_open:
					_select_slot(idx)
					_use_selected_item()
			elif event.keycode == KEY_0:
				if hovered_quickslot_slot >= 0:
					_swap_quickslots(hovered_quickslot_slot, 9)
				elif hovered_inventory_slot >= 0:
					_assign_to_quickslot(hovered_inventory_slot, 9)
				elif not inventory_open and not char_screen_open and not skill_tree_open and not glint_tree_open:
					_select_slot(9)
					_use_selected_item()

func use_quickslot(idx: int) -> void:
	_select_slot(idx)
	_use_selected_item()

# First-ever ore pickup (elana.gd's pick_up()) — points at whichever
# quickslot the ore actually landed in with a pulsing blue particle border
# and a "Press N to feed to Glint" prompt, freezing the whole game (same
# get_tree().paused pattern as elana.gd's die()/the options menu — every
# monster/hazard/timer stops too, not just Elana) until the player actually
# presses the quickslot's number key (the only key _unhandled_input() still
# accepts while _ore_tutorial_slot_idx is set) to feed it. Ending it there,
# directly off that one keypress, rather than polling the slot's count
# afterward, means a second ore stacking into the same slot in the same
# instant (e.g. two homing ore pieces already in flight when the first
# lands) can never make it wait for more presses than the one intended.
#
# Half-second delay before the freeze actually hits — lets the normal pickup
# beat (the "+1 Sword Ore" note, pickup sound) read first instead of
# everything seizing up the instant the ore touches her. Uses a real-time
# timer (process_always, the default) since nothing's paused yet to stop it.
func start_first_ore_tutorial(item_id: String) -> void:
	await get_tree().create_timer(0.5).timeout
	var slot_idx := -1
	for i in GameData.quickslot_slots.size():
		if GameData.quickslot_slots[i]["item"] == item_id:
			slot_idx = i
			break
	# Quickslots were already full and the ore fell through to the main
	# inventory instead (see GameData.add_item()) — no quickslot number to
	# point at, so just skip the tutorial this one time. Also skips if the
	# player already burned through it by hand in the half-second window
	# before the freeze kicked in — nothing left to point the prompt at.
	if slot_idx == -1 or GameData.quickslot_slots[slot_idx]["count"] <= 0:
		return
	quickslot_slot_nodes[slot_idx].add_ore_highlight()
	_ore_tutorial_slot_idx = slot_idx
	GameData.in_cutscene = true
	get_tree().paused = true
	show_prompt("Press %s to feed to Glint" % str((slot_idx + 1) % 10), "first_ore_tutorial")

func _end_ore_tutorial() -> void:
	var slot_node = quickslot_slot_nodes[_ore_tutorial_slot_idx]
	_ore_tutorial_slot_idx = -1
	get_tree().paused = false
	GameData.in_cutscene = false
	hide_prompt("first_ore_tutorial")
	slot_node.remove_ore_highlight()

func _use_selected_item() -> void:
	var slot = GameData.quickslot_slots[selected_slot]
	if slot["item"] == "" or slot["count"] <= 0:
		return
	var item_id = slot["item"]
	# Key items (lore notes, etc.) have no quickslot effect — do nothing
	# rather than consuming/removing one if it was ever dragged in here.
	if GameData.KEY_ITEM_REGISTRY.has(item_id):
		return
	# Quick Feed: ores bypass the shared item-use cooldown entirely
	var quick_feed = GameData.ORE_REGISTRY.has(item_id) and GameData.get_glint_skill_level("g_quick_feed") >= 1
	# Quick Digestion: herbs bypass it too, same idea as Quick Feed but for herbs
	var quick_digestion = GameData.HERB_REGISTRY.has(item_id) and GameData.is_skill_unlocked("quick_digestion")
	if item_use_cooldown > 0.0 and GameData.item_use_cooldown_enabled and not quick_feed and not quick_digestion:
		return
	slot["count"] -= 1
	print("[consume] %s | slot %d | %d remaining" % [item_id, selected_slot, slot["count"]])
	if GameData.mark_item_seen(item_id):
		_show_item_tooltip(item_id)
	if slot["count"] <= 0:
		if ItemSlot.ITEM_ICONS.has(item_id):
			# Keeps the slot showing the item's "empty" icon (and its key
			# number bound) instead of vanishing, so picking more up restocks
			# the same slot via GameData.add_item()'s id match.
			slot["count"] = 0
		else:
			GameData.quickslot_slots[selected_slot] = {"item": "", "count": 0}
	if not quick_feed and not quick_digestion:
		item_use_cooldown = ITEM_USE_COOLDOWN
	if GameData.HERB_REGISTRY.has(item_id):
		GameData.apply_herb(item_id)
	elif GameData.ORE_REGISTRY.has(item_id):
		# assets/glint — the glow/light-ball transform, for every real weapon
		# change (not a same-weapon overcharge re-feed, nothing to show for
		# that). The pose itself already updates on its own the instant
		# GameData.apply_ore() changes current_weapon (elana.gd's
		# visual_weapon reads it live) — the glow is purely a cosmetic
		# overlay on top, so the swap callback has nothing left to do.
		var new_weapon: String = GameData.ORE_REGISTRY[item_id]
		var was_overcharge: bool = GameData.current_weapon == new_weapon and GameData.glint_hp > 0.0
		var had_weapon: bool = GameData.current_weapon != "fist"
		GameData.apply_ore(item_id)
		if not was_overcharge:
			var elana := get_tree().get_first_node_in_group("player")
			if elana:
				var glint: Node2D = elana.get_node("Glint")
				var gt: GlintTransform = elana.get_node("GlintTransform")
				gt.color = glint.current_glow_color()
				if had_weapon:
					gt.swap_weapon(elana, func(): pass)
				else:
					gt.to_weapon(elana, glint.global_position, func(): pass)
	elif GameData.RESPEC_REGISTRY.has(item_id):
		GameData.apply_respec(item_id)
	refresh_slots()

func _assign_to_quickslot(inv_idx: int, qs_idx: int) -> void:
	var inv_item = GameData.inventory_slots[inv_idx].duplicate()
	if inv_item["item"] == "":
		return
	var qs_item = GameData.quickslot_slots[qs_idx].duplicate()
	GameData.quickslot_slots[qs_idx] = inv_item
	GameData.inventory_slots[inv_idx] = qs_item
	refresh_slots()

# Hover a quickslot, press a number — swaps that quickslot's item into the
# pressed number's position (and whatever was there back into the hovered
# one). Same "hover + number key" shape as _assign_to_quickslot() above,
# just quickslot-to-quickslot instead of inventory-to-quickslot.
func _swap_quickslots(from_idx: int, to_idx: int) -> void:
	if from_idx == to_idx:
		return
	var tmp = GameData.quickslot_slots[to_idx].duplicate()
	GameData.quickslot_slots[to_idx] = GameData.quickslot_slots[from_idx].duplicate()
	GameData.quickslot_slots[from_idx] = tmp
	refresh_slots()

func _process(delta):
	_update_debug_overlay()
	_update_dev_log_overlay()
	item_use_cooldown = max(0.0, item_use_cooldown - delta)
	if GameData.dev_no_cooldowns:
		item_use_cooldown = 0.0
	if _dialogue_active:
		_update_dialogue_position()
	if char_screen_open:
		refresh_character_screen()
	if inventory_open and _inventory_desc_label and hovered_inventory_slot != _inventory_last_hovered:
		_inventory_last_hovered = hovered_inventory_slot
		if hovered_inventory_slot < 0:
			_inventory_desc_label.text = ""
		else:
			var data = GameData.inventory_slots[hovered_inventory_slot]
			if data["item"] == "":
				_inventory_desc_label.text = ""
			else:
				var item_name: String = ItemSlot.ITEM_NAMES.get(data["item"], data["item"])
				var desc: String = ITEM_DESCRIPTIONS.get(data["item"], "")
				_inventory_desc_label.text = "%s\n%s" % [item_name, desc] if desc != "" else item_name
	if skill_tree_open and GameData.sp != _skill_last_sp:
		_skill_last_sp = GameData.sp
		_refresh_skill_tree()
	if glint_tree_open and GameData.glint_sp != _glint_last_sp:
		_glint_last_sp = GameData.glint_sp
		_refresh_glint_skill_tree()
	hp_fill.value = clamp(float(GameData.hp) / float(GameData.max_hp), 0.0, 1.0)
	_update_bar_tip(hp_fill, _hp_fill_tip)
	_update_boss_hp_bar()
	_update_minimap()
	_shield_fill.value = clamp(GameData.passive_shield_hp / float(GameData.max_hp), 0.0, 1.0)
	_update_bar_tip(_shield_fill, _shield_fill_tip)
	_xp_fill.value = clamp(float(GameData.xp) / float(GameData.xp_to_next()), 0.0, 1.0)
	_update_bar_tip(_xp_fill, _xp_fill_tip)
	if GameData.active_herb != null and GameData.herb_max_timer > 0.0:
		var herb_id: String = HERB_GAUGE_IDS.get(GameData.active_herb.item_id, "")
		_herb_gauge.show_item(herb_id, clamp(GameData.herb_timer / GameData.herb_max_timer, 0.0, 1.0),
			"%d" % int(ceil(GameData.herb_timer)))
	else:
		_herb_gauge.show_item("")
	if GameData.glint_hp > 0.0 and GameData.glint_max_hp > 0.0:
		var ore_id: String = WEAPON_GAUGE_IDS.get(GameData.current_weapon, "")
		_ore_gauge.show_item(ore_id, clamp(GameData.glint_hp / GameData.glint_max_hp, 0.0, 1.0),
			"%d" % int(ceil(GameData.glint_hp)))
	else:
		_ore_gauge.show_item("")
	# Ability indicator boxes — locked / cooldown / glowing ready
	_update_cooldown_box(_last_stand_style, _last_stand_label, "LS",
		GameData.last_stand_heal_pct > 0.0, GameData.last_stand_cd)
	_update_cooldown_box(_hollowscale_style, _hollowscale_label, "HS",
		GameData.hollowscale_unlocked, GameData.hollowscale_cooldown)
	_update_cooldown_box(_danger_sense_style, _danger_sense_label, "DS",
		GameData.danger_sense_unlocked, GameData.danger_sense_cooldown)
	# Glint stack counters
	_update_stack_label("oc", GameData.glint_overcharge_stacks)
	_update_stack_label("cb", GameData.glint_combo_stacks)
	_update_stack_label("ex", GameData.glint_exec_stacks)
	# HP numbers, level
	_hp_text.text = "%d / %d" % [GameData.hp, GameData.max_hp]
	_level_label.text = "%d" % GameData.level
	# Glow the S (skill tree) / G (glint skill tree) buttons when points are unspent
	_update_button_modulate_glow(_skill_toggle_btn, GameData.sp > 0)
	_update_button_modulate_glow(_glint_toggle_btn, GameData.glint_sp > 0)
	_skill_toggle_sparkles.on = GameData.sp > 0
	_glint_toggle_sparkles.on = GameData.glint_sp > 0
	# Quickslot cooldown wipe
	var cooldown_ratio = (item_use_cooldown / ITEM_USE_COOLDOWN) if GameData.item_use_cooldown_enabled else 0.0
	for slot in quickslot_slot_nodes:
		slot.set_cooldown_ratio(cooldown_ratio)

func _update_stack_label(key: String, stacks: int) -> void:
	var entry: Dictionary = _stack_labels[key]
	var lit: bool = stacks > 0
	entry["label"].text = "×%d" % stacks
	entry["name"].add_theme_color_override("font_color", Color(1, 0.8314, 0.3608) if lit else Color(0.5412, 0.5059, 0.4784))
	entry["label"].add_theme_color_override("font_color", Color(1, 0.9412, 0.8118) if lit else Color(0.5412, 0.5059, 0.4784))
