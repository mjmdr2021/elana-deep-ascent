shader_type canvas_item;
render_mode unshaded;
// See-through warning area that flashes. All in art pixels.
uniform vec2 zone = vec2(350.0, 74.0);
uniform float blink = 0.0;     // 1 = flash, 0 = between two flashes
uniform float show = 0.0;      // fades in and out
uniform vec3 area : source_color = vec3(0.86, 0.10, 0.12);
uniform vec3 line : source_color = vec3(1.0, 0.42, 0.34);

void fragment() {
	vec2 p = floor(UV * zone);
	vec2 q = zone - 1.0 - p;
	float side = min(p.x, q.x);
	float high = min(p.y, q.y);
	float edge = min(side, high);
	float down = floor((1.0 - q.y / zone.y) * 6.0 + 0.5) / 6.0;            // stronger near the floor
	float a = mix(0.06, 0.24, blink) + down * mix(0.06, 0.20, blink);
	vec3 col = mix(area, line, blink * 0.18);
	float frame = step(edge, 0.5);
	float mark = step(edge, 1.5) * step(side, 13.0) * step(high, 13.0);    // thicker corners
	a = mix(a, mix(0.30, 0.85, blink), frame);
	a = mix(a, mix(0.55, 1.0, blink), mark);
	col = mix(col, line, max(frame, mark));
	COLOR = vec4(col, a * show * step(3.5, side + high));
}
