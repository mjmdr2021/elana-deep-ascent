shader_type canvas_item;
// Full-screen red border that fades inward from the screen edges, toward
// the center. intensity (0..1) is driven from script — see HUD.gd's
// flash_damage_vignette(). spread_px is the border's thickness in actual
// screen pixels (not UV fractions), so it reads the same width on every
// edge regardless of the viewport's aspect ratio.

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec3 tint : source_color = vec3(0.85, 0.0, 0.0);
uniform float spread_px : hint_range(10.0, 800.0) = 120.0;
uniform float max_alpha : hint_range(0.0, 1.0) = 0.55;

void fragment() {
	vec2 size = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 px = UV * size;
	vec2 d = min(px, size - px);
	float edge_dist = min(d.x, d.y);
	float a = 1.0 - smoothstep(0.0, spread_px, edge_dist);
	COLOR = vec4(tint, a * intensity * max_alpha);
}
