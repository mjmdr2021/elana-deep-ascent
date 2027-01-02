class_name Honeydew
extends Node2D
# Glowing drops on the ceiling. The origin is the middle of the top.

@export_range(0.0, 3.0, 0.05) var brightness := 0.6
@export var pulse := true

const LIGHTS: Array[Texture2D] = [preload("sprites/honeydew_light_1.png"), preload("sprites/honeydew_light_2.png"), preload("sprites/honeydew_light_3.png")]

@onready var _light: PointLight2D = $Light
var _t := randf() * 100.0

func _ready() -> void:
	_light.energy = brightness
	set_process(pulse)

func _process(delta: float) -> void:
	_t += delta
	var f := sin(_t * 2.2)
	_light.energy = brightness * (1.0 + 0.08 * f)
	_light.texture = LIGHTS[0 if f < -0.5 else (2 if f > 0.5 else 1)]
