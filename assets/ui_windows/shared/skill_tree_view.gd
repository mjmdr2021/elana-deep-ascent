extends Control
# Only the look of the skill tree. Your own skill code decides everything and calls the functions below.
signal skill_pressed(id: String)
signal invest_pressed
signal close_pressed

enum { LOCKED, CAN_LEARN, LEARNED }

@export_dir var folder: String

func _ready() -> void:
	for n in $Skills.get_children():
		n.pressed.connect(func(): skill_pressed.emit(String(n.name)))
		_add_skill_sparkles(n)
	$InvestButton.pressed.connect(func(): invest_pressed.emit())
	$CloseButton.pressed.connect(func(): close_pressed.emit())

# assets/effects_update README part 2 — "skills that can take a point" row
# of its Sparkles table. Bigger area on the big ability frames, same split
# set_skill() below already makes via the "_ability" frame-name suffix.
func _add_skill_sparkles(n: TextureButton) -> void:
	var s := Sparkles.new()
	s.glow = true
	s.amount = 2
	s.color = Color("4fb4ff")
	s.bright = Color("e6f6ff")
	s.area = Rect2(3, 3, 20, 20) if n.get_meta("ability") else Rect2(5, 5, 16, 16)
	s.pixel_size = 4.0
	s.on = false
	s.name = "Sparkles"
	n.add_child(s)

# rank 0 hides the number. The number turns gold at max_rank. can_learn is
# whether a point could really be spent here right now (enough points,
# prereq met, not at max_rank) — independent of `state`/frame art, since a
# multi-rank skill already at rank 1+ still shows the LEARNED frame but can
# still often take another point.
func set_skill(id: String, state: int, rank := 0, max_rank := 5, can_learn := false) -> void:
	var n: TextureButton = $Skills.get_node(id)
	var frame := "frame_locked"
	if state == CAN_LEARN:
		frame = "frame_can_learn"
	elif state == LEARNED:
		frame = "frame_learned_" + String(n.get_meta("branch"))
	if n.get_meta("ability"):
		frame += "_ability"
	n.texture_normal = load(folder.path_join(frame + ".png"))
	n.get_node("Icon").texture = load(folder.path_join("icon_" + id + ("_locked" if state == LOCKED else "") + ".png"))
	n.get_node("Badge").visible = rank > 0
	var label: Label = n.get_node("Badge/Rank")
	label.text = str(rank)
	label.add_theme_color_override("font_color", Color("f0c868") if rank >= max_rank else Color("ecd9ae"))
	n.get_node("Sparkles").on = can_learn
	$Links.state[id] = state
	$Links.queue_redraw()

# Moves the corner marks and changes the big icon in the info bar.
func select(id: String) -> void:
	var n: TextureButton = $Skills.get_node(id)
	$Selected.texture = load(folder.path_join("selected_ability.png" if n.get_meta("ability") else "selected.png"))
	$Selected.position = n.position - Vector2(8, 8)
	$InfoIcon.texture = load(folder.path_join("icon_" + id + ".png"))
