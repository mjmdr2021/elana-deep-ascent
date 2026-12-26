extends Control
# Shows the name of a new area, then fades away by itself.
@export var fade_in := 0.6
@export var hold := 2.5
@export var fade_out := 1.0

var _tween: Tween

func _ready() -> void:
	hide()

func show_area(area: String) -> void:
	$Title/Text.text = area
	if _tween:
		_tween.kill()
	modulate.a = 0.0
	show()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, fade_in)
	_tween.tween_interval(hold)
	_tween.tween_property(self, "modulate:a", 0.0, fade_out)
	_tween.tween_callback(hide)

# For when something more important needs the spot, like a boss.
func hide_now() -> void:
	if _tween:
		_tween.kill()
	hide()
