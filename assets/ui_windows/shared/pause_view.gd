extends Control
# Lights up the chosen button and moves the two yellow arrows to it. Works with mouse, keyboard and gamepad.
signal close_pressed

var _normal := {}

func _ready() -> void:
	$CloseButton.pressed.connect(func(): close_pressed.emit())
	for b: TextureButton in [$ResumeButton, $SettingsButton, $ExitToTitleButton, $ExitToDesktopButton]:
		_normal[b] = b.texture_normal
		b.mouse_entered.connect(b.grab_focus)
		b.focus_entered.connect(_light.bind(b))
		b.focus_exited.connect(func(): b.texture_normal = _normal[b])
	$ResumeButton.grab_focus()

func _light(b: TextureButton) -> void:
	b.texture_normal = b.texture_hover
	$pointer_left.position.y = b.position.y + 24
	$pointer_right.position.y = b.position.y + 24
