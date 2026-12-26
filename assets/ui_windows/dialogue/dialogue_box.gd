extends Control
# Only the look of the dialogue box. Your own dialogue code decides what is said and when.
#   say("ELANA", "I have to go back to the colony.", "blue")
#   point_at(screen_position)   # just above the speaker's head

const DIR := "res://assets/ui_windows/dialogue/"
const PX := 4            # one art pixel
const MAX_TEXT := 640    # longer lines wrap
const MIN_BOX := 208
const SIDE := 32         # space left and right of the text
const TOP := 34
const BOTTOM := 52       # leaves room for the arrow
const TAIL_REACH := 24   # how far the tail sticks out
const EDGE := 16         # smallest gap to the edge of the screen

@export var bottom_limit := 896.0  # the HUD starts here on a 1920x1080 screen

@onready var text_label: Label = $Text  # for a typewriter effect, change text_label.visible_characters

var _box := Vector2(512, 128)
var _target := Vector2.ZERO
var _time := 0.0

# tag is one of: blue cyan brown green red violet ochre gray. An empty speaker hides the name tag.
func say(speaker: String, text: String, tag := "blue") -> void:
	var font: Font = $Text.get_theme_font("font")
	var fs: int = $Text.get_theme_font_size("font_size")
	var one := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var wide := _up(minf(one + 4.0, MAX_TEXT))
	$NameTag.visible = speaker != ""
	if speaker != "":
		var f: Font = $NameTag/Name.get_theme_font("font")
		var w := f.get_string_size(speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, $NameTag/Name.get_theme_font_size("font_size")).x
		$NameTag/Name.text = speaker
		$NameTag/Name.size.x = w
		$NameTag.texture = load(DIR + "name_%s.png" % tag)
		$NameTag.size.x = _up(w + 44.0)
		wide = maxf(wide, $NameTag.size.x - 16.0)
	wide = maxf(wide, MIN_BOX - SIDE * 2)
	$Text.text = text
	$Text.visible_characters = -1
	$Text.size = Vector2(wide, 0)
	var high := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, wide, fs).y
	high += maxi($Text.get_line_count() - 1, 0) * $Text.get_theme_constant("line_spacing")
	$Text.size = Vector2(wide, high)
	_box = Vector2(wide + SIDE * 2, _up(TOP + high + BOTTOM))
	$Box.size = _box
	_place()

# Call every frame if the speaker or the camera moves.
func point_at(screen_position: Vector2) -> void:
	_target = screen_position
	_place()

# Hide the arrow while the text is still being typed.
func show_arrow(on: bool) -> void:
	$Arrow.visible = on

func _place() -> void:
	var screen := get_viewport_rect().size
	var bottom := minf(bottom_limit, screen.y) - EDGE
	var p := Vector2(_target.x - _box.x / 2, _target.y - _box.y - TAIL_REACH)
	p.x = clampf(p.x, EDGE, maxf(EDGE, screen.x - _box.x - EDGE))
	p.y = clampf(p.y, EDGE + 24.0, maxf(EDGE + 24.0, bottom - _box.y - TAIL_REACH))
	position = (p / PX).round() * PX
	# The tail slides along the box so it keeps pointing at the speaker.
	var x := clampf(_target.x - position.x - 24.0, 32.0, _box.x - 80.0)
	$Tail.position = Vector2(roundf(x / PX) * PX, _box.y - 12.0)

func _process(delta: float) -> void:
	_time += delta
	$Arrow.position = _box - Vector2(52, 36) + Vector2(0, PX if fmod(_time, 1.0) > 0.5 else 0)

func _up(v: float) -> float:
	return ceilf(v / PX) * PX
