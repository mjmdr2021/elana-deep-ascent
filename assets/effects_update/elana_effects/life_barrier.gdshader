shader_type canvas_item;
render_mode unshaded;
// A green bubble. One step here is one pixel of the art. No textures.
uniform float radius = 19.0;
uniform float size = 64.0;                      // the square it is drawn in, in art pixels
uniform float show = 0.0;                       // 0 = gone, 1 = full
uniform float pop = 0.0;                        // 0 to 1 while it breaks
uniform float hit = 1.0;                        // 0 to 1, a wave from the spot that was hit. 1 = none
uniform vec2 hit_from = vec2(1.0, 0.0);
uniform float weak = 0.0;                       // 0 = strong, 1 = almost broken
uniform vec3 dark : source_color = vec3(0.165, 0.416, 0.141);
uniform vec3 mid : source_color = vec3(0.361, 0.722, 0.235);
uniform vec3 light : source_color = vec3(0.831, 0.973, 0.612);
uniform vec3 white : source_color = vec3(0.96, 1.0, 0.9);

float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 p = floor(UV * size) - size * 0.5 + 0.5;
	float t = floor(TIME * 12.0) / 12.0;
	float a = atan(p.y, p.x);
	float r = radius * (0.35 + 0.65 * show) + sin(a * 3.0 + t * 2.0) * 0.28 + sin(a * 2.0 - t * 1.4) * 0.22;
	float d = length(p);
	COLOR = vec4(0.0);
	if (pop > 0.0) {                              // breaks into small curved pieces that fly out and shrink
		float piece = floor((a + PI) / TAU * 14.0);
		float far = radius + pop * (7.0 + 9.0 * rnd(vec2(piece, 3.0)));
		float part = abs(fract((a + PI) / TAU * 14.0) - 0.5) * 2.0;
		if (abs(d - far) < 1.6 * (1.0 - pop) + 0.2 && part < 0.85 - pop * 0.8) {
			COLOR = vec4(pop < 0.3 ? white : (pop < 0.65 ? light : mid), 1.0);
		}
	} else if (show > 0.02 && d <= r) {
		float edge = r - d;                       // 0 at the rim
		vec2 n = p / r;
		float lit = dot(n, normalize(vec2(-0.6, -0.8)));
		float flow = sin(p.y * 0.42 + t * 3.2 + sin(p.x * 0.23 + t * 1.1) * 1.6 + n.x * n.x * 2.2);
		float glass = pow(d / r, 3.0);
		vec3 c = mid;
		float k = 0.13 + 0.30 * glass;            // clear in the middle, so she is always seen
		if (flow > 0.72) { k += 0.12; c = mix(mid, light, 0.35); }
		if (edge < 1.25) { c = lit > 0.35 ? white : (lit > -0.35 ? light : mid); k = 1.0; }
		else if (edge < 2.4) { c = lit > 0.55 ? light : mid; k = 0.72; }
		else if (edge < 4.6 && lit < -0.45) { c = dark; k = 0.5; }
		vec2 spot = p - vec2(-0.47, -0.55) * r;   // the shine
		if (length(spot * mat2(vec2(0.77, 0.64), vec2(-0.64, 0.77)) * vec2(0.42, 1.0)) < 1.5) { c = white; k = 0.85; }
		if (hit < 1.0) {
			float wave = length(p - normalize(hit_from) * r);
			float front = hit * r * 2.1;
			if (abs(wave - front) < 1.8 * (1.0 - hit) + 0.5) { c = white; k = max(k, 0.95 - hit * 0.6); }
			if (hit < 0.25 && edge < 2.4) { c = white; }
		}
		if (weak > 0.0 && edge < 2.4 && rnd(vec2(floor(a * 9.0), floor(t * 6.0))) < weak * 0.55) { k = 0.0; }
		if (show < 1.0 && edge < 3.0) { c = white; }
		COLOR = vec4(c, k * min(1.0, show * 1.6));
	}
}
