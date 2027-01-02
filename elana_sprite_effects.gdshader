shader_type canvas_item;

// Hollowscale ward outline — traces the sprite's silhouette while charged
uniform vec4 outline_color : source_color = vec4(0.75, 0.55, 0.25, 1.0);
uniform float outline_width : hint_range(0.0, 4.0) = 1.0;
uniform bool enabled = false;

// Hit flash — mixes toward flash_color regardless of the underlying pixel,
// a true overlay (unlike modulate's multiply, which can't redden black pixels)
uniform vec4 flash_color : source_color = vec4(1.0, 0.0, 0.0, 1.0);
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;

// Story-glow outline — same silhouette trace as the Hollowscale ward above,
// but driven by a continuous alpha (pulsed from script) instead of a hard
// on/off toggle, so it can fade in and out. Independent uniforms so a story
// beat and Hollowscale readiness never fight over the same outline.
uniform vec4 glow_outline_color : source_color = vec4(1.0, 0.85, 0.3, 1.0);
uniform float glow_outline_alpha : hint_range(0.0, 1.0) = 0.0;

// Web wrap — rising translucent white coating as Broodspawner's web tiles
// wrap her up (elana.gd's web_wrap, 0.0 free .. 1.0 fully wrapped), driven
// every frame from _tick_web_wrap(). Fills from the bottom of the sprite
// upward (UV.y increases downward in Godot's canvas-item space, so "covered"
// means UV.y is past a falling threshold as web_wrap climbs), feathered
// instead of a hard line for a softer "creeping" look.
uniform vec4 web_wrap_color : source_color = vec4(1.0, 1.0, 1.0, 0.7);
uniform float web_wrap_amount : hint_range(0.0, 1.0) = 0.0;

// Herb recolor (assets/glint_light) — Glint's dark fur becomes line, his
// light face becomes fill, everything between is mixed; his eyes stay dark
// and his pink cheeks/ears/dust speck stay their own color (the teal-channel
// check). Same uniform names as glint_color.gdshader on purpose: glint_light.gd writes
// to whatever material is already on its target sprite, unmodified, so this
// and that shader are interchangeable from its point of view. Needed here
// because Glint's sprite already carries this shader for the story-glow
// outline below — a CanvasItem only has one material slot, so both effects
// have to live in the one shader instead of fighting over who's assigned.
uniform vec3 line : source_color = vec3(0.263, 0.859, 0.933);
uniform vec3 fill : source_color = vec3(0.82, 0.973, 0.988);
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float dark = 0.62;
uniform float bright = 0.94;

// Contrast boost — 1.0 is a no-op (every user of this shader except Glint
// leaves it at the default), pushes values away from mid-gray otherwise.
// Glint sets his own higher so his flat line/fill colors read punchier
// instead of washed out, without an extra glow sprite on top of him.
uniform float contrast = 1.0;

void fragment() {
	// COLOR, not a fresh texture(TEXTURE, UV) sample — Godot pre-populates
	// COLOR with texture(TEXTURE, UV) * modulate before fragment() runs, so
	// starting from a raw re-sample here discarded every _sprite.modulate
	// assignment anywhere in elana.gd (frozen/slowed tints, the burn/poison
	// tick flash, and now shocked/burnt) — none of it was ever visible,
	// confirmed by testing: NO tint showed at all, not even old ones
	// unrelated to today's changes. Starting from COLOR instead preserves
	// that multiply while keeping every effect below working exactly as
	// before (all their tint colors use alpha 1.0, so the alpha-threshold
	// outline check below behaves identically either way).
	vec4 col = COLOR;

	if (amount > 0.0) {
		vec3 own = texture(TEXTURE, UV).rgb;
		float l = dot(own, vec3(0.299, 0.587, 0.114));
		vec3 new_color = l < 0.4 ? line * 0.3 : mix(line, fill, clamp((l - dark) / (bright - dark), 0.0, 1.0));
		float teal = step(own.r + 0.04, own.b);      // cheeks, ears and the speck of dust are not teal
		vec3 tint = mix(own, new_color, amount * teal);
		col.rgb *= tint / max(own, vec3(0.004));
	}

	if (col.a < 0.5 && (enabled || glow_outline_alpha > 0.0)) {
		vec2 size = TEXTURE_PIXEL_SIZE * outline_width;
		float hit = 0.0;
		hit += texture(TEXTURE, UV + vec2(size.x, 0.0)).a;
		hit += texture(TEXTURE, UV + vec2(-size.x, 0.0)).a;
		hit += texture(TEXTURE, UV + vec2(0.0, size.y)).a;
		hit += texture(TEXTURE, UV + vec2(0.0, -size.y)).a;
		hit += texture(TEXTURE, UV + vec2(size.x, size.y)).a;
		hit += texture(TEXTURE, UV + vec2(-size.x, -size.y)).a;
		hit += texture(TEXTURE, UV + vec2(size.x, -size.y)).a;
		hit += texture(TEXTURE, UV + vec2(-size.x, size.y)).a;
		if (hit > 0.0) {
			if (enabled) {
				col = outline_color;
			} else {
				col = vec4(glow_outline_color.rgb, glow_outline_alpha);
			}
		}
	}

	if (flash_amount > 0.0 && col.a > 0.0) {
		col.rgb = mix(col.rgb, flash_color.rgb, flash_amount);
	}

	if (web_wrap_amount > 0.0 && col.a > 0.0) {
		float threshold = 1.0 - web_wrap_amount;
		float coverage = smoothstep(threshold - 0.08, threshold + 0.08, UV.y);
		col.rgb = mix(col.rgb, web_wrap_color.rgb, coverage * web_wrap_color.a);
	}

	if (contrast != 1.0 && col.a > 0.0) {
		col.rgb = max((col.rgb - vec3(0.5)) * contrast + vec3(0.5), vec3(0.0));
	}

	COLOR = col;
}
