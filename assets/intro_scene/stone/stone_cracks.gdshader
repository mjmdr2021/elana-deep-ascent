shader_type canvas_item;
render_mode unshaded;
// The cracks light up from the middle of the face outwards. r of the picture = how far a crack is from there.
uniform float grow = 0.0;   // 0 = dark, 1 = all of them
uniform vec3 gold : source_color = vec3(1.0, 0.796, 0.239);
uniform vec3 white : source_color = vec3(1.0, 0.992, 0.941);

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float d = t.r * 1.18;
	COLOR = vec4(mix(gold, white, step(grow - 0.15, d) * step(grow, 0.999)), step(0.5, t.a) * step(d, grow) * step(0.001, grow));
}
