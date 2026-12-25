extends Node

signal dialogue_finished

const ItemSlot = preload("res://item_slot.gd")
const MonsterData = preload("res://monster_data.gd")
const ITEM_USE_COOLDOWN = 3
# World px shown per side of the minimap's zoomed-in view, centered on Elana —
# see _update_minimap(). Tune this one number to zoom in/out further.
const MINIMAP_ZOOM_WORLD_SPAN: float = 550.0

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

# Skill tree art pack — 9-slice frames/buttons, path icons, status badges.
# See assets/skill_tree_assets/README.txt for the 9-slice margins (16px on
# each side of a 48x48 texture for every file in these two folders).
const SKILL_UI = "res://assets/skill_tree_assets/4x_ready_to_use/"
const SKILL_UI_9SLICE_MARGIN = 16
const NODE_BOX_SIZE = 64.0     # normal (stat/passive) skill-tree node footprint
const ABILITY_BOX_SIZE = 80.0  # ability (★) node footprint — bigger, per the asset pack's own mockup sizing
const SKILL_PATH_BRANCH_NAMES: Array[String] = ["root", "life", "agile", "elemental", "power"]
# Same colors as the branch containers' own borders/title tabs (_setup_skill_tree).
const SKILL_PATH_BRANCH_COLORS: Array[Color] = [
	Color(0.75, 0.75, 0.6), Color(0.3, 0.75, 0.35), Color(0.3, 0.6, 0.85),
	Color(0.65, 0.4, 0.85), Color(0.85, 0.35, 0.35),
]
# Connector-line colors — same per-branch colors, but root gets a distinct
# brown "pipe" color instead of the pale gold used for its branch label text.
const SKILL_PIPE_COLORS: Array[Color] = [
	Color(0.8, 0.5, 0.15, 0.95), Color(0.35, 0.95, 0.4, 0.95), Color(0.35, 0.75, 1.0, 0.95),
	Color(0.75, 0.45, 1.0, 0.95), Color(1.0, 0.4, 0.4, 0.95),
]
var _skill_tex_cache: Dictionary = {}

func _skill_tex(path: String) -> Texture2D:
	if not _skill_tex_cache.has(path):
		_skill_tex_cache[path] = load(SKILL_UI + path)
	return _skill_tex_cache[path]

# Glint's own (much smaller, currently just one portrait) asset pack — a
# separate top-level folder from Elana's skill_tree_assets, not a subfolder
# of it.
const GLINT_SKILL_UI = "res://assets/glint_skill_tree_assets/4x_ready_to_use/"
var _glint_skill_tex_cache: Dictionary = {}

func _glint_skill_tex(path: String) -> Texture2D:
	if not _glint_skill_tex_cache.has(path):
		_glint_skill_tex_cache[path] = load(GLINT_SKILL_UI + path)
	return _glint_skill_tex_cache[path]

# Resolves against whichever tree's own asset root (SKILL_UI or GLINT_SKILL_UI)
# is passed in — both packs now mirror each other's folder structure, so
# every skill-tree helper can share this instead of hardcoding one tree's root.
func _tree_tex(root: String, path: String) -> Texture2D:
	return _skill_tex(path) if root == SKILL_UI else _glint_skill_tex(path)

func _make_9slice(path: String, root: String = SKILL_UI, margin: int = SKILL_UI_9SLICE_MARGIN) -> NinePatchRect:
	var np := NinePatchRect.new()
	np.texture = _tree_tex(root, path)
	np.patch_margin_left = margin
	np.patch_margin_top = margin
	np.patch_margin_right = margin
	np.patch_margin_bottom = margin
	return np

# Re-fits the SP badge's 9-slice to its label's current text — called once at
# setup and again whenever the SP count text changes (digit count can grow,
# e.g. "0 SP Available" -> "12 SP Available"). Anchored to the top-right
# corner, so it grows leftward off a fixed right edge instead of resizing
# in place.
func _resize_sp_badge(sp_bg: NinePatchRect, sp_label: Label, right_margin: float = 10.0, top_margin: float = 8.0) -> void:
	const PAD_X = 28.0
	const PAD_Y = 12.0
	const MIN_W = 150.0
	var text_size: Vector2 = sp_label.get_minimum_size()
	var w: float = max(text_size.x + PAD_X, MIN_W)
	var h: float = max(text_size.y + PAD_Y, 32.0)
	sp_bg.offset_top = top_margin
	sp_bg.offset_bottom = top_margin + h
	sp_bg.offset_right = -right_margin
	sp_bg.offset_left = -right_margin - w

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

var hp_fill: TextureProgressBar
var hp_bg: TextureRect
var _hp_fill_tip: TextureRect
# Persistent top-of-screen boss HP bar — separate from any floating HPBar a
# boss scene draws above itself (e.g. hollowfang.gd's own), only visible
# while a "bosses"-group member is actually in the scene and alive.
var _boss_hp_root: Control
var _boss_hp_bg: ColorRect
var _boss_hp_fill: ColorRect
var _boss_hp_name_label: Label
var _current_boss: Node = null
var inventory_overlay: Control
var _inventory_desc_label: Label
var _inventory_last_hovered: int = -2
var char_overlay: ColorRect
var skill_overlay: Control
var glint_skill_overlay: Control
var inventory_open = false
var char_screen_open = false
var skill_tree_open = false
var glint_tree_open = false
var item_monster_dex_open = false
var herb_ore_dex_open = false
var _item_monster_dex_overlay: ColorRect
var _herb_ore_dex_overlay: ColorRect
var _item_monster_dex_elements: Dictionary = {}
var _item_monster_dex_entries_all: Array = []
var _item_monster_dex_entries: Array = []
var _item_monster_dex_page: int = 0
var _item_monster_dex_category: String = "item"
var _herb_ore_dex_elements: Dictionary = {}
var _herb_ore_dex_entries_all: Array = []
var _herb_ore_dex_entries: Array = []
var _herb_ore_dex_page: int = 0
var _herb_ore_dex_category: String = "herb"

var _death_screen_active: bool = false
var _dialogue_layer: CanvasLayer
var _dialogue_box: Panel
var _dialogue_speaker_label: Label
var _dialogue_text_label: Label
var _dialogue_lines: Array = []
var _dialogue_index: int = 0
var _dialogue_active: bool = false
var _dialogue_was_blocking: bool = false
var _dialogue_speaker_nodes: Dictionary = {}
var _dialogue_speaker_colors: Dictionary = {}
const DIALOGUE_DEFAULT_TEXT_COLOR: Color = Color.BLACK
const DIALOGUE_DEFAULT_SPEAKER_COLOR: Color = Color(0.3, 0.25, 0.05)
# Generic skip button, reused by any multi-beat cutscene coroutine (stone
# being intro, Elana's opening cutscene, etc.) — the button itself only
# knows how to raise a flag and force-close whatever dialogue line is
# currently up; each cutscene script is responsible for checking
# skip_requested after its own await points and jumping to its own finalize
# step, since only it knows what "the end state" of its sequence looks like.
var _skip_button: Button
var skip_requested: bool = false
var _flash_overlay: ColorRect
var _prompt_box: Panel
var _prompt_label: Label
var _prompt_active: bool = false
var _prompt_target: Node = null
var _prompt_id: String = ""
var _prompt_offset: Vector2 = Vector2.ZERO
var quickslot_slot_nodes: Array = []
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
var _stat_labels: Dictionary = {}
var hovered_inventory_slot: int = -1
var hovered_quickslot_slot: int = -1

var _hud_visible: bool = true
var _gameplay_layers: Array = []
var _options_layer: CanvasLayer
var _options_panel: ColorRect
var _options_settings_panel: ColorRect
var _options_open: bool = false
var _skill_sp_label: Label
var _skill_sp_bg: NinePatchRect
var _skill_node_buttons: Dictionary = {}
var _skill_node_frames: Dictionary = {}
var _skill_node_icons: Dictionary = {}
var _skill_node_rank_badges: Dictionary = {}
var _skill_line_drawer = null
var _skill_last_sp: int = -1
var _skill_info: Dictionary = {}
var _skill_selected_node: String = ""
var _glint_sp_label: Label
var _glint_sp_bg: NinePatchRect
var _glint_node_buttons: Dictionary = {}
var _glint_node_frames: Dictionary = {}
var _glint_node_icons: Dictionary = {}
var _glint_node_rank_badges: Dictionary = {}
var _glint_line_drawer = null
var _glint_last_sp: int = -1
var _glint_info: Dictionary = {}
var _glint_selected_node: String = ""
var _herb_indicator: Control
var _herb_icon: TextureRect
var _herb_bar_fill: TextureProgressBar
var _ore_indicator: Control
var _ore_icon: TextureRect
var _ore_bar_fill: TextureProgressBar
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
var _depth_label: Label = null
var _minimap_panel: Control = null
var _minimap_label: Label = null
var _minimap_texture_rect: TextureRect = null
var _minimap_dot: TextureRect = null
var _minimap_fog_node: Node = null
var _minimap_moleman_icons: Array = []
var _minimap_ritual_icons: Array = []

var full_map_open: bool = false
var _full_map_overlay: ColorRect = null
var _full_map_box: Control = null
var _full_map_texture_rect: TextureRect = null
var _full_map_dot: ColorRect = null
var _full_map_moleman_icons: Array = []
var _full_map_ritual_icons: Array = []
var _full_map_pan_offset: Vector2 = Vector2.ZERO
var _full_map_zoom_span: float = 900.0
var _full_map_dragging: bool = false
var _full_map_last_mouse: Vector2 = Vector2.ZERO
var _char_toggle_btn: TextureButton = null
var _glint_toggle_btn: TextureButton = null
var _skill_toggle_btn: TextureButton = null
var _inv_toggle_btn: TextureButton = null
var _stack_labels: Dictionary = {}
var _hp_text: Label = null
var _sp_badge: Label = null
var _sp_badge_bg: TextureRect = null
var _dev_toggle_canvas: CanvasLayer = null
var _level_label: Label = null
var _herb_time_label: Label = null
var _herb_name_label: Label = null
var _ore_time_label: Label = null
var _ore_name_label: Label = null
var _danger_sense_overlay: ColorRect = null
var _danger_sense_tween: Tween = null
const WEAPON_SHORT_NAMES = {
	"fist": "FIST", "sword": "SWORD", "chain_claw": "CHAIN",
	"spear": "SPEAR", "warhammer": "HAMMER",
}

const ITEM_TOOLTIP_DURATION: float = 7.0
const ITEM_TOOLTIP_TYPEWRITER_CPS: float = 30.0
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
	_setup_boss_hp_bar()
	_setup_inventory()
	_setup_character_screen()
	_setup_skill_tree()
	_setup_glint_skill_tree()
	_setup_item_monster_dex()
	_setup_herb_ore_dex()
	_setup_full_map()
	_setup_options()
	_setup_danger_sense_overlay()
	_setup_dialogue_box()
	_setup_skip_button()
	_setup_flash_overlay()
	_setup_prompt_box()
	_setup_debug_overlay()
	_setup_dev_log_overlay()

const DIALOGUE_MAX_WIDTH: float = 360.0
const DIALOGUE_PADDING: float = 14.0
const DIALOGUE_WORLD_OFFSET: Vector2 = Vector2(0, -25)  # above Elana's head
# Default for show_prompt() — same idea, but its targets range from
# person-sized (Elana/Glint, scout/air-dash prompts) to small world props
# (ore/herb hints), so callers can override per-call instead of sharing
# the dialogue box's offset.
const PROMPT_WORLD_OFFSET: Vector2 = Vector2(0, -25)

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

	_dialogue_box = Panel.new()
	var style = StyleBoxFlat.new()
	style.bg_color = Color.WHITE
	style.set_border_width_all(2)
	style.border_color = Color.BLACK
	style.set_corner_radius_all(3)
	_dialogue_box.add_theme_stylebox_override("panel", style)
	_dialogue_box.visible = false
	_dialogue_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialogue_layer.add_child(_dialogue_box)

	_dialogue_speaker_label = Label.new()
	_dialogue_speaker_label.position = Vector2(DIALOGUE_PADDING, DIALOGUE_PADDING * 0.5)
	_dialogue_speaker_label.add_theme_font_size_override("font_size", 15)
	_dialogue_speaker_label.add_theme_color_override("font_color", Color(0.3, 0.25, 0.05))
	_dialogue_box.add_child(_dialogue_speaker_label)

	_dialogue_text_label = Label.new()
	_dialogue_text_label.add_theme_font_size_override("font_size", 16)
	_dialogue_text_label.add_theme_color_override("font_color", Color.BLACK)
	_dialogue_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_dialogue_box.add_child(_dialogue_text_label)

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
# speaker_colors: optional {String speaker_name: Color} map — tints both the
# speaker name and their line text. Unmapped speakers keep the normal
# black-text/brown-name default.
func show_dialogue(lines: Array, blocking: bool = true, speaker_nodes: Dictionary = {}, speaker_colors: Dictionary = {}) -> void:
	if lines.is_empty():
		return
	_dialogue_lines = lines
	_dialogue_index = 0
	_dialogue_active = true
	_dialogue_was_blocking = blocking
	_dialogue_speaker_nodes = speaker_nodes
	_dialogue_speaker_colors = speaker_colors
	if blocking:
		GameData.in_cutscene = true
	_dialogue_box.visible = true
	_display_current_dialogue_line()
	_update_dialogue_position()

func _display_current_dialogue_line() -> void:
	var line: Dictionary = _dialogue_lines[_dialogue_index]
	var speaker: String = line.get("speaker", "")
	var text: String = line.get("text", "")
	_dialogue_speaker_label.text = speaker
	_dialogue_speaker_label.visible = speaker != ""
	_dialogue_text_label.text = text
	var color = _dialogue_speaker_colors.get(speaker)
	_dialogue_speaker_label.add_theme_color_override("font_color", color if color != null else DIALOGUE_DEFAULT_SPEAKER_COLOR)
	_dialogue_text_label.add_theme_color_override("font_color", color if color != null else DIALOGUE_DEFAULT_TEXT_COLOR)
	_resize_dialogue_box(speaker, text)

# Sizes the box to fit exactly what's on screen — a short line stays small, a
# long one wraps at DIALOGUE_MAX_WIDTH and the box grows taller to match.
func _resize_dialogue_box(speaker: String, text: String) -> void:
	var font = _dialogue_text_label.get_theme_font("font")
	var font_size = _dialogue_text_label.get_theme_font_size("font_size")
	var natural = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var content_width: float
	var line_count: int
	if natural.x <= DIALOGUE_MAX_WIDTH:
		content_width = max(natural.x, 40.0)
		line_count = 1
	else:
		content_width = DIALOGUE_MAX_WIDTH
		line_count = int(ceil(natural.x / DIALOGUE_MAX_WIDTH))

	# A short line ("Girl...") shouldn't produce a box narrower than the
	# speaker name sitting above it ("Stone Being") — widen to fit whichever
	# is bigger.
	if speaker != "":
		var speaker_font = _dialogue_speaker_label.get_theme_font("font")
		var speaker_font_size = _dialogue_speaker_label.get_theme_font_size("font_size")
		var speaker_natural = speaker_font.get_string_size(speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, speaker_font_size)
		content_width = max(content_width, min(speaker_natural.x, DIALOGUE_MAX_WIDTH))

	var line_height = font.get_height(font_size)
	var speaker_height = (_dialogue_speaker_label.get_theme_font_size("font_size") + 6.0) if speaker != "" else 0.0

	_dialogue_speaker_label.size = Vector2(content_width, speaker_height)
	_dialogue_text_label.position = Vector2(DIALOGUE_PADDING, DIALOGUE_PADDING * 0.5 + speaker_height)
	_dialogue_text_label.size = Vector2(content_width, line_height * line_count + 4.0)

	_dialogue_box.size = Vector2(
		content_width + DIALOGUE_PADDING * 2.0,
		DIALOGUE_PADDING + speaker_height + line_height * line_count + DIALOGUE_PADDING * 0.5)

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
	_dialogue_box.position = screen_pos - Vector2(_dialogue_box.size.x * 0.5, _dialogue_box.size.y)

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

# A static, red-bordered instruction box — visually distinct from the normal
# white/black dialogue box, and deliberately does NOT advance on Space/Enter/
# Click. Callers decide when it closes (e.g. only once a specific input like
# scout_glint has actually fired), via hide_prompt().
func _setup_prompt_box() -> void:
	_prompt_box = Panel.new()
	var style = StyleBoxFlat.new()
	style.bg_color = Color.WHITE
	style.set_border_width_all(2)
	style.border_color = Color(0.8, 0.1, 0.1)
	style.set_corner_radius_all(3)
	_prompt_box.add_theme_stylebox_override("panel", style)
	_prompt_box.visible = false
	_prompt_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialogue_layer.add_child(_prompt_box)

	_prompt_label = Label.new()
	_prompt_label.position = Vector2(DIALOGUE_PADDING, DIALOGUE_PADDING * 0.5)
	_prompt_label.add_theme_font_size_override("font_size", 16)
	_prompt_label.add_theme_color_override("font_color", Color.BLACK)
	_prompt_box.add_child(_prompt_label)

# id: optional ownership tag. Two callers can both use the shared prompt box
# without one's hide_prompt() clobbering the other's prompt if a second
# show_prompt() has already taken it over in between (e.g. the scout-tutorial
# prompt and the "press X again" hint firing back-to-back off the same
# scout_glint press).
func show_prompt(text: String, target: Node = null, id: String = "", offset: Vector2 = PROMPT_WORLD_OFFSET) -> void:
	_prompt_id = id
	_prompt_target = target
	_prompt_offset = offset
	_prompt_label.text = text
	_resize_prompt_box(text)
	_prompt_active = true
	_prompt_box.visible = true
	_update_prompt_position()

# id: pass the same tag show_prompt() was called with — only closes if that
# prompt is still the one showing. Omit (default "") to force-close whatever
# is up regardless of owner, e.g. on death.
func hide_prompt(id: String = "") -> void:
	if id != "" and id != _prompt_id:
		return
	_prompt_active = false
	_prompt_box.visible = false

func _resize_prompt_box(text: String) -> void:
	var font = _prompt_label.get_theme_font("font")
	var font_size = _prompt_label.get_theme_font_size("font_size")
	var natural = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var content_width: float
	var line_count: int
	if natural.x <= DIALOGUE_MAX_WIDTH:
		content_width = max(natural.x, 40.0)
		line_count = 1
	else:
		content_width = DIALOGUE_MAX_WIDTH
		line_count = int(ceil(natural.x / DIALOGUE_MAX_WIDTH))
	var line_height = font.get_height(font_size)

	_prompt_label.size = Vector2(content_width, line_height * line_count + 4.0)
	_prompt_box.size = Vector2(
		content_width + DIALOGUE_PADDING * 2.0,
		DIALOGUE_PADDING + line_height * line_count + DIALOGUE_PADDING * 0.5)

# Tracks `target` (falls back to Elana) every frame while the prompt is up,
# same projection technique the dialogue box uses.
func _update_prompt_position() -> void:
	var target = _prompt_target
	if target == null:
		target = get_tree().get_first_node_in_group("player")
	if target == null:
		return
	var screen_pos = get_viewport().get_canvas_transform() * (target.global_position + _prompt_offset)
	_prompt_box.position = screen_pos - Vector2(_prompt_box.size.x * 0.5, _prompt_box.size.y)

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

# Screen-space tooltip (crisp text, unaffected by camera zoom) that manually
# tracks the player's projected screen position each frame so it still visually
# follows her, without living in world-space like GameData.make_stun_indicator().
func _show_item_tooltip(item_id: String) -> void:
	if not CONSUME_TOOLTIP_TEXT.has(item_id):
		return
	var player = get_tree().get_first_node_in_group("player")
	if player == null:
		return

	var canvas = CanvasLayer.new()
	canvas.layer = 20
	add_child(canvas)

	var box = Panel.new()
	box.add_theme_stylebox_override("panel", _make_item_tooltip_style())
	box.size = Vector2(200, 70)
	box.clip_contents = true
	canvas.add_child(box)

	var label = Label.new()
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color.BLACK)
	var full_text: String = CONSUME_TOOLTIP_TEXT[item_id]
	label.text = full_text
	label.visible_characters = 0
	box.add_child(label)

	var world_offset = Vector2(12, -40)

	# Typewriter reveal — letter by letter, while still tracking her position
	var revealed: float = 0.0
	while revealed < full_text.length() and is_instance_valid(player):
		box.position = get_viewport().get_canvas_transform() * (player.global_position + world_offset)
		revealed += ITEM_TOOLTIP_TYPEWRITER_CPS * get_process_delta_time()
		label.visible_characters = int(min(revealed, full_text.length()))
		await get_tree().process_frame
	label.visible_characters = -1

	# Hold with the full line visible
	var expire_at = Time.get_ticks_msec() + int(ITEM_TOOLTIP_DURATION * 1000)
	while is_instance_valid(player) and Time.get_ticks_msec() < expire_at:
		box.position = get_viewport().get_canvas_transform() * (player.global_position + world_offset)
		await get_tree().process_frame

	canvas.queue_free()

# Same look as the dialogue/prompt system's red-bordered boxes, for a
# consistent UI language across every "system" popup.
func _make_item_tooltip_style() -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = Color.WHITE
	style.set_border_width_all(2)
	style.border_color = Color(0.8, 0.1, 0.1)
	style.set_corner_radius_all(3)
	return style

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

	# Minimap (bottom-left) with live depth readout
	var minimap = Control.new()
	minimap.offset_left = 6
	minimap.offset_top = 6
	minimap.offset_right = 154
	minimap.offset_bottom = 154
	minimap.clip_contents = true
	content_layer.add_child(minimap)
	_minimap_panel = minimap
	_minimap_label = Label.new()
	_minimap_label.text = "MINIMAP"
	_minimap_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_minimap_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_minimap_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_minimap_label.add_theme_font_size_override("font_size", 13)
	_minimap_label.add_theme_color_override("font_color", Color(0.3, 0.3, 0.4))
	minimap.add_child(_minimap_label)

	# Live explored-area view, fed by whichever fog_of_war.gd node is in the
	# current scene (see _update_minimap() in _process) — hidden/falls back
	# to the "MINIMAP" label above in scenes with no fog of war (e.g. the
	# practice room, which has no TileMap/fog system at all).
	_minimap_texture_rect = TextureRect.new()
	_minimap_texture_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_minimap_texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_minimap_texture_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_minimap_texture_rect.visible = false
	# Loaded from a .tres resource, not built via ShaderMaterial.new() here --
	# that exact pattern already hit a real render-thread race elsewhere in
	# this project (see fog_of_war.gd's own FogOverlay comment: "version_get_
	# shader: Parameter version is null", spamming every frame) -- a resource
	# loaded from disk doesn't have it.
	_minimap_texture_rect.material = preload("res://minimap_mask_material.tres")
	minimap.add_child(_minimap_texture_rect)

	_minimap_dot = TextureRect.new()
	_minimap_dot.texture = _ui_tex("02_minimap/player_dot.png")
	_minimap_dot.size = _minimap_dot.texture.get_size()
	_minimap_dot.visible = false
	_minimap_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap.add_child(_minimap_dot)

	# Decorative frame on top (its own art, drawn last so its border shows
	# over the live map content's edges) — real border, not the old flat
	# StyleBoxFlat one, so its transparent center lets the map show through.
	var minimap_frame = TextureRect.new()
	minimap_frame.texture = _ui_tex("02_minimap/minimap_frame.png")
	minimap_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	minimap_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Darkened/desaturated — the frame's own wood brown was too close to the
	# live map's wall-color brown, reading as one solid blob instead of a
	# frame around content. Dims it back so it recedes behind the map.
	minimap_frame.modulate = Color(0.45, 0.42, 0.4)
	minimap_frame.visible = false  # hidden for now to isolate panel_background alone
	content_layer.add_child(minimap_frame)
	minimap_frame.offset_left = 6
	minimap_frame.offset_top = 6
	minimap_frame.offset_right = 154
	minimap_frame.offset_bottom = 154

	# Expand arrow under the minimap — opens the same full map the M button
	# does (the paired expand/collapse art implies "make the minimap bigger",
	# and the full map screen already IS that bigger view).
	var expand_btn = TextureButton.new()
	expand_btn.focus_mode = Control.FOCUS_NONE
	expand_btn.texture_normal = _ui_tex("02_minimap/arrow_expand.png")
	expand_btn.texture_hover = _ui_tex("02_minimap/arrow_expand_hover.png")
	expand_btn.ignore_texture_size = true
	expand_btn.stretch_mode = TextureButton.STRETCH_KEEP
	expand_btn.custom_minimum_size = expand_btn.texture_normal.get_size()
	expand_btn.position = Vector2(56, 162)
	expand_btn.pressed.connect(_toggle_full_map)
	content_layer.add_child(expand_btn)

	_depth_label = Label.new()
	_depth_label.text = "0 m"
	_depth_label.anchor_left = 0.0
	_depth_label.anchor_right = 1.0
	_depth_label.anchor_top = 1.0
	_depth_label.anchor_bottom = 1.0
	_depth_label.offset_top = -22
	_depth_label.offset_bottom = -4
	_depth_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_depth_label.add_theme_font_size_override("font_size", 14)
	_depth_label.add_theme_color_override("font_color", Color(0.75, 0.85, 0.95))
	minimap.add_child(_depth_label)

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
	stack_box_bg.offset_top = 64
	stack_box_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content_layer.add_child(stack_box_bg)

	for entry in [["oc", "overcharge", 4], ["cb", "combo", 28], ["ex", "executioner", 52]]:
		var icon = TextureRect.new()
		icon.texture = _ui_tex("09_stack_labels/label_%s_off.png" % entry[1])
		icon.position = Vector2(4, entry[2])
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack_box_bg.add_child(icon)
		var lbl = Label.new()
		lbl.text = "×0"
		lbl.position = Vector2(140, entry[2])
		lbl.size = Vector2(28, 20)
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", Color(0.35, 0.35, 0.4))
		stack_box_bg.add_child(lbl)
		_stack_labels[entry[0]] = {"icon": icon, "label": lbl}

	_sp_badge_bg = TextureRect.new()
	_sp_badge_bg.anchor_left = 0.5
	_sp_badge_bg.anchor_right = 0.5
	_sp_badge_bg.offset_left = right_col_x
	_sp_badge_bg.offset_top = 146
	_sp_badge_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sp_badge_bg.visible = false
	content_layer.add_child(_sp_badge_bg)

	_sp_badge = Label.new()
	_sp_badge.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sp_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sp_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sp_badge.add_theme_font_size_override("font_size", 12)
	_sp_badge.add_theme_color_override("font_color", Color(0.95, 0.85, 0.3))
	_sp_badge_bg.add_child(_sp_badge)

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

	_char_toggle_btn = _make_textured_button(
		"06_buttons_right/C_character_normal.png", "06_buttons_right/C_character_hover.png",
		"06_buttons_right/C_character_pressed.png", "06_buttons_right/keys/key_C.png")
	_char_toggle_btn.pressed.connect(_toggle_character_screen)
	toggle_hbox.add_child(_char_toggle_btn)

	_glint_toggle_btn = _make_textured_button(
		"06_buttons_right/G_companion_skills_normal.png", "06_buttons_right/G_companion_skills_hover.png",
		"06_buttons_right/G_companion_skills_pressed.png", "06_buttons_right/keys/key_G.png")
	_glint_toggle_btn.pressed.connect(_toggle_glint_skill_tree)
	toggle_hbox.add_child(_glint_toggle_btn)

	_skill_toggle_btn = _make_textured_button(
		"06_buttons_right/K_skill_tree_normal.png", "06_buttons_right/K_skill_tree_hover.png",
		"06_buttons_right/K_skill_tree_pressed.png", "06_buttons_right/keys/key_K.png")
	_skill_toggle_btn.pressed.connect(_toggle_skill_tree)
	toggle_hbox.add_child(_skill_toggle_btn)

	_inv_toggle_btn = _make_textured_button(
		"06_buttons_right/I_inventory_normal.png", "06_buttons_right/I_inventory_hover.png",
		"06_buttons_right/I_inventory_pressed.png", "06_buttons_right/keys/key_I.png")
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

	_hp_text = Label.new()
	_hp_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hp_text.add_theme_font_size_override("font_size", 12)
	_hp_text.add_theme_color_override("font_color", Color.WHITE)
	_hp_text.add_theme_color_override("font_outline_color", Color.BLACK)
	_hp_text.add_theme_constant_override("outline_size", 2)
	hp_bg.add_child(_hp_text)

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

	_herb_indicator = Control.new()
	_herb_indicator.anchor_left = 1.0
	_herb_indicator.anchor_right = 1.0
	_herb_indicator.anchor_top = 0.0
	_herb_indicator.anchor_bottom = 1.0
	_herb_indicator.offset_left = -120
	_herb_indicator.offset_right = -66
	content_layer.add_child(_herb_indicator)

	var herb_frame = TextureRect.new()
	herb_frame.texture = _ui_tex("11_herb_indicator/herb_frame.png")
	herb_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_herb_indicator.add_child(herb_frame)

	_herb_bar_fill = TextureProgressBar.new()
	_herb_bar_fill.texture_progress = _ui_tex("11_herb_indicator/herb_fill.png")
	_herb_bar_fill.fill_mode = TextureProgressBar.FILL_BOTTOM_TO_TOP
	_herb_bar_fill.min_value = 0.0
	_herb_bar_fill.max_value = 1.0
	_herb_bar_fill.step = 0.001
	_herb_bar_fill.position = Vector2(4, 40)
	_herb_bar_fill.size = _herb_bar_fill.texture_progress.get_size()
	_herb_indicator.add_child(_herb_bar_fill)

	_herb_icon = TextureRect.new()
	_herb_icon.texture = _ui_tex("11_herb_indicator/herb_icon_empty.png")
	_herb_icon.position = Vector2(16, 92)
	_herb_icon.mouse_filter = Control.MOUSE_FILTER_STOP
	_herb_icon.gui_input.connect(_on_herb_icon_input)
	_herb_indicator.add_child(_herb_icon)

	_herb_time_label = _make_indicator_label(_herb_indicator, 122)
	_herb_name_label = _make_indicator_label(_herb_indicator, 138)

	_ore_indicator = Control.new()
	_ore_indicator.anchor_left = 1.0
	_ore_indicator.anchor_right = 1.0
	_ore_indicator.anchor_top = 0.0
	_ore_indicator.anchor_bottom = 1.0
	_ore_indicator.offset_left = -60
	_ore_indicator.offset_right = -6
	content_layer.add_child(_ore_indicator)

	var ore_frame = TextureRect.new()
	ore_frame.texture = _ui_tex("12_ore_indicator/ore_frame.png")
	ore_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ore_indicator.add_child(ore_frame)

	_ore_bar_fill = TextureProgressBar.new()
	_ore_bar_fill.texture_progress = _ui_tex("12_ore_indicator/ore_fill.png")
	_ore_bar_fill.fill_mode = TextureProgressBar.FILL_BOTTOM_TO_TOP
	_ore_bar_fill.min_value = 0.0
	_ore_bar_fill.max_value = 1.0
	_ore_bar_fill.step = 0.001
	_ore_bar_fill.position = Vector2(4, 24)
	_ore_bar_fill.size = _ore_bar_fill.texture_progress.get_size()
	_ore_indicator.add_child(_ore_bar_fill)

	_ore_icon = TextureRect.new()
	_ore_icon.texture = _ui_tex("12_ore_indicator/ore_icon_empty.png")
	_ore_icon.position = Vector2(16, 92)
	_ore_icon.offset_top = 100
	_ore_icon.offset_bottom = 120
	_ore_icon.mouse_filter = Control.MOUSE_FILTER_STOP
	_ore_icon.gui_input.connect(_on_ore_icon_input)
	_ore_indicator.add_child(_ore_icon)

	_ore_time_label = _make_indicator_label(_ore_indicator, 122)
	_ore_name_label = _make_indicator_label(_ore_indicator, 138)

func _setup_boss_hp_bar() -> void:
	var layer = CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_gameplay_layers.append(layer)

	var bar_width = 480
	_boss_hp_root = Control.new()
	_boss_hp_root.anchor_left = 0.5
	_boss_hp_root.anchor_right = 0.5
	_boss_hp_root.offset_left = -bar_width / 2.0
	_boss_hp_root.offset_right = bar_width / 2.0
	_boss_hp_root.offset_top = 18
	_boss_hp_root.offset_bottom = 44
	_boss_hp_root.visible = false
	layer.add_child(_boss_hp_root)

	_boss_hp_name_label = Label.new()
	_boss_hp_name_label.anchor_left = 0.0
	_boss_hp_name_label.anchor_right = 1.0
	_boss_hp_name_label.offset_top = -20
	_boss_hp_name_label.offset_bottom = -2
	_boss_hp_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_hp_name_label.add_theme_font_size_override("font_size", 16)
	_boss_hp_name_label.add_theme_color_override("font_color", Color(0.9, 0.85, 0.7))
	_boss_hp_root.add_child(_boss_hp_name_label)

	_boss_hp_bg = ColorRect.new()
	_boss_hp_bg.color = Color(0.1, 0.08, 0.08)
	_boss_hp_bg.anchor_left = 0.0
	_boss_hp_bg.anchor_right = 1.0
	_boss_hp_bg.anchor_top = 0.0
	_boss_hp_bg.anchor_bottom = 1.0
	_boss_hp_root.add_child(_boss_hp_bg)

	_boss_hp_fill = ColorRect.new()
	_boss_hp_fill.color = Color(0.75, 0.12, 0.12)
	_boss_hp_bg.add_child(_boss_hp_fill)

# Shows/hides and fills the top-of-screen bar based on whether a
# "bosses"-group member is currently in the scene and alive — works for
# any future boss, not just Hollowfang, as long as it exposes hp/max_hp
# (every boss so far does, same convention as regular enemies). Only
# re-searches the group when the cached reference goes stale (dies/frees),
# not every single frame.
func _update_boss_hp_bar() -> void:
	# Only shows once the boss-arena reveal cutscene has actually started
	# (GameData.boss_zoom_active, set by dialog_marker.gd's CAMERA_PAN
	# cutscene) — not just whenever a "bosses"-group member happens to
	# exist in the scene, which could be well before the player's even
	# supposed to have seen it yet. boss_zoom_active only clears via
	# reset_boss_camera() (boss death or player respawn), so hiding follows
	# the same lifecycle automatically.
	if not GameData.boss_zoom_active:
		_boss_hp_root.visible = false
		return
	if _current_boss == null or not is_instance_valid(_current_boss):
		_current_boss = get_tree().get_first_node_in_group("bosses")
	if _current_boss == null or not is_instance_valid(_current_boss) or _current_boss.hp <= 0:
		_boss_hp_root.visible = false
		return
	_boss_hp_root.visible = true
	_boss_hp_name_label.text = _current_boss.name.to_upper()
	if _boss_hp_bg.size.x > 0:
		var ratio = clamp(float(_current_boss.hp) / float(_current_boss.max_hp), 0.0, 1.0)
		_boss_hp_fill.size = Vector2(_boss_hp_bg.size.x * ratio, _boss_hp_bg.size.y)

# Maps a world position into 0..1 "view-fraction" space for a square window
# of view_span_world world-px centered on view_center_world — shared by the
# minimap (centered on Elana, fixed zoom span) and the full map (centered on
# the room, span = the whole world_rect), and by both the position dot and
# the Moleman/Ritual Node markers. Can return outside 0..1 — caller decides
# whether that means "hide it" (markers) or gets clamped (the dot).
func _world_to_view_frac(world_pos: Vector2, view_center_world: Vector2, view_span_world: Vector2) -> Vector2:
	return (world_pos - view_center_world) / view_span_world + Vector2(0.5, 0.5)

# Shared by the minimap and full map — keeps `pool` (a plain Array of
# ColorRect) sized to match however many of `group_name` currently exist,
# positions each one via _world_to_view_frac(), and hides any marker that
# falls outside the current view window (relevant for the minimap's own
# zoomed, Elana-centered window; never trips on the full map, whose window
# always covers the entire room).
func _update_group_markers(pool: Array, group_name: String, color: Color, container: Control,
		box_size: Vector2, view_center_world: Vector2, view_span_world: Vector2) -> void:
	var nodes = get_tree().get_nodes_in_group(group_name)
	while pool.size() < nodes.size():
		var icon = ColorRect.new()
		icon.size = Vector2(6, 6)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		container.add_child(icon)
		pool.append(icon)
	for i in pool.size():
		var icon: ColorRect = pool[i]
		if i >= nodes.size() or not is_instance_valid(nodes[i]):
			icon.visible = false
			continue
		# Never on still-fogged ground, even if it's technically within the
		# current view window — a Moleman/Ritual Node you haven't actually
		# walked near yet shouldn't show up as a free spoiler.
		if _minimap_fog_node == null or not _minimap_fog_node.is_world_pos_explored(nodes[i].global_position):
			icon.visible = false
			continue
		var frac := _world_to_view_frac(nodes[i].global_position, view_center_world, view_span_world)
		if frac.x < 0.0 or frac.x > 1.0 or frac.y < 0.0 or frac.y > 1.0:
			icon.visible = false
			continue
		icon.visible = true
		icon.color = color
		icon.position = frac * box_size - icon.size / 2.0

const MOLEMAN_MARKER_COLOR: Color = Color(0.8, 0.55, 0.25)
const RITUAL_NODE_MARKER_COLOR: Color = Color(1.0, 0.95, 0.5)

# Current room's explored-area overview, read straight from whichever
# fog_of_war.gd node is in the current scene — see that script's own
# get_minimap_texture()/get_world_rect(). Falls back to the plain "MINIMAP"
# label in any scene without one (no TileMap/fog system, e.g. practice room).
func _update_minimap() -> void:
	if _minimap_fog_node == null or not is_instance_valid(_minimap_fog_node):
		_minimap_fog_node = get_tree().get_first_node_in_group("fog_of_war")
	var elana = get_tree().get_first_node_in_group("player")
	if _minimap_fog_node == null or elana == null:
		_minimap_label.visible = true
		_minimap_texture_rect.visible = false
		_minimap_dot.visible = false
		for icon in _minimap_moleman_icons: icon.visible = false
		for icon in _minimap_ritual_icons: icon.visible = false
		return
	_minimap_label.visible = false
	_minimap_texture_rect.visible = true
	_minimap_dot.visible = true
	_minimap_texture_rect.texture = _minimap_fog_node.get_minimap_texture()
	var world_rect: Rect2 = _minimap_fog_node.get_world_rect()
	var frac: Vector2 = (elana.global_position - world_rect.position) / world_rect.size
	frac = frac.clamp(Vector2.ZERO, Vector2.ONE)
	var mat: ShaderMaterial = _minimap_texture_rect.material
	mat.set_shader_parameter("view_center", frac)
	# Equal WORLD-space span on both axes (not an equal UV fraction of each —
	# see the shader's own comment) so the sampled window is a true square
	# regardless of the room's own aspect ratio.
	var span_uv := Vector2(MINIMAP_ZOOM_WORLD_SPAN / world_rect.size.x, MINIMAP_ZOOM_WORLD_SPAN / world_rect.size.y)
	mat.set_shader_parameter("view_span", span_uv)
	mat.set_shader_parameter("terrain_tex", _minimap_fog_node.get_terrain_texture())
	var box_size: Vector2 = _minimap_panel.size
	_minimap_dot.position = box_size / 2.0 - _minimap_dot.size / 2.0
	var zoom_span_world := Vector2(MINIMAP_ZOOM_WORLD_SPAN, MINIMAP_ZOOM_WORLD_SPAN)
	_update_group_markers(_minimap_moleman_icons, "moleman", MOLEMAN_MARKER_COLOR, _minimap_panel,
		box_size, elana.global_position, zoom_span_world)
	_update_group_markers(_minimap_ritual_icons, "ritual_node", RITUAL_NODE_MARKER_COLOR, _minimap_panel,
		box_size, elana.global_position, zoom_span_world)

	if full_map_open:
		_update_full_map(elana, world_rect)

func _make_indicator_label(parent: Control, top: int) -> Label:
	var lbl = Label.new()
	lbl.anchor_left = 0.0
	lbl.anchor_right = 1.0
	lbl.offset_top = top
	lbl.offset_bottom = top + 16
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8))
	parent.add_child(lbl)
	return lbl

func _select_slot(idx: int):
	quickslot_slot_nodes[selected_slot].set_selected(false)
	selected_slot = idx
	quickslot_slot_nodes[selected_slot].set_selected(true)

const INVENTORY_UI = "res://assets/inventory_roll_assets/"

func _setup_inventory():
	var layer = CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_gameplay_layers.append(layer)

	# Pre-composited background (sheet + pocket grid + description patch +
	# scroll caps + ties, all baked into one texture) — the art pack's own
	# "easy way", instead of placing each part separately. Native size
	# matches the window exactly (440x624, positions.txt), no stretch needed.
	inventory_overlay = TextureRect.new()
	inventory_overlay.texture = load(INVENTORY_UI + "window/inventory_roll_empty.png")
	inventory_overlay.anchor_left = 0.5
	inventory_overlay.anchor_right = 0.5
	inventory_overlay.anchor_top = 0.5
	inventory_overlay.anchor_bottom = 0.5
	inventory_overlay.offset_left = -220.0
	inventory_overlay.offset_right = 220.0
	inventory_overlay.offset_top = -312.0
	inventory_overlay.offset_bottom = 312.0
	inventory_overlay.visible = false
	layer.add_child(inventory_overlay)

	# Title text, centered on the title_tag plate baked into the background
	# (positions.txt: "title text x=128 y=32 184x56, centered on the tag").
	var title = Label.new()
	title.text = "INVENTORY"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", preload("res://assets/fonts/miner_label.tres"))
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(0.92, 0.87, 0.72))
	title.position = Vector2(128, 32)
	title.size = Vector2(184, 56)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inventory_overlay.add_child(title)

	# 25-slot grid, positioned exactly over the pocket grid lines already
	# baked into the background (positions.txt: "first slot x=72 y=96 56x56,
	# 4px gap, 5 columns, 5 rows").
	var grid = GridContainer.new()
	grid.columns = 5
	grid.position = Vector2(72, 96)
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	inventory_overlay.add_child(grid)

	for i in 25:
		var slot = ItemSlot.new()
		slot.slot_index = i
		slot.slot_type = ItemSlot.SlotType.INVENTORY
		slot.custom_minimum_size = Vector2(56, 56)
		grid.add_child(slot)
		inventory_slot_nodes.append(slot)

	# Description text — whichever slot is currently hovered, refreshed
	# live from _process() (positions.txt: "description text x=80 y=436 280x96").
	_inventory_desc_label = Label.new()
	_inventory_desc_label.position = Vector2(80, 436)
	_inventory_desc_label.size = Vector2(280, 96)
	_inventory_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_inventory_desc_label.add_theme_font_size_override("font_size", 13)
	_inventory_desc_label.add_theme_color_override("font_color", Color(0.85, 0.8, 0.7))
	_inventory_desc_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inventory_overlay.add_child(_inventory_desc_label)

	# Close button — hand-built like the skill tree's invest button, texture
	# swapped by hand between the pack's normal/hover/pressed states
	# (positions.txt: "close button 48x48, suggested x=392 y=0").
	var close_btn = Button.new()
	close_btn.flat = true
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close_btn.position = Vector2(392, 0)
	close_btn.size = Vector2(48, 48)

	var close_bg = TextureRect.new()
	close_bg.texture = load(INVENTORY_UI + "buttons/close_normal.png")
	close_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	close_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	close_btn.add_child(close_bg)

	close_btn.button_down.connect(func(): close_bg.texture = load(INVENTORY_UI + "buttons/close_pressed.png"))
	close_btn.button_up.connect(func(): close_bg.texture = load(INVENTORY_UI + "buttons/close_hover.png"))
	close_btn.mouse_entered.connect(func(): close_bg.texture = load(INVENTORY_UI + "buttons/close_hover.png"))
	close_btn.mouse_exited.connect(func(): close_bg.texture = load(INVENTORY_UI + "buttons/close_normal.png"))
	close_btn.pressed.connect(_toggle_inventory)
	inventory_overlay.add_child(close_btn)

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
	char_overlay = ColorRect.new()
	char_overlay.color = Color(0.08, 0.08, 0.1, 0.88)
	char_overlay.anchor_left = 0.05
	char_overlay.anchor_right = 0.95
	char_overlay.anchor_top = 0.05
	char_overlay.anchor_bottom = 1.0
	char_overlay.offset_bottom = -184
	char_overlay.visible = false
	layer.add_child(char_overlay)

	var center = CenterContainer.new()
	center.anchor_right = 1.0
	center.anchor_bottom = 1.0
	char_overlay.add_child(center)

	var vbox = VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(320, 0)
	vbox.add_theme_constant_override("separation", 10)
	center.add_child(vbox)

	var title = Label.new()
	title.text = "CHARACTER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.92, 0.87, 0.72))
	vbox.add_child(title)

	_char_spacer(vbox, 4)
	_stat_labels["level"] = _char_row(vbox, "Level")
	_stat_labels["xp"] = _char_row(vbox, "XP")
	_char_divider(vbox)

	var section = Label.new()
	section.text = "STATS"
	section.add_theme_font_size_override("font_size", 15)
	section.add_theme_color_override("font_color", Color(0.55, 0.55, 0.72))
	vbox.add_child(section)

	for entry: Array in [
		["Max HP", "max_hp"], ["Attack DMG", "attack"], ["Magic DMG", "magic"],
		["Speed", "speed"], ["Attack Speed", "attack_speed"], ["HP Regen", "hp_regen"],
		["Defense", "defense"], ["Dodge Chance", "dodge_chance"], ["Elemental Resist", "elem_resist_display"],
		["Hazard Resist", "hazard_resist"], ["Crit Chance", "crit_chance"], ["Crit Damage", "crit_damage"]
	]:
		_stat_labels[entry[1]] = _char_row(vbox, entry[0])

func _char_row(parent: VBoxContainer, label_text: String) -> Label:
	var row = HBoxContainer.new()
	parent.add_child(row)
	var lbl = Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_color_override("font_color", Color(0.72, 0.72, 0.85))
	lbl.add_theme_font_size_override("font_size", 16)
	row.add_child(lbl)
	var val = Label.new()
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.custom_minimum_size = Vector2(110, 0)
	val.add_theme_color_override("font_color", Color.WHITE)
	val.add_theme_font_size_override("font_size", 16)
	row.add_child(val)
	return val

func _char_spacer(parent: VBoxContainer, height: int) -> void:
	var s = Control.new()
	s.custom_minimum_size = Vector2(0, height)
	parent.add_child(s)

func _char_divider(parent: VBoxContainer) -> void:
	_char_spacer(parent, 2)
	var div = ColorRect.new()
	div.color = Color(0.3, 0.3, 0.45, 0.6)
	div.custom_minimum_size = Vector2(0, 1)
	parent.add_child(div)
	_char_spacer(parent, 2)

func _set_stat(key: String, value: String, boosted: bool = false) -> void:
	_stat_labels[key].text = value
	var color = Color(0.35, 1.0, 0.45) if boosted else Color.WHITE
	_stat_labels[key].add_theme_color_override("font_color", color)

func refresh_character_screen() -> void:
	if _stat_labels.is_empty():
		return
	_stat_labels["level"].text = str(GameData.level)
	_stat_labels["xp"].text = "%d / %d" % [GameData.xp, GameData.xp_to_next()]
	_set_stat("max_hp", str(GameData.max_hp))
	_set_stat("attack", str(int(float(GameData.get_attack_damage()) * GameData.damage_multiplier)), GameData.damage_multiplier != 1.0)
	_set_stat("magic", str(int(float(GameData.get_magic_damage()) * GameData.damage_multiplier)), GameData.damage_multiplier != 1.0)
	var boosted_speed = GameData.base_speed * (1.0 + GameData.move_speed_herb_bonus / 100.0)
	_set_stat("speed", "%.0f" % boosted_speed, GameData.move_speed_herb_bonus > 0.0)
	var spd_total = min(GameData.attack_speed_stat + GameData.weapon_attack_speed + GameData.attack_speed_herb_bonus, 100)
	_set_stat("attack_speed", "%.2fs" % max(0.05, abs(spd_total - 100.0) / 100.0), GameData.attack_speed_herb_bonus > 0)
	_set_stat("hp_regen", "%.1f / sec" % (GameData.hp_regen + GameData.hp_regen_herb_bonus), GameData.hp_regen_herb_bonus > 0)
	_set_stat("defense", str(GameData.get_defense()))
	_set_stat("dodge_chance", "%.0f%%" % (GameData.dodge_chance * 100.0))
	# Ant Queen's death reward — see elana.gd's take_damage() and
	# GameData.HAZARD_DAMAGE_REDUCTION. 0% until she's actually defeated
	# (or the dev toggle is flipped on).
	var hazard_resist_pct = GameData.HAZARD_DAMAGE_REDUCTION * 100.0 if GameData.ant_queen_defeated else 0.0
	_set_stat("hazard_resist", "%.0f%%" % hazard_resist_pct, GameData.ant_queen_defeated)
	_set_stat("crit_chance", "%.0f%%" % (GameData.glint_crit_chance * 100.0), GameData.glint_crit_chance > 0.0)
	_set_stat("crit_damage", "%.2fx" % GameData.glint_crit_dmg_mult, GameData.glint_crit_dmg_mult > 1.5)
	var resist_element := ""
	if GameData.active_herb != null:
		match GameData.active_herb.item_id:
			"herbElementalFire": resist_element = "fire"
			"herbElementalFrost": resist_element = "frost"
			"herbElementalElec": resist_element = "elec"
	var resist_val = GameData.get_elemental_resist_for(resist_element)
	_stat_labels["elem_resist_display"].text = "%.0f%%" % (resist_val * 100.0)
	var resist_color = Color.WHITE
	match resist_element:
		"fire": resist_color = Color(0.95, 0.35, 0.1)
		"frost": resist_color = Color(0.4, 0.75, 0.95)
		"elec": resist_color = Color(0.95, 0.9, 0.15)
	_stat_labels["elem_resist_display"].add_theme_color_override("font_color", resist_color)

# ── Shared skill tree UI ─────────────────────────────────────────────────────
# Both trees (Elana and Glint) are built and refreshed by the same code;
# each tree only supplies data, layout, and colors.

const SKILL_NODE_LOCKED_COLOR := Color(0.45, 0.45, 0.45)

const ELANA_TREE_PALETTE := {
	"maxed":       Color(0.6, 1.0, 0.6),
	"maxed_skill": Color(1.0, 0.85, 0.3),
	"avail":       Color(0.85, 1.0, 0.85),
	"avail_skill": Color(1.0, 0.75, 0.4),
	"invested":    Color(0.5, 0.8, 0.5),
}

const GLINT_TREE_PALETTE := {
	"maxed":       Color(0.55, 0.95, 1.0),
	"maxed_skill": Color(0.55, 0.95, 1.0),
	"avail":       Color(0.8, 0.95, 1.0),
	"avail_skill": Color(0.8, 0.95, 1.0),
	"invested":    Color(0.4, 0.7, 0.85),
}

# Builds overlay, title, SP label, hint, scrollable canvas, connection lines,
# section labels, and node buttons. Returns the pieces the caller keeps.
func _build_tree_overlay(cfg: Dictionary) -> Dictionary:
	var layer = CanvasLayer.new()
	layer.layer = cfg["layer"]
	add_child(layer)
	_gameplay_layers.append(layer)

	# Which tree's own asset pack to pull every texture from — both packs
	# mirror each other's folder structure, so the same build code works for
	# either, it's only the root that differs.
	var asset_root: String = cfg.get("asset_root", SKILL_UI)

	# Window width hugs the actual tree content instead of a fixed percentage
	# of the screen (which left huge empty gaps on both sides for narrower
	# trees) — centered, with WINDOW_PAD of breathing room on each side so
	# the containers aren't flush against the window's own edge.
	const WINDOW_PAD = 60.0
	const TOP_CHROME = 45.0    # room reserved at the top before the tree content starts
	# Same gap as between the branch containers themselves (PATH_GAP - LEFT_PAD
	# - SIDE_PAD = 75 - 36 - 20 = 19, in _setup_skill_tree) so the vertical
	# spacing above the info panel reads consistently with the horizontal one.
	const CONTAINER_GAP = 19.0
	const INFO_PANEL_HEIGHT = 140.0
	const BOTTOM_PAD = 25.0    # breathing room below the info panel, inside the window
	var overlay_width: float = cfg["content_size"].x + WINDOW_PAD * 2.0
	# Height hugs the actual content height too (title/hint + tree content +
	# a deliberate small gap + info panel + bottom padding) — stacked exactly,
	# not left to an accidental byproduct of the anchor math.
	var overlay_height: float = TOP_CHROME + cfg["content_size"].y + CONTAINER_GAP + INFO_PANEL_HEIGHT + BOTTOM_PAD
	var overlay: Control = _make_9slice("containers_9slice/tree_container.png", asset_root, 64)
	overlay.anchor_left = 0.5
	overlay.anchor_right = 0.5
	overlay.offset_left = -overlay_width / 2.0
	overlay.offset_right = overlay_width / 2.0
	overlay.anchor_top = 0.04
	overlay.anchor_bottom = 0.04
	# Per-tree vertical nudge for the whole window — 0 unless a cfg explicitly
	# asks for it (only Glint's does), so this never shifts Elana's window.
	var window_y_offset: float = cfg.get("window_y_offset", 0.0)
	overlay.offset_top = window_y_offset
	overlay.offset_bottom = overlay_height + window_y_offset
	overlay.visible = false
	layer.add_child(overlay)

	# Title text sits inside a wood 9-slice frame, sized to fit whatever the
	# title string measures out to (no fixed box — grows/shrinks with the text).
	const TITLE_PAD_X = 90.0
	const TITLE_PAD_Y = 26.0
	var title = Label.new()
	title.text = cfg["title"]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", preload("res://assets/fonts/miner_label.tres"))
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", cfg["accent_color"])
	title.set_anchors_preset(Control.PRESET_FULL_RECT)

	var title_text_size: Vector2 = title.get_minimum_size()
	var title_size := Vector2(max(title_text_size.x + TITLE_PAD_X, 64.0), max(title_text_size.y + TITLE_PAD_Y, 32.0))
	var title_bg := _make_9slice("buttons/9slice/wood_normal.png", asset_root)
	title_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if cfg.get("title_straddle_top", false):
		# Sits ON the window's top border (vertically centered on it), same
		# idea as the branch title tabs straddling their container's top edge.
		title_bg.position = Vector2(16 + 50.0, -title_size.y / 2.0 + 22.0)
	else:
		title_bg.position = Vector2(16, 8)
	title_bg.size = title_size
	title_bg.add_child(title)
	overlay.add_child(title_bg)

	# SP badge — anchored to the top-right corner, sized to hug the text (same
	# auto-fit idea as the title frame, just growing leftward instead of
	# rightward since it's pinned by its right edge).
	var sp_label = Label.new()
	sp_label.text = "0 SP Available"
	sp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sp_label.add_theme_font_size_override("font_size", 22)
	sp_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.25))
	sp_label.set_anchors_preset(Control.PRESET_FULL_RECT)

	var sp_bg := _make_9slice("containers_9slice/panel/sp_badge.png", asset_root)
	sp_bg.anchor_left = 1.0
	sp_bg.anchor_right = 1.0
	sp_bg.add_child(sp_label)
	overlay.add_child(sp_bg)
	_resize_sp_badge(sp_bg, sp_label, cfg.get("sp_right_margin", 10.0), cfg.get("sp_top_margin", 8.0))

	# Bottom info panel — shows whatever node is currently selected (click a
	# node to select, doesn't spend SP by itself anymore) and an explicit
	# Invest button to actually spend on it. Plain Label/Panel for now, no
	# sprite art yet (explicit: "dont use the sprites i added okay").
	var scroll = ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = TOP_CHROME
	scroll.offset_bottom = -(CONTAINER_GAP + INFO_PANEL_HEIGHT + BOTTOM_PAD)
	# Overlay width is content width + WINDOW_PAD on each side (see above),
	# so centering the content just means insetting by that same pad.
	scroll.offset_left = WINDOW_PAD
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	overlay.add_child(scroll)

	var info_panel := _make_9slice("containers_9slice/panel/stone_light.png", asset_root)
	info_panel.anchor_top = 1.0
	info_panel.anchor_bottom = 1.0
	if cfg.has("container_span"):
		# Flush to the combined width of the 4 branch containers above it
		# (left edge at WINDOW_PAD, same as where they start) instead of
		# spanning the overlay's own width, which doesn't line up with them.
		info_panel.anchor_left = 0.0
		info_panel.anchor_right = 0.0
		info_panel.offset_left = WINDOW_PAD
		info_panel.offset_right = WINDOW_PAD + cfg["container_span"]
	else:
		info_panel.anchor_left = 0.0
		info_panel.anchor_right = 1.0
		info_panel.offset_left = 10
		info_panel.offset_right = -10
	info_panel.offset_top = -(BOTTOM_PAD + INFO_PANEL_HEIGHT) - 22.0
	info_panel.offset_bottom = -BOTTOM_PAD - 22.0
	overlay.add_child(info_panel)

	# Sized so top/bottom margins from info_panel's own edges match exactly:
	# (INFO_PANEL_HEIGHT - INFO_ICON_SIZE) / 2 = (140 - 112) / 2 = 14, same as
	# the top margin already in use.
	const INFO_ICON_MARGIN_OUTER = 14.0
	const INFO_ICON_SIZE = 112.0
	var info_icon_frame := _make_9slice("containers_9slice/panel/inset.png", asset_root)
	info_icon_frame.position = Vector2(INFO_ICON_MARGIN_OUTER, INFO_ICON_MARGIN_OUTER)
	info_icon_frame.size = Vector2(INFO_ICON_SIZE, INFO_ICON_SIZE)
	info_panel.add_child(info_icon_frame)

	# Selected node's own icon, centered in the inset frame (48x48, per the
	# asset pack's own "icon centred inside the frame" sizing convention).
	const INFO_SEL_ICON_SIZE = 48.0
	var info_icon = TextureRect.new()
	info_icon.position = Vector2(INFO_ICON_MARGIN_OUTER, INFO_ICON_MARGIN_OUTER) + Vector2(1, 1) * (INFO_ICON_SIZE - INFO_SEL_ICON_SIZE) / 2.0
	info_icon.size = Vector2(INFO_SEL_ICON_SIZE, INFO_SEL_ICON_SIZE)
	info_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_icon.visible = false
	info_panel.add_child(info_icon)

	# One shared size for every label in this panel (name included) — the
	# name is told apart by color (gold), not by being a different size.
	const INFO_FONT_SIZE = 20
	const INFO_TEXT_COL_X = 134.0
	const INFO_VALUE_COL_X = 600.0

	var info_rank_label = Label.new()
	info_rank_label.position = Vector2(INFO_ICON_MARGIN_OUTER, 98)
	info_rank_label.size = Vector2(INFO_ICON_SIZE, 20)
	info_rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_rank_label.add_theme_font_size_override("font_size", INFO_FONT_SIZE)
	info_rank_label.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	info_panel.add_child(info_rank_label)

	var info_name_label = Label.new()
	info_name_label.position = Vector2(INFO_TEXT_COL_X, 10)
	info_name_label.add_theme_font_size_override("font_size", INFO_FONT_SIZE)
	info_name_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.25))
	info_panel.add_child(info_name_label)

	# Thin rule under the name that starts solid and breaks up into fading
	# dots toward the right.
	var info_name_divider := preload("res://fading_dots_line.gd").new()
	info_name_divider.position = Vector2(INFO_TEXT_COL_X, 28)
	info_name_divider.size = Vector2(INFO_VALUE_COL_X - INFO_TEXT_COL_X - 16, 8)
	info_name_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_panel.add_child(info_name_divider)

	var info_branch_label = Label.new()
	info_branch_label.position = Vector2(INFO_TEXT_COL_X, 38)
	info_branch_label.add_theme_font_size_override("font_size", INFO_FONT_SIZE)
	info_panel.add_child(info_branch_label)

	var info_desc_label = Label.new()
	info_desc_label.position = Vector2(INFO_TEXT_COL_X, 60)
	info_desc_label.size = Vector2(INFO_VALUE_COL_X - INFO_TEXT_COL_X - 16, 60)
	info_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	info_desc_label.add_theme_font_size_override("font_size", INFO_FONT_SIZE)
	info_desc_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
	info_panel.add_child(info_desc_label)

	# Right-hand column — current/next rank value and (if relevant) what's
	# still needed, stacked to the right of the name/branch/description text.
	var info_current_label = Label.new()
	info_current_label.position = Vector2(INFO_VALUE_COL_X, 36)
	info_current_label.add_theme_font_size_override("font_size", INFO_FONT_SIZE)
	info_current_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
	info_panel.add_child(info_current_label)

	var info_next_label = Label.new()
	info_next_label.position = Vector2(INFO_VALUE_COL_X, 62)
	info_next_label.add_theme_font_size_override("font_size", INFO_FONT_SIZE)
	info_next_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
	info_panel.add_child(info_next_label)

	var info_needs_label = Label.new()
	info_needs_label.position = Vector2(INFO_VALUE_COL_X, 88)
	info_needs_label.add_theme_font_size_override("font_size", INFO_FONT_SIZE)
	info_needs_label.add_theme_color_override("font_color", Color(0.65, 0.65, 0.65))
	info_panel.add_child(info_needs_label)

	# Wood 9-slice button instead of the flat StyleBoxFlat one — a plain flat
	# Button (for click/disabled handling) with a NinePatchRect backing whose
	# texture gets swapped by hand between the pack's normal/hover/pressed/
	# disabled states, same pattern as the skill node frames.
	var invest_button := Button.new()
	invest_button.flat = true
	invest_button.focus_mode = Control.FOCUS_NONE
	invest_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	invest_button.anchor_left = 1.0
	invest_button.anchor_right = 1.0
	invest_button.anchor_top = 0.5
	invest_button.anchor_bottom = 0.5
	invest_button.offset_left = -160
	invest_button.offset_right = -20
	invest_button.offset_top = -30
	invest_button.offset_bottom = 30
	invest_button.disabled = true

	var invest_bg := _make_9slice("buttons/9slice/wood_disabled.png", asset_root)
	invest_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	invest_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	invest_button.add_child(invest_bg)

	var invest_label := Label.new()
	invest_label.text = "INVEST\n1 SP"
	invest_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	invest_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	invest_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	invest_label.add_theme_color_override("font_color", Color(0.92, 0.87, 0.72))
	invest_label.add_theme_font_size_override("font_size", 20)
	invest_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	invest_button.add_child(invest_label)

	invest_button.button_down.connect(func():
		if not invest_button.disabled:
			invest_bg.texture = _tree_tex(asset_root, "buttons/9slice/wood_pressed.png"))
	invest_button.button_up.connect(func():
		if not invest_button.disabled:
			invest_bg.texture = _tree_tex(asset_root, "buttons/9slice/wood_hover.png"))
	invest_button.mouse_entered.connect(func():
		if not invest_button.disabled:
			invest_bg.texture = _tree_tex(asset_root, "buttons/9slice/wood_hover.png"))
	invest_button.mouse_exited.connect(func():
		if not invest_button.disabled:
			invest_bg.texture = _tree_tex(asset_root, "buttons/9slice/wood_normal.png"))
	info_panel.add_child(invest_button)

	# Border "ring" shown over whichever node is currently selected — one
	# shared Control repositioned on click rather than a per-button style
	# override, simplest way to show selection without touching each node's
	# own look.
	var selection_ring_style = StyleBoxFlat.new()
	selection_ring_style.bg_color = Color(0, 0, 0, 0)
	selection_ring_style.set_border_width_all(3)
	selection_ring_style.border_color = Color(1.0, 0.95, 0.3)
	selection_ring_style.set_corner_radius_all(4)
	var selection_ring = Panel.new()
	selection_ring.add_theme_stylebox_override("panel", selection_ring_style)
	selection_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	selection_ring.visible = false

	var content = Control.new()
	content.custom_minimum_size = cfg["content_size"]
	scroll.add_child(content)

	# Per-path bordered container — drawn first so everything else (lines,
	# labels, nodes) layers on top of its body. The title tab is deferred
	# until after the line drawer below, so the connector lines pass BEHIND
	# each tab instead of drawing over it. Optional: only Elana's tree
	# currently sets this.
	var deferred_tabs: Array = []
	for pc in cfg.get("path_containers", []):
		var rect: Rect2 = pc["rect"]
		var box := _make_9slice(pc["texture"], asset_root)
		box.position = rect.position
		box.size = rect.size
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(box)
		deferred_tabs.append(pc)

	var drawer = preload("res://skill_line_drawer.gd").new()
	drawer.set_anchors_preset(Control.PRESET_FULL_RECT)
	drawer.node_positions = cfg["positions"]
	drawer.connections = cfg["connections"]
	drawer.node_colors = cfg.get("node_colors", {})
	content.add_child(drawer)

	# Branch title tab — its own 9-slice badge (not just plain text), auto-fit
	# to the label like the main window title, sitting flush on the
	# container's top edge, centered, overlapping its header stripe and
	# (now, by draw order) the connector lines passing beneath it.
	for pc in deferred_tabs:
		var rect: Rect2 = pc["rect"]
		# Miner-label font renders noticeably bigger per character than the
		# body font it replaced here, so this needs more room than the old
		# tight padding gave it.
		const TAB_PAD_X = 50.0
		const TAB_PAD_Y = 22.0
		var tab_font: Font = preload("res://assets/fonts/miner_label.tres")
		var tab_label = Label.new()
		tab_label.text = pc["label"]
		tab_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tab_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tab_label.add_theme_font_override("font", tab_font)
		var tab_font_size: int = 36
		tab_label.add_theme_color_override("font_color", Color.WHITE)
		tab_label.set_anchors_preset(Control.PRESET_FULL_RECT)

		# Measured straight off the font resource (not Label.get_minimum_size,
		# which can under-measure a just-overridden font on a Control that
		# isn't in the tree yet) — long branch names (e.g. "WEAPON
		# ENHANCEMENT") can need more width than their own container has, so
		# shrink just that label's font instead of letting the tab spill out
		# past the container's edges.
		var max_tab_w: float = rect.size.x - 8.0
		var tab_text_w: float = tab_font.get_string_size(pc["label"], HORIZONTAL_ALIGNMENT_LEFT, -1, tab_font_size).x
		if tab_text_w + TAB_PAD_X > max_tab_w:
			var scale: float = (max_tab_w - TAB_PAD_X) / tab_text_w
			tab_font_size = max(14, int(tab_font_size * scale))
			tab_text_w = tab_font.get_string_size(pc["label"], HORIZONTAL_ALIGNMENT_LEFT, -1, tab_font_size).x
		tab_label.add_theme_font_size_override("font_size", tab_font_size)
		var tab_text_size := Vector2(tab_text_w, tab_font.get_height(tab_font_size))

		var tab_w: float = max(tab_text_size.x + TAB_PAD_X, 70.0)
		var tab_h: float = max(tab_text_size.y + TAB_PAD_Y, 20.0)
		var tab_bg := _make_9slice(pc["title_texture"], asset_root)
		tab_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tab_bg.position = Vector2(rect.position.x + (rect.size.x - tab_w) / 2.0, rect.position.y - 25.0)
		tab_bg.size = Vector2(tab_w, tab_h)
		tab_bg.add_child(tab_label)
		content.add_child(tab_bg)

	for sl in cfg["section_labels"]:
		var lbl := Label.new()
		lbl.text = sl[0]
		lbl.position = Vector2(int(sl[1]), 75)
		lbl.add_theme_font_size_override("font_size", 17)
		lbl.add_theme_color_override("font_color", cfg["section_label_color"])
		content.add_child(lbl)

	var buttons: Dictionary = {}
	var frames: Dictionary = {}
	var icons: Dictionary = {}
	var rank_badges: Dictionary = {}
	var ability_nodes: Dictionary = cfg.get("ability_nodes", {})
	var icon_paths: Dictionary = cfg.get("icon_paths", {})
	var rankable_nodes: Dictionary = cfg.get("rankable_nodes", {})
	var on_pressed: Callable = cfg["on_node_pressed"]
	for node_id in cfg["positions"].keys():
		var pos_arr: Array = cfg["positions"][node_id]
		var is_ability: bool = ability_nodes.has(node_id)
		var box_size: float = ABILITY_BOX_SIZE if is_ability else NODE_BOX_SIZE
		# Centered growth — an ability node is bigger than a normal one, but
		# both still share the same grid-slot center so rows/columns line up.
		var grow: float = (box_size - NODE_BOX_SIZE) / 2.0
		var btn := Button.new()
		btn.position = Vector2(pos_arr[0] - grow, pos_arr[1] - grow)
		btn.size = Vector2(box_size, box_size)
		btn.flat = true
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.pressed.connect(on_pressed.bind(node_id))
		content.add_child(btn)
		buttons[node_id] = btn
		drawer.node_sizes[node_id] = box_size

		if cfg.get("use_frames", false):
			var frame := _make_9slice("containers_9slice/%s/locked.png" % ("ability_frame" if is_ability else "skill_frame"), asset_root)
			frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
			frame.set_anchors_preset(Control.PRESET_FULL_RECT)
			btn.add_child(frame)
			frames[node_id] = frame

		if icon_paths.has(node_id):
			const ICON_SIZE = 48.0
			var icon_tr := TextureRect.new()
			icon_tr.position = Vector2((box_size - ICON_SIZE) / 2.0, (box_size - ICON_SIZE) / 2.0)
			icon_tr.size = Vector2(ICON_SIZE, ICON_SIZE)
			icon_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon_tr.texture = _tree_tex(asset_root, "icons/%s_locked.png" % icon_paths[node_id])
			btn.add_child(icon_tr)
			icons[node_id] = {"node": icon_tr, "path": icon_paths[node_id]}

		if rankable_nodes.has(node_id):
			# Native size (20x28), bottom-right corner of the frame, per the
			# asset pack's own convention for badge_plus/rank badges.
			var badge := TextureRect.new()
			badge.size = Vector2(20, 28)
			badge.position = Vector2(box_size - 20 - 2, box_size - 28 - 2)
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			badge.visible = false
			btn.add_child(badge)
			rank_badges[node_id] = badge

	content.add_child(selection_ring)

	return {
		"overlay": overlay, "sp_label": sp_label, "sp_bg": sp_bg, "buttons": buttons, "frames": frames, "icons": icons,
		"rank_badges": rank_badges, "drawer": drawer,
		"info_rank_label": info_rank_label, "info_name_label": info_name_label,
		"info_branch_label": info_branch_label, "info_desc_label": info_desc_label,
		"info_needs_label": info_needs_label, "info_current_label": info_current_label,
		"info_next_label": info_next_label, "invest_button": invest_button, "invest_bg": invest_bg,
		"invest_label": invest_label, "selection_ring": selection_ring, "info_icon": info_icon,
		"node_icon_paths": icon_paths,
		"asset_root": asset_root,
		"node_branch": cfg.get("node_branch", {}),
		"node_colors": cfg.get("node_colors", {}),
		"branch_label_colors": cfg.get("branch_label_colors", {}),
		"sp_right_margin": cfg.get("sp_right_margin", 10.0),
		"sp_top_margin": cfg.get("sp_top_margin", 8.0),
	}

func _refresh_tree(buttons: Dictionary, frames: Dictionary, icons: Dictionary, rank_badges: Dictionary, data: Dictionary, get_level: Callable, can_spend_fn: Callable, drawer, palette: Dictionary, asset_root: String, node_branch: Dictionary) -> void:
	var node_unlocked: Dictionary = {}
	for node_id in buttons.keys():
		if not data.has(node_id):
			continue
		var btn: Button = buttons[node_id]
		var node: Dictionary = data[node_id]
		var cur_lvl: int = get_level.call(node_id)
		var max_lvl: int = int(node["max_level"])
		var is_skill: bool = node["type"] == "skill"
		var can_spend: bool = can_spend_fn.call(node_id)
		var is_maxed: bool = cur_lvl >= max_lvl
		var is_locked: bool = cur_lvl == 0 and not can_spend
		node_unlocked[node_id] = cur_lvl > 0

		if icons.has(node_id):
			var icon_info: Dictionary = icons[node_id]
			icon_info["node"].texture = _tree_tex(asset_root, "icons/%s%s.png" % [icon_info["path"], "_locked" if is_locked else ""])

		if rank_badges.has(node_id):
			var badge: TextureRect = rank_badges[node_id]
			if is_locked:
				badge.visible = false
			else:
				badge.visible = true
				var badge_rank: int = max_lvl if is_maxed else cur_lvl
				badge.texture = _tree_tex(asset_root, "status_icons/rank_badges/rank_%d%s.png" % [badge_rank, "_maxed" if is_maxed else ""])

		if frames.has(node_id):
			# Real frame art carries the locked/can-learn/learned state —
			# no color tint on top of it.
			btn.modulate = Color.WHITE
			var folder := "ability_frame" if is_skill else "skill_frame"
			var state: String
			if cur_lvl > 0:
				state = "learned_" + String(node_branch.get(node_id, "root"))
			elif can_spend:
				state = "can_learn"
			else:
				state = "locked"
			frames[node_id].texture = _tree_tex(asset_root, "containers_9slice/%s/%s.png" % [folder, state])
		elif is_maxed:
			btn.modulate = palette["maxed_skill"] if is_skill else palette["maxed"]
		elif can_spend:
			btn.modulate = palette["avail_skill"] if is_skill else palette["avail"]
		elif cur_lvl > 0:
			btn.modulate = palette["invested"]
		else:
			btn.modulate = SKILL_NODE_LOCKED_COLOR

	if drawer:
		drawer.node_unlocked = node_unlocked
		drawer.queue_redraw()

# Moves the shared yellow selection ring (from `_build_tree_overlay`'s return
# dict) to sit around whichever node button is currently selected, or hides
# it when nothing is selected.
func _update_tree_selection(buttons: Dictionary, info: Dictionary, selected_node: String) -> void:
	var ring: Panel = info["selection_ring"]
	if selected_node == "" or not buttons.has(selected_node):
		ring.visible = false
		return
	var btn: Button = buttons[selected_node]
	ring.position = btn.position - Vector2(4, 4)
	ring.size = btn.size + Vector2(8, 8)
	ring.visible = true

# Fills the bottom info panel for whichever node is selected (name, type,
# description, rank, prereq) and enables/disables the Invest button —
# shared by both Elana's and Glint's trees.
func _update_tree_info_panel(info: Dictionary, selected_node: String, data: Dictionary,
		get_level: Callable, can_spend_fn: Callable) -> void:
	var name_label: Label = info["info_name_label"]
	var branch_label: Label = info["info_branch_label"]
	var desc_label: Label = info["info_desc_label"]
	var rank_label: Label = info["info_rank_label"]
	var needs_label: Label = info["info_needs_label"]
	var current_label: Label = info["info_current_label"]
	var next_label: Label = info["info_next_label"]
	var invest_btn: Button = info["invest_button"]
	var invest_bg: NinePatchRect = info["invest_bg"]
	var invest_label: Label = info["invest_label"]
	var asset_root: String = info.get("asset_root", SKILL_UI)

	if selected_node == "" or not data.has(selected_node):
		name_label.text = "Select a node"
		branch_label.text = ""
		desc_label.text = ""
		rank_label.text = ""
		needs_label.text = ""
		current_label.text = ""
		next_label.text = ""
		invest_btn.disabled = true
		invest_bg.texture = _tree_tex(asset_root, "buttons/9slice/wood_disabled.png")
		invest_label.text = "INVEST\n1 SP"
		if info.get("info_icon"):
			info["info_icon"].visible = false
		return

	var node: Dictionary = data[selected_node]
	var cur_lvl: int = get_level.call(selected_node)
	var max_lvl: int = int(node["max_level"])
	var is_skill: bool = node["type"] == "skill"
	var is_maxed: bool = cur_lvl >= max_lvl
	var can_spend: bool = can_spend_fn.call(selected_node)

	name_label.text = node["name"]
	var node_branch: Dictionary = info.get("node_branch", {})
	var branch_label_colors: Dictionary = info.get("branch_label_colors", {})
	if node_branch.has(selected_node):
		var branch: String = node_branch[selected_node]
		branch_label.text = branch.to_upper()
		branch_label.add_theme_color_override("font_color", branch_label_colors.get(branch, Color.WHITE))
	else:
		branch_label.text = String(node["type"]).to_upper()
	desc_label.text = node.get("desc", "")

	var icon_paths: Dictionary = info.get("node_icon_paths", {})
	var info_icon: TextureRect = info.get("info_icon")
	if info_icon and icon_paths.has(selected_node):
		var is_locked: bool = cur_lvl == 0 and not can_spend
		info_icon.texture = _tree_tex(asset_root, "icons/%s%s.png" % [icon_paths[selected_node], "_locked" if is_locked else ""])
		info_icon.modulate = Color.WHITE
		info_icon.visible = true
	elif info_icon:
		info_icon.visible = false

	if is_maxed:
		rank_label.text = "MAXED"
	elif is_skill:
		rank_label.text = "UNLOCKED" if cur_lvl >= 1 else "LOCKED"
	else:
		rank_label.text = "Rank %d / %d" % [cur_lvl, max_lvl]

	if is_skill:
		current_label.text = "Current value: %s" % ("Unlocked" if cur_lvl >= 1 else "Locked")
		next_label.text = "" if cur_lvl >= 1 else "Next value: Unlocked"
	else:
		current_label.text = "Current value: %s" % _format_scaled_value(node.get("desc", ""), cur_lvl)
		next_label.text = "" if is_maxed else "Next value: %s" % _format_scaled_value(node.get("desc", ""), cur_lvl + 1)

	var prereq: String = node.get("prereq", "")
	if prereq == "":
		needs_label.text = ""
	else:
		var prereq_name: String = data[prereq]["name"] if data.has(prereq) else prereq
		var prereq_met: bool = get_level.call(prereq) > 0
		needs_label.text = "Needs: %s%s" % [prereq_name, "" if prereq_met else " (locked)"]

	invest_btn.disabled = is_maxed or not can_spend
	invest_bg.texture = _tree_tex(asset_root, "buttons/9slice/%s.png" % ("wood_disabled" if invest_btn.disabled else "wood_normal"))
	invest_label.text = "MAXED" if is_maxed else "INVEST\n1 SP"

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

func _setup_skill_tree():
	# Unified positions (all paths on one canvas) — same node graph as before
	# (see `connections` below, unchanged), just a tighter/evenly-spaced grid
	# instead of loosely-scattered pixel values, to match the real mockup's
	# clean box-table look. Columns within a path are COL_W apart, paths
	# themselves are separated by PATH_GAP, rows are ROW_H apart.
	const COL_W = 115.0
	const ROW_H = 105.0
	# Must clear LEFT_PAD(36) + SIDE_PAD(20) = 56 with room to spare, or
	# adjacent containers overlap instead of leaving a visible gap between
	# them (50 was 6px short of even touching exactly).
	const PATH_GAP = 75.0
	# Path-width math uses the bigger ABILITY_BOX_SIZE footprint (not the
	# normal 64x64 one) so there's always room regardless of whether the
	# edge node in a row/column happens to be an ability node or not — the
	# gateway row is entirely abilities, for instance.
	const BOX = ABILITY_BOX_SIZE
	const SIDE_PAD = 20.0  # right/bottom padding between a container's edge and its nodes
	# Left needs more than SIDE_PAD: a col-0 ability node (e.g. life_barrier_skill,
	# blood_fury_skill) grows 8px further left than a normal node would, eating
	# into a uniform margin until it's nearly touching the border.
	const LEFT_PAD = 36.0
	const TOP_PAD = 45.0   # top padding — bigger than SIDE_PAD since it also fits the title tab
	const CONTENT_H = 630.0

	# Starts at LEFT_PAD, not a smaller arbitrary margin, so LIFE's own
	# container left edge (life_x0 - LEFT_PAD) lands at exactly 0 instead of
	# clipping off the left of the scrollable content area.
	var life_x0 = LEFT_PAD
	var agile_x0 = life_x0 + 2 * COL_W + BOX + PATH_GAP
	var elem_x0 = agile_x0 + 2 * COL_W + BOX + PATH_GAP
	var power_x0 = elem_x0 + 3 * COL_W + BOX + PATH_GAP

	# Exact combined span of all 4 containers (LIFE's left edge, which sits
	# at 0, through POWER's right edge) — computed, not guessed, so the
	# window/content width and the bottom info panel can match it exactly
	# instead of drifting out of sync with whatever the grid math produces.
	var container_span: float = power_x0 + COL_W * 2 + BOX + SIDE_PAD
	var content_w: float = container_span + 10.0

	var row0 = 10.0    # shared gateway row (herb mastery / quick digestion / air dash)
	# +190 so the gateway row's nodes (and the connector lines dropping out
	# of them) have clear breathing room above the containers below, instead
	# of nearly touching their top edge.
	var row1 = row0 + 190.0
	var row2 = row1 + ROW_H
	var row3 = row2 + ROW_H
	var row4 = row3 + ROW_H

	# Gateway row is centered across the whole canvas width (not tied to the
	# LIFE path's columns) — three evenly-spaced boxes, centered as one group.
	var gateway_span = COL_W * 2 + BOX
	var gateway_x0 = (content_w - gateway_span) / 2.0

	var positions: Dictionary = {
		# Shared gateway
		"quick_digestion":    [gateway_x0, row0],
		"herb_mastery":       [gateway_x0 + COL_W, row0],
		# Always owned, standalone — deliberately not wired into any prereq chain
		"air_dash_node":      [gateway_x0 + COL_W * 2, row0],

		# Life path
		"vitality":           [life_x0,             row1],
		"iron_body":          [life_x0 + COL_W,     row1],
		"herb_heal_plus":     [life_x0,             row2],
		"overheal_shield":    [life_x0 + COL_W,     row2],
		"last_stand":         [life_x0 + COL_W * 2, row2],
		"fortitude":          [life_x0,             row3],
		"elem_resist":        [life_x0 + COL_W,     row3],
		"bulwark":            [life_x0 + COL_W * 2, row3],
		"life_barrier_skill": [life_x0,             row4],

		# Agile path
		"agility":            [agile_x0,             row1],
		"wall_jump_skill":    [agile_x0 + COL_W,     row1],
		"agility_herb_speed": [agile_x0,             row2],
		"attack_speed_node":  [agile_x0 + COL_W,     row2],
		"flash_stun_skill":   [agile_x0 + COL_W * 2, row2],
		"phantom_blur":       [agile_x0,             row3],
		"luminosity_plus":    [agile_x0 + COL_W,     row3],
		"scouting_distance":  [agile_x0 + COL_W * 2, row3],
		"dodge_roll_skill":   [agile_x0,             row4],
		"double_jump_skill":  [agile_x0 + COL_W,     row4],

		# Elemental path — elemental_potency centered over its 4 sub-columns
		"elemental_potency":  [elem_x0 + COL_W * 1.5, row1],
		"casting_speed":      [elem_x0,               row2],
		"ice_potency":        [elem_x0 + COL_W,       row2],
		"fire_potency":       [elem_x0 + COL_W * 2,   row2],
		"lightning_potency":  [elem_x0 + COL_W * 3,   row2],
		"double_cast":        [elem_x0,               row3],
		"freeze":             [elem_x0 + COL_W,       row3],
		"burn":               [elem_x0 + COL_W * 2,   row3],
		"chain_lightning":    [elem_x0 + COL_W * 3,   row3],
		"shield_wall_skill":  [elem_x0 + COL_W,       row4],
		"fire_blast_skill":   [elem_x0 + COL_W * 2,   row4],
		"storm_skill":        [elem_x0 + COL_W * 3,   row4],

		# Power path
		"power_potency":      [power_x0,             row1],
		"anger_strikes":      [power_x0 + COL_W,     row1],
		"shockwave":          [power_x0 + COL_W * 2, row1],
		"penetration":        [power_x0,             row2],
		"berserker":          [power_x0 + COL_W,     row2],
		"executioner":        [power_x0 + COL_W * 2, row2],
		"bloodlust":          [power_x0,             row3],
		"blood_fury_skill":   [power_x0,             row4],
	}

	var connections: Array = [
		# Herb Mastery → each path root
		["herb_mastery","quick_digestion"],
		["herb_mastery","vitality"],
		["herb_mastery","agility"],
		["herb_mastery","elemental_potency"],
		["herb_mastery","power_potency"],
		# Life
		["vitality","iron_body"], ["vitality","herb_heal_plus"],
		["herb_heal_plus","overheal_shield"], ["herb_heal_plus","last_stand"],
		["herb_heal_plus","fortitude"],
		["fortitude","elem_resist"], ["fortitude","bulwark"],
		["fortitude","life_barrier_skill"],
		# Agile
		["agility","wall_jump_skill"], ["agility","agility_herb_speed"],
		["agility_herb_speed","attack_speed_node"], ["attack_speed_node","flash_stun_skill"],
		["agility_herb_speed","luminosity_plus"], ["agility_herb_speed","phantom_blur"],
		["luminosity_plus","scouting_distance"],
		["phantom_blur","double_jump_skill"], ["phantom_blur","dodge_roll_skill"],
		# Elemental
		["elemental_potency","casting_speed"], ["elemental_potency","ice_potency"],
		["elemental_potency","fire_potency"], ["elemental_potency","lightning_potency"],
		["casting_speed","double_cast"],
		["ice_potency","freeze"], ["freeze","shield_wall_skill"],
		["fire_potency","burn"], ["burn","fire_blast_skill"],
		["lightning_potency","chain_lightning"], ["chain_lightning","storm_skill"],
		# Power
		["power_potency","anger_strikes"], ["power_potency","shockwave"],
		["power_potency","penetration"],
		["penetration","berserker"], ["penetration","executioner"],
		["penetration","bloodlust"], ["bloodlust","blood_fury_skill"],
	]

	var ability_nodes: Dictionary = {}
	var icon_paths: Dictionary = {}
	var rankable_nodes: Dictionary = {}
	var node_colors: Dictionary = {}
	var node_branch: Dictionary = {}
	var branch_label_colors: Dictionary = {}
	for i in SKILL_PATH_BRANCH_NAMES.size():
		branch_label_colors[SKILL_PATH_BRANCH_NAMES[i]] = SKILL_PATH_BRANCH_COLORS[i]
	for node_id in positions.keys():
		if not GameData.SKILL_TREE_DATA.has(node_id):
			continue
		var node: Dictionary = GameData.SKILL_TREE_DATA[node_id]
		if node["type"] == "skill":
			ability_nodes[node_id] = true
		if int(node["max_level"]) > 1:
			rankable_nodes[node_id] = true
		var branch: String = SKILL_PATH_BRANCH_NAMES[int(node.get("path", 0))]
		node_colors[node_id] = SKILL_PIPE_COLORS[int(node.get("path", 0))]
		node_branch[node_id] = branch

		# Icon filenames drop the "_skill"/"_node" suffix node_ids use
		# (e.g. wall_jump_skill -> wall_jump.png); one real naming mismatch
		# the pack has no fix for otherwise.
		var icon_base: String = node_id
		if icon_base.ends_with("_skill"):
			icon_base = icon_base.substr(0, icon_base.length() - "_skill".length())
		elif icon_base.ends_with("_node"):
			icon_base = icon_base.substr(0, icon_base.length() - "_node".length())
		if icon_base == "agility_herb_speed":
			icon_base = "agility_herb_plus"
		icon_paths[node_id] = "%s/%s" % [branch, icon_base]

	var built = _build_tree_overlay({
		"layer": 22,
		"title": "ELANA  ·  SKILL TREE",
		"accent_color": Color(0.85, 0.85, 0.65),
		"content_size": Vector2(content_w, CONTENT_H),
		"container_span": container_span,
		"positions": positions,
		"connections": connections,
		"ability_nodes": ability_nodes,
		"icon_paths": icon_paths,
		"rankable_nodes": rankable_nodes,
		"node_colors": node_colors,
		"node_branch": node_branch,
		"branch_label_colors": branch_label_colors,
		"use_frames": true,
		"sp_right_margin": 74.0,
		"sp_top_margin": 60.0,
		"title_straddle_top": true,
		"section_labels": [],
		"path_containers": [
			{"label": "LIFE", "color": Color(0.3, 0.75, 0.35), "texture": "containers_9slice/panel/branch_life.png",
				"title_texture": "containers_9slice/title_tab/life.png",
				"rect": Rect2(life_x0 - LEFT_PAD, row1 - TOP_PAD, agile_x0 - PATH_GAP - life_x0 + LEFT_PAD + SIDE_PAD, row4 + BOX - (row1 - TOP_PAD) + SIDE_PAD)},
			{"label": "AGILE", "color": Color(0.3, 0.6, 0.85), "texture": "containers_9slice/panel/branch_agile.png",
				"title_texture": "containers_9slice/title_tab/agile.png",
				"rect": Rect2(agile_x0 - LEFT_PAD, row1 - TOP_PAD, elem_x0 - PATH_GAP - agile_x0 + LEFT_PAD + SIDE_PAD, row4 + BOX - (row1 - TOP_PAD) + SIDE_PAD)},
			{"label": "ELEMENTAL", "color": Color(0.65, 0.4, 0.85), "texture": "containers_9slice/panel/branch_elemental.png",
				"title_texture": "containers_9slice/title_tab/elemental.png",
				"rect": Rect2(elem_x0 - LEFT_PAD, row1 - TOP_PAD, power_x0 - PATH_GAP - elem_x0 + LEFT_PAD + SIDE_PAD, row4 + BOX - (row1 - TOP_PAD) + SIDE_PAD)},
			{"label": "POWER", "color": Color(0.85, 0.35, 0.35), "texture": "containers_9slice/panel/branch_power.png",
				"title_texture": "containers_9slice/title_tab/power.png",
				"rect": Rect2(power_x0 - LEFT_PAD, row1 - TOP_PAD, COL_W * 2 + BOX + LEFT_PAD + SIDE_PAD, row4 + BOX - (row1 - TOP_PAD) + SIDE_PAD)},
		],
		"section_label_color": Color(0.6, 0.7, 0.55),
		"on_node_pressed": _on_skill_node_pressed,
	})
	skill_overlay = built["overlay"]
	_skill_sp_label = built["sp_label"]
	_skill_sp_bg = built["sp_bg"]
	_skill_node_buttons = built["buttons"]
	_skill_node_frames = built["frames"]
	_skill_node_icons = built["icons"]
	_skill_node_rank_badges = built["rank_badges"]
	_skill_line_drawer = built["drawer"]
	_skill_info = built
	built["invest_button"].pressed.connect(_on_skill_invest_pressed)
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
	_update_tree_selection(_skill_node_buttons, _skill_info, _skill_selected_node)
	_update_tree_info_panel(_skill_info, _skill_selected_node, GameData.SKILL_TREE_DATA,
		GameData.get_skill_level, GameData.can_spend_skill_point)

func _refresh_skill_tree() -> void:
	_refresh_tree(_skill_node_buttons, _skill_node_frames, _skill_node_icons, _skill_node_rank_badges, GameData.SKILL_TREE_DATA,
		GameData.get_skill_level, GameData.can_spend_skill_point,
		_skill_line_drawer, ELANA_TREE_PALETTE, _skill_info.get("asset_root", SKILL_UI), _skill_info.get("node_branch", {}))
	_refresh_skill_info_panel()

const GLINT_BRANCH_LABEL_COLORS: Dictionary = {
	"root": Color(0.75, 0.75, 0.6), "weapon": Color(0.85, 0.55, 0.35), "herb": Color(0.4, 0.8, 0.45),
}
# Brighter versions of the same 3 colors for the connector pipes — root
# matches Elana's own root brown; weapon/herb are brightened up from the
# real title tab art's own colors (sampled: weapon ~RGB(154,64,16), herb
# ~RGB(47,122,42)).
const GLINT_BRANCH_PIPE_COLORS: Dictionary = {
	"root": Color(0.8, 0.5, 0.15, 0.95), "weapon": Color(0.85, 0.45, 0.15, 0.95), "herb": Color(0.3, 0.85, 0.35, 0.95),
}

func _setup_glint_skill_tree():
	# Only 2 specific gaps were ever flagged as too wide: weapon_damage→
	# crit_chance, and lethal_striker→overcharge (both edge nodes with no
	# row-2 neighbor underneath to visually anchor the gap next to them).
	# Those 2 use a tightened 115px gap; every other gap keeps the original
	# 145px spacing untouched — this does NOT apply Elana's COL_W grid
	# wholesale to Glint's tree.
	const COL_W = 145.0
	const TIGHT_GAP = 115.0
	# Row1 is both branches' top row; weapon's own row2 (its last row) is
	# aligned to herb's row3 (herb's last row) rather than keeping its own
	# separate value, so the two containers come out the same height.
	const ROW1 = 170.0
	const ROW2_HERB = 245.0
	const ROW_LAST = 320.0  # weapon's row2 AND herb's row3 — same y, same container height
	var positions: Dictionary = {
		# Gateway — centered between the two branches
		"g_ore_mastery":      [720, 10],
		"g_quick_feed":       [575, 10],
		# Branch 1 — Weapon Enhancement (left, spine runs left→right)
		"g_weapon_damage":    [36,                    ROW1],
		"g_crit_chance":      [36 + TIGHT_GAP,         ROW1],
		"g_crit_damage":      [36 + TIGHT_GAP,         ROW_LAST],
		"g_weapon_mastery":   [36 + TIGHT_GAP + COL_W, ROW1],
		"g_combo_strike":     [36 + TIGHT_GAP + COL_W * 0.5, ROW_LAST],
		"g_prime_form":       [36 + TIGHT_GAP + COL_W * 1.5, ROW_LAST],
		"g_lethal_striker":   [36 + TIGHT_GAP + COL_W * 2, ROW1],
		"g_executioner":      [36 + TIGHT_GAP + COL_W * 2, ROW_LAST],
		"g_overcharge":       [36 + TIGHT_GAP * 2 + COL_W * 2, ROW1],
		# Branch 2 — Herb Integration (right)
		"g_herb_integration": [840 + COL_W * 1.5, ROW1],
		"g_herb_elemental":   [840,               ROW2_HERB],
		"g_slow":             [840 - COL_W,       ROW_LAST],
		"g_burn":             [840,               ROW_LAST],
		"g_chain":            [840 + COL_W,       ROW_LAST],
		"g_toxic":            [840 + COL_W,       ROW2_HERB],
		"g_lifesteal":        [840 + COL_W * 2,   ROW2_HERB],
		"g_phantom":          [840 + COL_W * 3,   ROW2_HERB],
	}

	var connections: Array = [
		["g_ore_mastery","g_weapon_damage"],
		["g_ore_mastery","g_quick_feed"],
		["g_ore_mastery","g_herb_integration"],
		# Weapon Enhancement spine + dead-ends
		["g_weapon_damage","g_crit_chance"],
		["g_crit_chance","g_crit_damage"],
		["g_crit_chance","g_weapon_mastery"],
		["g_weapon_mastery","g_combo_strike"],
		["g_weapon_mastery","g_prime_form"],
		["g_weapon_mastery","g_lethal_striker"],
		["g_lethal_striker","g_executioner"],
		["g_lethal_striker","g_overcharge"],
		# Herb Integration
		["g_herb_integration","g_herb_elemental"],
		["g_herb_integration","g_toxic"],
		["g_herb_integration","g_lifesteal"],
		["g_herb_integration","g_phantom"],
		["g_herb_elemental","g_slow"],
		["g_herb_elemental","g_burn"],
		["g_herb_elemental","g_chain"],
	]

	# Branch grouping — Glint's data has no "path" field like Elana's, so
	# this is derived structurally from the 3 groups above instead.
	const ROOT_NODES = ["g_ore_mastery", "g_quick_feed"]
	const WEAPON_NODES = ["g_weapon_damage", "g_crit_chance", "g_crit_damage", "g_weapon_mastery",
		"g_combo_strike", "g_prime_form", "g_lethal_striker", "g_executioner", "g_overcharge"]
	const HERB_NODES = ["g_herb_integration", "g_herb_elemental", "g_slow", "g_burn", "g_chain",
		"g_toxic", "g_lifesteal", "g_phantom"]

	var rankable_nodes: Dictionary = {}
	var icon_paths: Dictionary = {}
	var node_branch: Dictionary = {}
	var node_colors: Dictionary = {}
	for node_id in ROOT_NODES:
		node_branch[node_id] = "root"
	for node_id in WEAPON_NODES:
		node_branch[node_id] = "weapon"
	for node_id in HERB_NODES:
		node_branch[node_id] = "herb"

	for node_id in positions.keys():
		if not GameData.GLINT_SKILL_TREE_DATA.has(node_id):
			continue
		var node: Dictionary = GameData.GLINT_SKILL_TREE_DATA[node_id]
		if int(node["max_level"]) > 1:
			rankable_nodes[node_id] = true
		var branch: String = node_branch.get(node_id, "root")
		node_colors[node_id] = GLINT_BRANCH_PIPE_COLORS[branch]
		# Icon filenames drop the "g_" prefix node_ids use (e.g.
		# g_weapon_damage -> weapon/weapon_damage.png); one real naming
		# mismatch the pack has no fix for otherwise.
		var icon_base: String = "elemental" if node_id == "g_herb_elemental" else node_id.substr(2)
		icon_paths[node_id] = "%s/%s" % [branch, icon_base]

	var built = _build_tree_overlay({
		"layer": 23,
		"asset_root": GLINT_SKILL_UI,
		"title": "GLINT  ·  SKILL TREE",
		"accent_color": Color(0.6, 0.9, 1.0),
		"content_size": Vector2(1374, 430),
		"container_span": 1359.0,
		"window_y_offset": 120.0,
		"positions": positions,
		"connections": connections,
		"section_labels": [],
		"section_label_color": Color(0.5, 0.65, 0.75),
		"on_node_pressed": _on_glint_node_pressed,
		"use_frames": true,
		"rankable_nodes": rankable_nodes,
		"icon_paths": icon_paths,
		"node_branch": node_branch,
		"node_colors": node_colors,
		"branch_label_colors": GLINT_BRANCH_LABEL_COLORS,
		"sp_right_margin": 74.0,
		"sp_top_margin": 60.0,
		"title_straddle_top": true,
		"path_containers": [
			{"label": "WEAPON ENHANCEMENT", "texture": "containers_9slice/panel/branch_weapon.png",
				"title_texture": "containers_9slice/title_tab/weapon.png",
				"rect": Rect2(0, 125, 640, 279)},
			{"label": "HERB INTEGRATION", "texture": "containers_9slice/panel/branch_herb.png",
				"title_texture": "containers_9slice/title_tab/herb.png",
				"rect": Rect2(659, 125, 700, 279)},
		],
	})
	glint_skill_overlay = built["overlay"]
	_glint_sp_label = built["sp_label"]
	_glint_sp_bg = built["sp_bg"]
	_glint_node_buttons = built["buttons"]
	_glint_node_frames = built["frames"]
	_glint_node_icons = built["icons"]
	_glint_node_rank_badges = built["rank_badges"]
	_glint_line_drawer = built["drawer"]
	_glint_info = built
	built["invest_button"].pressed.connect(_on_glint_invest_pressed)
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
	_update_tree_selection(_glint_node_buttons, _glint_info, _glint_selected_node)
	_update_tree_info_panel(_glint_info, _glint_selected_node, GameData.GLINT_SKILL_TREE_DATA,
		GameData.get_glint_skill_level, GameData.can_spend_glint_skill_point)

func _refresh_glint_skill_tree() -> void:
	_refresh_tree(_glint_node_buttons, _glint_node_frames, _glint_node_icons, _glint_node_rank_badges, GameData.GLINT_SKILL_TREE_DATA,
		GameData.get_glint_skill_level, GameData.can_spend_glint_skill_point,
		_glint_line_drawer, GLINT_TREE_PALETTE, _glint_info.get("asset_root", SKILL_UI), _glint_info.get("node_branch", {}))
	_refresh_glint_info_panel()

# ── Item/Monster & Herb/Ore dictionaries ("V" / "H") ─────────────────────────
# Book-style: one entry shown per "page" (icon on the left leaf, name+desc on
# the right leaf, a spine down the middle) with Prev/Next to flip through,
# instead of one long scrolling list. Entries themselves are still built
# fresh each time the overlay opens (unlock state only changes on a hit/
# pickup event, not continuously) and cached in an Array so flipping pages
# doesn't rebuild anything. Locked entries show a dimmed icon and "???".

func _build_dex_overlay(title_text: String, accent_color: Color, layer_num: int, categories: Array) -> Dictionary:
	var layer = CanvasLayer.new()
	layer.layer = layer_num
	add_child(layer)
	_gameplay_layers.append(layer)

	var overlay = ColorRect.new()
	overlay.color = Color(0.08, 0.08, 0.1, 0.88)
	overlay.anchor_left = 0.05
	overlay.anchor_right = 0.95
	overlay.anchor_top = 0.05
	overlay.anchor_bottom = 1.0
	overlay.offset_bottom = -184
	overlay.visible = false
	layer.add_child(overlay)

	var title = Label.new()
	title.text = title_text
	title.position = Vector2(16, 8)
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", accent_color)
	overlay.add_child(title)

	# Category tabs — e.g. [["item","Items"], ["monster","Monsters"], ...].
	# Caller wires each button's .pressed and tracks which category is active;
	# this just builds the row and hands back the Button per category key.
	var tabs_hbox = HBoxContainer.new()
	tabs_hbox.add_theme_constant_override("separation", 6)
	tabs_hbox.position = Vector2(16, 32)
	overlay.add_child(tabs_hbox)
	var tab_buttons: Dictionary = {}
	for cat in categories:
		var tab_btn = GameData.make_styled_button(cat[1], Vector2(92, 26), 11)
		tabs_hbox.add_child(tab_btn)
		tab_buttons[cat[0]] = tab_btn

	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 64
	center.offset_bottom = -50
	overlay.add_child(center)

	var book_style = StyleBoxFlat.new()
	book_style.bg_color = Color(0.3, 0.22, 0.14)
	book_style.set_border_width_all(3)
	book_style.border_color = Color(0.16, 0.11, 0.06)
	book_style.set_corner_radius_all(6)
	var book = PanelContainer.new()
	book.add_theme_stylebox_override("panel", book_style)
	book.custom_minimum_size = Vector2(620, 320)
	center.add_child(book)

	var page_hbox = HBoxContainer.new()
	page_hbox.add_theme_constant_override("separation", 0)
	book.add_child(page_hbox)

	var left_page = CenterContainer.new()
	left_page.custom_minimum_size = Vector2(220, 0)
	page_hbox.add_child(left_page)
	var page_icon = ColorRect.new()
	page_icon.custom_minimum_size = Vector2(96, 96)
	left_page.add_child(page_icon)

	var spine = ColorRect.new()
	spine.custom_minimum_size = Vector2(3, 0)
	spine.color = Color(0.16, 0.11, 0.06)
	page_hbox.add_child(spine)

	var right_margin = MarginContainer.new()
	right_margin.add_theme_constant_override("margin_left", 20)
	right_margin.add_theme_constant_override("margin_right", 20)
	right_margin.add_theme_constant_override("margin_top", 20)
	right_margin.add_theme_constant_override("margin_bottom", 20)
	right_margin.custom_minimum_size = Vector2(390, 0)
	page_hbox.add_child(right_margin)

	var right_vbox = VBoxContainer.new()
	right_vbox.add_theme_constant_override("separation", 10)
	right_margin.add_child(right_vbox)

	var page_name = Label.new()
	page_name.add_theme_font_size_override("font_size", 22)
	page_name.add_theme_color_override("font_color", Color(0.95, 0.9, 0.8))
	right_vbox.add_child(page_name)

	var page_desc = Label.new()
	page_desc.add_theme_font_size_override("font_size", 14)
	page_desc.add_theme_color_override("font_color", Color(0.85, 0.8, 0.7))
	page_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	page_desc.custom_minimum_size = Vector2(350, 0)
	right_vbox.add_child(page_desc)

	var nav_hbox = HBoxContainer.new()
	nav_hbox.add_theme_constant_override("separation", 14)
	nav_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	nav_hbox.anchor_left = 0.0
	nav_hbox.anchor_right = 1.0
	nav_hbox.anchor_top = 1.0
	nav_hbox.offset_top = -40
	nav_hbox.offset_bottom = -8
	overlay.add_child(nav_hbox)

	var prev_btn = GameData.make_styled_button("< Prev", Vector2(90, 30), 12)
	nav_hbox.add_child(prev_btn)
	var page_indicator = Label.new()
	page_indicator.add_theme_font_size_override("font_size", 15)
	page_indicator.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nav_hbox.add_child(page_indicator)
	var next_btn = GameData.make_styled_button("Next >", Vector2(90, 30), 12)
	nav_hbox.add_child(next_btn)

	return {
		"overlay": overlay, "page_icon": page_icon, "page_name": page_name,
		"page_desc": page_desc, "page_indicator": page_indicator,
		"prev_btn": prev_btn, "next_btn": next_btn, "tab_buttons": tab_buttons,
	}

# Tints whichever tab button matches active_category, dims the rest — the
# only "selected" feedback these tabs need (they're a radio-button group,
# not real toggle state on the Button itself).
func _highlight_active_dex_tab(tab_buttons: Dictionary, active_category: String) -> void:
	for cat_key in tab_buttons.keys():
		var btn: Button = tab_buttons[cat_key]
		btn.modulate = Color(1.0, 0.95, 0.6) if cat_key == active_category else Color(0.7, 0.7, 0.7)

func _render_dex_page(elements: Dictionary, entries: Array, page: int) -> void:
	if entries.is_empty():
		elements["page_icon"].color = Color(0.2, 0.2, 0.2)
		elements["page_name"].text = "Nothing here yet"
		elements["page_desc"].text = ""
		elements["page_indicator"].text = "0 / 0"
		return
	var entry: Dictionary = entries[page]
	var unlocked: bool = entry["unlocked"]
	elements["page_icon"].color = entry["icon_color"] if unlocked else Color(0.2, 0.2, 0.2)
	elements["page_name"].text = entry["name"] if unlocked else "???"
	elements["page_name"].add_theme_color_override("font_color",
		Color(0.95, 0.9, 0.8) if unlocked else Color(0.5, 0.48, 0.45))
	if not unlocked:
		elements["page_desc"].text = "Not yet discovered."
	elif entry["desc"] != "":
		elements["page_desc"].text = entry["desc"]
	else:
		elements["page_desc"].text = "No recorded description yet."
	elements["page_indicator"].text = "%d / %d" % [page + 1, entries.size()]

func _filter_item_monster_dex(category: String) -> void:
	_item_monster_dex_category = category
	_item_monster_dex_entries = _item_monster_dex_entries_all.filter(
		func(e): return e["category"] == category)
	_item_monster_dex_page = 0
	_highlight_active_dex_tab(_item_monster_dex_elements["tab_buttons"], category)
	_render_dex_page(_item_monster_dex_elements, _item_monster_dex_entries, _item_monster_dex_page)

func _filter_herb_ore_dex(category: String) -> void:
	_herb_ore_dex_category = category
	_herb_ore_dex_entries = _herb_ore_dex_entries_all.filter(
		func(e): return e["category"] == category)
	_herb_ore_dex_page = 0
	_highlight_active_dex_tab(_herb_ore_dex_elements["tab_buttons"], category)
	_render_dex_page(_herb_ore_dex_elements, _herb_ore_dex_entries, _herb_ore_dex_page)

func _setup_item_monster_dex() -> void:
	var built = _build_dex_overlay("ITEMS & MONSTERS", Color(0.85, 0.65, 0.65), 24, [
		["item", "Items"], ["monster", "Monsters"], ["boss", "Bosses"],
		["other", "Others"], ["human", "Humans"],
	])
	_item_monster_dex_overlay = built["overlay"]
	_item_monster_dex_elements = built
	for cat_key in built["tab_buttons"].keys():
		built["tab_buttons"][cat_key].pressed.connect(_filter_item_monster_dex.bind(cat_key))
	built["prev_btn"].pressed.connect(func():
		if _item_monster_dex_entries.is_empty(): return
		_item_monster_dex_page = (_item_monster_dex_page - 1 + _item_monster_dex_entries.size()) % _item_monster_dex_entries.size()
		_render_dex_page(_item_monster_dex_elements, _item_monster_dex_entries, _item_monster_dex_page))
	built["next_btn"].pressed.connect(func():
		if _item_monster_dex_entries.is_empty(): return
		_item_monster_dex_page = (_item_monster_dex_page + 1) % _item_monster_dex_entries.size()
		_render_dex_page(_item_monster_dex_elements, _item_monster_dex_entries, _item_monster_dex_page))

func _setup_herb_ore_dex() -> void:
	var built = _build_dex_overlay("HERBS & ORES", Color(0.65, 0.85, 0.65), 25, [
		["herb", "Herbs"], ["ore", "Ores"],
	])
	_herb_ore_dex_overlay = built["overlay"]
	_herb_ore_dex_elements = built
	for cat_key in built["tab_buttons"].keys():
		built["tab_buttons"][cat_key].pressed.connect(_filter_herb_ore_dex.bind(cat_key))
	built["prev_btn"].pressed.connect(func():
		if _herb_ore_dex_entries.is_empty(): return
		_herb_ore_dex_page = (_herb_ore_dex_page - 1 + _herb_ore_dex_entries.size()) % _herb_ore_dex_entries.size()
		_render_dex_page(_herb_ore_dex_elements, _herb_ore_dex_entries, _herb_ore_dex_page))
	built["next_btn"].pressed.connect(func():
		if _herb_ore_dex_entries.is_empty(): return
		_herb_ore_dex_page = (_herb_ore_dex_page + 1) % _herb_ore_dex_entries.size()
		_render_dex_page(_herb_ore_dex_elements, _herb_ore_dex_entries, _herb_ore_dex_page))

func _refresh_herb_ore_dex() -> void:
	_herb_ore_dex_entries_all.clear()
	for item_id in ItemSlot.ITEM_NAMES.keys():
		var category := "herb" if item_id.begins_with("herb") else ("ore" if item_id.begins_with("ore") else "")
		if category == "":
			continue
		_herb_ore_dex_entries_all.append({
			"category": category,
			"icon_color": ItemSlot.ITEM_COLORS.get(item_id, Color.WHITE),
			"name": ItemSlot.ITEM_NAMES.get(item_id, item_id),
			"desc": ITEM_DESCRIPTIONS.get(item_id, ""),
			"unlocked": GameData.seen_items.has(item_id),
		})
	_filter_herb_ore_dex(_herb_ore_dex_category)

func _refresh_item_monster_dex() -> void:
	_item_monster_dex_entries_all.clear()
	for item_id in ItemSlot.ITEM_NAMES.keys():
		if item_id.begins_with("herb") or item_id.begins_with("ore"):
			continue
		_item_monster_dex_entries_all.append({
			"category": "item",
			"icon_color": ItemSlot.ITEM_COLORS.get(item_id, Color.WHITE),
			"name": ItemSlot.ITEM_NAMES.get(item_id, item_id),
			"desc": ITEM_DESCRIPTIONS.get(item_id, ""),
			"unlocked": GameData.seen_items.has(item_id),
		})
	for monster_id in MonsterData.MONSTER_REGISTRY.keys():
		var entry = MonsterData.MONSTER_REGISTRY[monster_id]
		_item_monster_dex_entries_all.append({
			"category": entry.get("category", "monster"),
			"icon_color": Color(0.6, 0.2, 0.2),
			"name": entry.get("name", "") if entry.get("name", "") != "" else monster_id,
			"desc": entry.get("desc", ""),
			"unlocked": GameData.discovered_monsters.has(monster_id),
		})
	_filter_item_monster_dex(_item_monster_dex_category)

const FULL_MAP_BOX_SIZE: float = 760.0
# World px per side shown at default zoom (no pan) — bigger than the minimap's
# own MINIMAP_ZOOM_WORLD_SPAN since this box has far more screen room, but a
# fixed zoom rather than "always auto-fit the whole room" is what makes
# dragging around actually reveal anything new instead of just letterboxing.
const FULL_MAP_ZOOM_WORLD_SPAN: float = 900.0

func _setup_full_map() -> void:
	var layer = CanvasLayer.new()
	layer.layer = 26
	add_child(layer)
	_gameplay_layers.append(layer)

	_full_map_overlay = ColorRect.new()
	_full_map_overlay.color = Color(0.08, 0.08, 0.1, 0.88)
	_full_map_overlay.anchor_left = 0.05
	_full_map_overlay.anchor_right = 0.95
	_full_map_overlay.anchor_top = 0.05
	_full_map_overlay.anchor_bottom = 1.0
	_full_map_overlay.offset_bottom = -184
	_full_map_overlay.visible = false
	layer.add_child(_full_map_overlay)

	var title = Label.new()
	title.text = "MAP"
	title.position = Vector2(16, 8)
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", Color(0.65, 0.75, 0.85))
	_full_map_overlay.add_child(title)

	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_full_map_overlay.add_child(center)

	var box_style = StyleBoxFlat.new()
	box_style.bg_color = Color(0.04, 0.04, 0.06)
	box_style.set_border_width_all(2)
	box_style.border_color = Color(0.3, 0.3, 0.38)
	_full_map_box = Panel.new()
	_full_map_box.add_theme_stylebox_override("panel", box_style)
	_full_map_box.custom_minimum_size = Vector2(FULL_MAP_BOX_SIZE, FULL_MAP_BOX_SIZE)
	_full_map_box.clip_contents = true
	_full_map_box.mouse_filter = Control.MOUSE_FILTER_STOP
	_full_map_box.gui_input.connect(_on_full_map_gui_input)
	center.add_child(_full_map_box)

	_full_map_texture_rect = TextureRect.new()
	_full_map_texture_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_full_map_texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_full_map_texture_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_full_map_texture_rect.material = preload("res://fullmap_mask_material.tres")
	_full_map_box.add_child(_full_map_texture_rect)

	_full_map_dot = ColorRect.new()
	_full_map_dot.color = Color(0.9, 0.1, 0.1)
	_full_map_dot.size = Vector2(11, 11)
	_full_map_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full_map_box.add_child(_full_map_dot)

# Only called while full_map_open, from _update_minimap() (which already
# looked up the fog node/world_rect once this frame) — unzoomed, the whole
# room's world_rect maps onto the box, Elana's dot sits at her real relative
# position instead of staying fixed at center like the minimap's own dot.
func _update_full_map(elana: Node, world_rect: Rect2) -> void:
	_full_map_texture_rect.texture = _minimap_fog_node.get_minimap_texture()
	var mat: ShaderMaterial = _full_map_texture_rect.material
	mat.set_shader_parameter("terrain_tex", _minimap_fog_node.get_terrain_texture())
	var box_size: Vector2 = _full_map_box.size
	var view_span_world := Vector2(_full_map_zoom_span, _full_map_zoom_span)
	# Centered on Elana plus whatever she's dragged away from that — clamped
	# to world_rect so dragging can't wander off into empty void forever.
	var view_center_world: Vector2 = elana.global_position + _full_map_pan_offset
	view_center_world.x = clamp(view_center_world.x, world_rect.position.x, world_rect.end.x)
	view_center_world.y = clamp(view_center_world.y, world_rect.position.y, world_rect.end.y)

	var frac: Vector2 = (view_center_world - world_rect.position) / world_rect.size
	frac = frac.clamp(Vector2.ZERO, Vector2.ONE)
	mat.set_shader_parameter("view_center", frac)
	mat.set_shader_parameter("view_span", Vector2(view_span_world.x / world_rect.size.x, view_span_world.y / world_rect.size.y))

	var dot_frac := _world_to_view_frac(elana.global_position, view_center_world, view_span_world)
	_full_map_dot.position = dot_frac * box_size - _full_map_dot.size / 2.0
	_update_group_markers(_full_map_moleman_icons, "moleman", MOLEMAN_MARKER_COLOR, _full_map_box,
		box_size, view_center_world, view_span_world)
	_update_group_markers(_full_map_ritual_icons, "ritual_node", RITUAL_NODE_MARKER_COLOR, _full_map_box,
		box_size, view_center_world, view_span_world)

# Click-drag to pan — converts the mouse's screen-px delta into a world-unit
# offset using the same view_span_world/box_size ratio _update_full_map()
# samples with, so the point under the cursor actually stays under it while
# dragging instead of panning at some unrelated rate. Scroll wheel zooms,
# clamped between a close-in and a zoomed-way-out bound.
const FULL_MAP_ZOOM_MIN: float = 250.0
const FULL_MAP_ZOOM_MAX: float = 3000.0
const FULL_MAP_ZOOM_STEP: float = 1.15

func _on_full_map_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_full_map_dragging = event.pressed
		_full_map_last_mouse = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
		_full_map_zoom_span = clamp(_full_map_zoom_span / FULL_MAP_ZOOM_STEP, FULL_MAP_ZOOM_MIN, FULL_MAP_ZOOM_MAX)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_full_map_zoom_span = clamp(_full_map_zoom_span * FULL_MAP_ZOOM_STEP, FULL_MAP_ZOOM_MIN, FULL_MAP_ZOOM_MAX)
	elif event is InputEventMouseMotion and _full_map_dragging:
		var delta: Vector2 = event.position - _full_map_last_mouse
		_full_map_last_mouse = event.position
		var world_per_px: Vector2 = Vector2(_full_map_zoom_span, _full_map_zoom_span) / _full_map_box.size
		_full_map_pan_offset -= delta * world_per_px

func _toggle_full_map():
	var opening = not full_map_open
	_close_all_overlays()
	if opening:
		full_map_open = true
		_full_map_overlay.visible = true
		_full_map_pan_offset = Vector2.ZERO
		_full_map_zoom_span = FULL_MAP_ZOOM_WORLD_SPAN
		_full_map_dragging = false

func _setup_options() -> void:
	_options_layer = CanvasLayer.new()
	_options_layer.layer = 30
	_options_layer.visible = false
	add_child(_options_layer)

	var dim = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.anchor_right = 1.0
	dim.anchor_bottom = 1.0
	_options_layer.add_child(dim)

	_options_panel = ColorRect.new()
	_options_panel.color = Color(0.07, 0.07, 0.1, 0.88)
	_options_panel.anchor_left = 0.30
	_options_panel.anchor_right = 0.70
	_options_panel.anchor_top = 0.33
	_options_panel.anchor_bottom = 0.67
	_options_layer.add_child(_options_panel)

	var title = Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.anchor_right = 1.0
	title.offset_top = 16
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.92, 0.87, 0.72))
	_options_panel.add_child(title)

	var center = CenterContainer.new()
	center.anchor_right = 1.0
	center.anchor_top = 0.0
	center.anchor_bottom = 1.0
	center.offset_top = 48
	_options_panel.add_child(center)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	center.add_child(vbox)

	var resume_btn = _make_option_button("Resume")
	resume_btn.pressed.connect(_toggle_options)
	vbox.add_child(resume_btn)

	var settings_btn = _make_option_button("Settings")
	settings_btn.pressed.connect(_open_options_settings)
	vbox.add_child(settings_btn)

	var title_btn = _make_option_button("Exit to Title")
	title_btn.pressed.connect(_exit_to_title)
	vbox.add_child(title_btn)

	var desktop_btn = _make_option_button("Exit to Desktop")
	desktop_btn.pressed.connect(get_tree().quit)
	vbox.add_child(desktop_btn)

	_options_settings_panel = ColorRect.new()
	_options_settings_panel.color = Color(0.06, 0.06, 0.09, 0.88)
	_options_settings_panel.anchor_left = 0.25
	_options_settings_panel.anchor_right = 0.75
	_options_settings_panel.anchor_top = 0.15
	_options_settings_panel.anchor_bottom = 0.85
	_options_settings_panel.visible = false
	_options_layer.add_child(_options_settings_panel)

	var s_title = Label.new()
	s_title.text = "SETTINGS"
	s_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s_title.anchor_right = 1.0
	s_title.offset_top = 24
	s_title.add_theme_font_size_override("font_size", 24)
	s_title.add_theme_color_override("font_color", Color(0.92, 0.87, 0.72))
	_options_settings_panel.add_child(s_title)

	var s_vbox = VBoxContainer.new()
	s_vbox.add_theme_constant_override("separation", 18)
	s_vbox.anchor_left = 0.08
	s_vbox.anchor_right = 0.92
	s_vbox.offset_top = 70
	_options_settings_panel.add_child(s_vbox)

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
	s_vbox.add_child(mode_label)

	var mode_row = HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 6)
	s_vbox.add_child(mode_row)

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
	s_vbox.add_child(res_label)
	s_vbox.add_child(res_opt)

	for placeholder in ["Master Volume — coming soon", "SFX Volume — coming soon", "Controls — coming soon"]:
		var lbl = Label.new()
		lbl.text = placeholder
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color(0.38, 0.38, 0.5))
		s_vbox.add_child(lbl)

	var back_btn = _make_option_button("Back")
	back_btn.pressed.connect(_close_options_settings)
	s_vbox.add_child(back_btn)

func _make_option_button(label: String) -> Button:
	return GameData.make_styled_button(label)

func _toggle_options() -> void:
	_options_open = not _options_open
	_options_layer.visible = _options_open
	_options_panel.visible = true
	_options_settings_panel.visible = false
	if _options_open:
		_close_all_overlays()
	get_tree().paused = _options_open

func _open_options_settings() -> void:
	_options_panel.visible = false
	_options_settings_panel.visible = true

func _close_options_settings() -> void:
	_options_settings_panel.visible = false
	_options_panel.visible = true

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

# Force-closes the dialogue box, the red instruction prompt, the skip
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

# Full-screen "YOU DIED" overlay — dims the screen, shows the title and a
# hint below it, then waits for literally any key/mouse/joypad press before
# resolving (caught in _input(), see _death_screen_active). elana.gd's die()
# awaits this before it actually does any of the respawn logic.
func show_death_screen() -> void:
	var canvas = CanvasLayer.new()
	canvas.layer = 40
	add_child(canvas)

	var dim = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(dim)

	var title = Label.new()
	title.text = "YOU DIED"
	title.set_anchors_preset(Control.PRESET_CENTER)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 58)
	title.add_theme_color_override("font_color", Color(0.75, 0.08, 0.08))
	title.position = Vector2(-250, -50)
	title.size = Vector2(500, 60)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(title)

	var subtitle = Label.new()
	subtitle.text = "Press any key to return to last save point"
	subtitle.set_anchors_preset(Control.PRESET_CENTER)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 16)
	subtitle.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	subtitle.position = Vector2(-250, 25)
	subtitle.size = Vector2(500, 30)
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(subtitle)

	_death_screen_active = true
	while _death_screen_active:
		await get_tree().process_frame
	canvas.queue_free()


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
	_full_map_overlay.visible = false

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

func _toggle_glint_skill_tree():
	var opening = not glint_tree_open
	_close_all_overlays()
	if opening:
		glint_tree_open = true
		glint_skill_overlay.visible = true

# Dialogue advance is handled in _input(), not _unhandled_input() — it needs
# to win the race against "attack" (bound to the same left-click) regardless
# of whether attack itself is gated off during dialogue, and _input() fires
# before anything else gets a look at the event. set_input_as_handled() then
# stops it from reaching attack/anything else at all this frame.
func _input(event):
	if _death_screen_active:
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
	# Between dialogue lines during a cutscene (e.g. a scripted walk beat, or
	# the gap right before a flash), _dialogue_active is briefly false — keep
	# menus locked for the whole cutscene, not just while a line is up. Also
	# locked for the whole prologue (game start through the Stone Being
	# cutscene), including the free-roam walk to reach her, not just the two
	# explicit cutscenes.
	if GameData.in_cutscene or not GameData.received_stone_being_power:
		return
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

func _use_selected_item() -> void:
	var slot = GameData.quickslot_slots[selected_slot]
	if slot["item"] == "":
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
		GameData.quickslot_slots[selected_slot] = {"item": "", "count": 0}
	if not quick_feed and not quick_digestion:
		item_use_cooldown = ITEM_USE_COOLDOWN
	if GameData.HERB_REGISTRY.has(item_id):
		GameData.apply_herb(item_id)
	elif GameData.ORE_REGISTRY.has(item_id):
		GameData.apply_ore(item_id)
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
	if _prompt_active:
		_update_prompt_position()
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
	if skill_tree_open and _skill_sp_label:
		_skill_sp_label.text = "%d SP Available" % GameData.sp
		_resize_sp_badge(_skill_sp_bg, _skill_sp_label, _skill_info.get("sp_right_margin", 10.0), _skill_info.get("sp_top_margin", 8.0))
		_update_button_modulate_glow(_skill_sp_bg, GameData.sp > 0)
		if GameData.sp != _skill_last_sp:
			_skill_last_sp = GameData.sp
			_refresh_skill_tree()
	if glint_tree_open and _glint_sp_label:
		_glint_sp_label.text = "%d SP Available" % GameData.glint_sp
		_resize_sp_badge(_glint_sp_bg, _glint_sp_label, _glint_info.get("sp_right_margin", 10.0), _glint_info.get("sp_top_margin", 8.0))
		_update_button_modulate_glow(_glint_sp_bg, GameData.glint_sp > 0)
		if GameData.glint_sp != _glint_last_sp:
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
		_herb_icon.texture = _ui_tex("11_herb_indicator/herb_icon.png")
		_herb_icon.modulate = GameData.active_herb.color
		_herb_bar_fill.modulate = GameData.active_herb.color
		_herb_bar_fill.value = clamp(GameData.herb_timer / GameData.herb_max_timer, 0.0, 1.0)
	else:
		_herb_icon.texture = _ui_tex("11_herb_indicator/herb_icon_empty.png")
		_herb_icon.modulate = Color.WHITE
		_herb_bar_fill.value = 0.0
	if GameData.glint_hp > 0.0 and GameData.glint_max_hp > 0.0:
		_ore_icon.texture = _ui_tex("12_ore_indicator/ore_icon.png")
		_ore_icon.modulate = GameData.weapon_color
		_ore_bar_fill.modulate = GameData.weapon_color
		_ore_bar_fill.value = clamp(GameData.glint_hp / GameData.glint_max_hp, 0.0, 1.0)
	else:
		_ore_icon.texture = _ui_tex("12_ore_indicator/ore_icon_empty.png")
		_ore_icon.modulate = Color.WHITE
		_ore_bar_fill.value = 0.0
	# Ability indicator boxes — locked / cooldown / glowing ready
	_update_cooldown_box(_last_stand_style, _last_stand_label, "LS",
		GameData.last_stand_heal_pct > 0.0, GameData.last_stand_cd)
	_update_cooldown_box(_hollowscale_style, _hollowscale_label, "HS",
		GameData.hollowscale_unlocked, GameData.hollowscale_cooldown)
	_update_cooldown_box(_danger_sense_style, _danger_sense_label, "DS",
		GameData.danger_sense_unlocked, GameData.danger_sense_cooldown)
	# Glint stack counters
	_update_stack_label("oc", "Overcharge", GameData.glint_overcharge_stacks, GameData.weapon_color)
	_update_stack_label("cb", "Combo", GameData.glint_combo_stacks, Color.WHITE)
	_update_stack_label("ex", "Executioner", GameData.glint_exec_stacks, Color(1.0, 0.35, 0.35))
	# HP numbers, level, unspent SP badge
	_hp_text.text = "%d / %d" % [GameData.hp, GameData.max_hp]
	_level_label.text = "%d" % GameData.level
	var sp_lines: Array = []
	if GameData.sp > 0:
		sp_lines.append("+%d SP (K)" % GameData.sp)
	if GameData.glint_sp > 0:
		sp_lines.append("+%d SP (G)" % GameData.glint_sp)
	_sp_badge_bg.visible = not sp_lines.is_empty()
	_sp_badge.text = "\n".join(sp_lines)
	if not sp_lines.is_empty():
		var sp_frame = "1" if int(Time.get_ticks_msec() / 400) % 2 == 0 else "2"
		_sp_badge_bg.texture = _ui_tex("10_sp_badge/sp_badge_ready_%s.png" % sp_frame)
	# Glow the S (skill tree) / G (glint skill tree) buttons when points are unspent
	_update_button_modulate_glow(_skill_toggle_btn, GameData.sp > 0)
	_update_button_modulate_glow(_glint_toggle_btn, GameData.glint_sp > 0)
	# Quickslot cooldown wipe
	var cooldown_ratio = (item_use_cooldown / ITEM_USE_COOLDOWN) if GameData.item_use_cooldown_enabled else 0.0
	for slot in quickslot_slot_nodes:
		slot.set_cooldown_ratio(cooldown_ratio)
	# Herb / ore time + name labels
	if GameData.active_herb != null:
		_herb_time_label.text = "%ds" % int(ceil(GameData.herb_timer))
		_herb_name_label.text = GameData.active_herb.herb_name.replace(" Herb", "").to_upper()
	else:
		_herb_time_label.text = ""
		_herb_name_label.text = "—"
	if GameData.glint_hp > 0.0:
		_ore_time_label.text = "%d HP" % int(ceil(GameData.glint_hp))
		_ore_name_label.text = WEAPON_SHORT_NAMES.get(GameData.current_weapon, "?")
	else:
		_ore_time_label.text = ""
		_ore_name_label.text = "—"
	# Depth readout (16 px = 1 m, surface at y 0)
	var player = get_tree().get_first_node_in_group("player")
	if _depth_label and player:
		var depth = int(max(0.0, player.global_position.y) / 16.0)
		_depth_label.text = "-%d m" % depth if depth > 0 else "0 m"

func _update_stack_label(key: String, prefix: String, stacks: int, lit_color: Color) -> void:
	var entry: Dictionary = _stack_labels[key]
	var lit: bool = stacks > 0
	entry["icon"].texture = _ui_tex("09_stack_labels/label_%s_%s.png" % [prefix.to_lower(), "active" if lit else "off"])
	entry["label"].text = "×%d" % stacks
	entry["label"].add_theme_color_override("font_color", lit_color if lit else Color(0.35, 0.35, 0.4))
