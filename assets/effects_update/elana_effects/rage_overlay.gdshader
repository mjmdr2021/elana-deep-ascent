shader_type canvas_item;
render_mode unshaded;
// Rage of the power shroom: a color filter over the picture Elana shows right now. Darker and more purple, her eyes glow.
// Nothing is drawn outside of her, because the herb aura is already there.
uniform sampler2D sheet : filter_nearest, repeat_disable;
uniform vec4 region = vec4(0.0, 0.0, 46.0, 27.0);
uniform bool flip = false;
uniform float power = 0.0;                      // 0 = off, 1 = full
uniform float burst = 0.0;                      // 1 at the moment it starts, then fades
uniform float darkness = 0.42;                  // higher = darker
uniform float purple = 0.72;                    // 0 = her own colors, 1 = only purple
uniform float beat = 0.12;                      // how much it gets darker and lighter, like a heartbeat
uniform vec3 shade : source_color = vec3(0.105, 0.035, 0.20);
uniform vec3 mid : source_color = vec3(0.43, 0.16, 0.70);
uniform vec3 light : source_color = vec3(0.86, 0.66, 1.0);
uniform vec3 eye : source_color = vec3(1.0, 0.45, 1.0);

void fragment() {
	vec2 p = floor(UV * region.zw);
	if (flip) { p.x = region.z - 1.0 - p.x; }
	vec4 own = texelFetch(sheet, ivec2(region.xy + p), 0);
	COLOR = vec4(0.0);
	if (own.a > 0.5 && power > 0.01) {
		float l = dot(own.rgb, vec3(0.3, 0.59, 0.11));
		vec3 tone = l < 0.45 ? mix(shade, mid, l / 0.45) : mix(mid, light, (l - 0.45) / 0.55);
		vec3 c = mix(own.rgb, tone, purple);
		float pulse = pow(0.5 + 0.5 * sin(TIME * 5.0), 3.0);
		c *= 1.0 - darkness * (1.0 - 0.55 * l) + beat * pulse;
		if (distance(own.rgb, vec3(0.82, 0.973, 0.988)) < 0.03) { c = eye; }   // the light in her eye
		c = mix(own.rgb, c, power);
		COLOR = vec4(mix(c, light, burst * 0.8), 1.0);
	}
}
