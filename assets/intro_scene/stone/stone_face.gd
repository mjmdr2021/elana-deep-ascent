class_name StoneFace
extends Node2D
# Eyes and cracks of the Stone Being. They lie on top of his sprite, his picture stays as it is.
#   var face := StoneFace.on(stone_sprite)
enum { OFF, LIT, TALK, PINK }

var eyes := OFF                     # TALK = flickers while he speaks
var cracks := 0.0                   # 0 to 1
var _t := 0.0
var _eyes := Sprite2D.new()
var _cracks := Sprite2D.new()

static func on(stone: Sprite2D) -> StoneFace:
	var f := StoneFace.new()
	stone.add_child(f)
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	f._eyes.texture = preload("stone_eyes.png")
	f._eyes.hframes = 3
	f._eyes.material = glow
	f._cracks.texture = preload("stone_cracks.png")
	f._cracks.material = ShaderMaterial.new()
	f._cracks.material.shader = preload("stone_cracks.gdshader")
	for s: Sprite2D in [f._cracks, f._eyes]:
		s.texture_filter = TEXTURE_FILTER_NEAREST
		s.centered = stone.centered
		s.offset = stone.offset
		s.flip_h = stone.flip_h
		f.add_child(s)
	return f

func _process(delta: float) -> void:
	_t += delta
	_eyes.visible = eyes != OFF
	_eyes.frame = 2 if eyes == PINK else (1 if eyes == TALK and fmod(_t, 0.54) < 0.36 else 0)
	_cracks.material.set_shader_parameter("grow", cracks)
