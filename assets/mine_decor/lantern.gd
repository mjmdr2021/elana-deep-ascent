class_name MineLantern
extends Node2D
# Hanging lantern with a small warm light. The origin is the top of its chain.

@export var lit := true:
	set(v):
		lit = v
		if is_node_ready():
			_show()
@export_range(0.0, 3.0, 0.05) var brightness := 0.7
@export var flicker := true

const LIGHTS: Array[Texture2D] = [preload("sprites/lantern_light_1.png"), preload("sprites/lantern_light_2.png"), preload("sprites/lantern_light_3.png")]
const ON := preload("sprites/lantern_on.png")
const OFF := preload("sprites/lantern_off.png")

@onready var _light: PointLight2D = $Light
var _t := randf() * 100.0      # so that they do not all flicker together

func _ready() -> void:
	_show()

func _show() -> void:
	$Sprite.texture = ON if lit else OFF
	_light.enabled = lit
	_light.energy = brightness
	_light.texture = LIGHTS[1]
	set_process(lit and flicker)

func _process(delta: float) -> void:
	_t += delta
	var f := sin(_t * 7.0) * 0.6 + sin(_t * 12.7) * 0.4
	_light.energy = brightness * (1.0 + 0.06 * f)
	# The size changes by one whole pixel, so the edge stays sharp.
	_light.texture = LIGHTS[0 if f < -0.55 else (2 if f > 0.55 else 1)]
