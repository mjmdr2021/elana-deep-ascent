class_name AuraBoost
extends RefCounted
# Makes her HerbAura bigger, taller and faster for a while. Used by RageOverlay and LifeBarrier.
# amount: 0 = the normal numbers of the active herb, 1 = fully grown. herb: only does something while this herb is active.

static func put(aura: Node2D, herb: String, amount: float, size: float, height: float, speed: float) -> void:
	if not is_instance_valid(aura) or aura.herb != herb:
		return
	var h: Dictionary = aura.DEFAULTS.merged(aura.HERBS[herb], true)
	for part in aura._parts:
		for m: ShaderMaterial in [part.mat, part.front_mat]:
			m.set_shader_parameter("thick", h.thick * lerpf(1.0, size, amount))
			m.set_shader_parameter("up", h.up / lerpf(1.0, height, amount))
			m.set_shader_parameter("fps", h.fps * (speed if amount > 0.0 else 1.0))
