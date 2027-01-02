shader_type canvas_item;
// melts the blobs and strings from ant_egg_goo.gd together and colors them like honey, on the game's pixel grid
const int MOST = 64;
uniform vec4 a[MOST];     // from, to
uniform vec4 b[MOST];     // radius at from, radius at to, wide, high
uniform int count = 0;
const vec3 HONEY[7] = vec3[7](vec3(0.227, 0.071, 0.063), vec3(0.420, 0.157, 0.078), vec3(0.627, 0.290, 0.102), vec3(0.812, 0.478, 0.149), vec3(0.929, 0.651, 0.243), vec3(1.0, 0.824, 0.447), vec3(1.0, 0.941, 0.722));
varying vec2 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	vec2 p = floor(place) + 0.5;
	float f = 0.0;
	vec2 g = vec2(0.0);
	for (int i = 0; i < count; i++) {
		vec2 d = a[i].zw - a[i].xy;
		float l = dot(d, d);
		float s = l > 0.001 ? clamp(dot(p - a[i].xy, d) / l, 0.0, 1.0) : 0.0;
		vec2 v = (p - a[i].xy - d * s) / b[i].zw;
		float r = mix(b[i].x, b[i].y, s);
		float q = dot(v, v) + 0.05;
		if (q < r * r * 9.0) {
			float e = pow(r * r / q, 2.2);
			f += e;
			g -= v / b[i].zw * e / q;
		}
	}
	if (f < 0.8) {
		discard;
	}
	float light = dot(g, vec2(0.5, 0.86)) / (length(g) + 0.0001);
	float t = 3.15 + (f < 3.4 ? light : 0.2) + (f > 2.0 && f < 12.0 && light > 0.5 ? 1.2 : 0.0);
	t = clamp(floor(t * 2.0 + 0.5) / 2.0, 1.5, 5.5);
	int k = int(floor(t));
	COLOR = vec4(mix(HONEY[k], HONEY[k + 1], t - float(k)), COLOR.a);
}
