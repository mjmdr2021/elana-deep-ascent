class_name GlintLight
extends PointLight2D
# Glint's soft light. Add it as a child of Glint. It follows him in whole pixels, so the dots never flicker.
# set_herb() changes his color and the light together.

@export var body: CanvasItem                     # his Sprite2D or AnimatedSprite2D
@export_range(0.0, 4.0, 0.05) var brightness := 0.45    # change this one, not energy. Luminosity+ goes here
@export_range(0.0, 0.3, 0.01) var pulse := 0.06  # how much it breathes. 0 = off
@export var pixel_size := 1.0                    # how big 1 pixel of the art is in the level
@export var offset_pixels := Vector2.ZERO        # moves the light if the middle of Glint is not his origin

# line = outline, eyes and mouth. fill = his body. light = the light on the walls.
# The light is stronger in some colors on purpose, because the walls are brown and would swallow them.
const HERBS := {
	"fire_bloom": {line = "d8400e", fill = "ffb070", light = Color(1.15, 0.38, 0.06)},
	"frost_fruits": {line = "2456c8", fill = "8db8f5", light = Color(0.0, 0.62, 2.7)},
	"elec_coral": {line = "d09208", fill = "fff08a", light = Color(1.1, 1.1, 0.1)},
	"power_shroom": {line = "6a35b0", fill = "c9a2f0", light = Color(0.42, 0.2, 2.9)},
	"heal_herb": {line = "3a9a2c", fill = "b8ee90", light = Color(0.2, 1.4, 0.3)},
	"agility_puffball": {line = "86bcea", fill = "ecf7ff", light = Color(0.12, 1.1, 2.4)},
}
const SHADER := preload("glint_color.gdshader")
const FADE := 5.0          # how fast the color changes. 5 = a fifth of a second

var herb := ""
var _t := 0.0
var _mat: ShaderMaterial
var _own: Color            # the light when no herb is active
var _line := Color.WHITE
var _fill := Color.WHITE
var _amount := 0.0

# id is one of the names in HERBS. "" gives him back his own color.
func set_herb(id: String) -> void:
	if id != "" and not HERBS.has(id):
		push_warning("GlintLight: unknown herb " + id)
		id = ""
	if _amount <= 0.0 and id != "":      # first herb: start from its colors
		_line = Color(HERBS[id].line)
		_fill = Color(HERBS[id].fill)
	herb = id

func _ready() -> void:
	top_level = true
	_own = color
	if body:
		# Reuse a material body already has, if one's there — lets this
		# live alongside another shader on the same CanvasItem (one material
		# slot each) as long as that shader defines the same line/fill/
		# amount/dark/bright uniforms this one does. Falls back to making
		# its own, exactly as before, when body has no material yet.
		_mat = body.material as ShaderMaterial
		if _mat == null:
			_mat = ShaderMaterial.new()
			_mat.shader = SHADER
			body.material = _mat
	process_priority = 100     # after Glint moved
	texture_scale = pixel_size
	energy = brightness
	_follow()

func _process(delta: float) -> void:
	_t += delta
	energy = brightness * (1.0 + pulse * sin(_t * 2.2))
	_recolor(clampf(delta * FADE, 0.0, 1.0))
	_follow()

func _recolor(step: float) -> void:
	var on := herb != ""
	_amount = move_toward(_amount, 1.0 if on else 0.0, step)
	var goal: Color = HERBS[herb].light if on else _own
	color = _toward(color, goal, step * 2.4)
	if on:
		_line = _toward(_line, Color(HERBS[herb].line), step)
		_fill = _toward(_fill, Color(HERBS[herb].fill), step)
	if _mat:
		_mat.set_shader_parameter("line", _line)
		_mat.set_shader_parameter("fill", _fill)
		_mat.set_shader_parameter("amount", _amount)

func _toward(a: Color, b: Color, step: float) -> Color:
	return Color(move_toward(a.r, b.r, step), move_toward(a.g, b.g, step), move_toward(a.b, b.b, step))

func _follow() -> void:
	var host := get_parent() as Node2D
	if host == null:
		return
	visible = host.is_visible_in_tree()
	var want := host.global_position / pixel_size + offset_pixels
	var p := want.round()
	# The rings are made of dots like a chess board. Only steps that keep the dots in place are used.
	if posmod(int(p.x) + int(p.y), 2) == 1:
		var off := want - p
		if absf(off.x) > absf(off.y):
			p.x += 1.0 if off.x >= 0.0 else -1.0
		else:
			p.y += 1.0 if off.y >= 0.0 else -1.0
	global_position = p * pixel_size
