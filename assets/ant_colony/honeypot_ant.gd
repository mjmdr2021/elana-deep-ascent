class_name HoneypotAnt
extends Node2D
# Ant with a belly full of glowing sap. It hangs from the ceiling. The origin is the middle of the top.

@export_range(0.0, 3.0, 0.05) var brightness := 0.7
@export var pulse := true

const LIGHTS: Array[Texture2D] = [preload("sprites/honeypot_light_1.png"), preload("sprites/honeypot_light_2.png"), preload("sprites/honeypot_light_3.png")]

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
