shader_type canvas_item;
render_mode unshaded;
// Tiny floating specks in front of everything. They show only where there is light, never on the black rock.

uniform sampler2D game : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec4 view = vec4(0.0, 0.0, 480.0, 270.0);   // top left corner and size of the screen, in art pixels
uniform float pixel = 1.0;                          // size of one art pixel in the world
uniform float clock = 0.0;
uniform vec4 color : source_color = vec4(1.0, 0.86, 0.64, 1.0);
uniform float amount : hint_range(0.0, 1.0) = 0.7;
uniform float darkest : hint_range(0.0, 0.5) = 0.075;   // brightness of the black rock. Below this there is no dust

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// One speck in every cell. It wanders around its own spot and fades in and out.
float specks(vec2 p, float cell, float t, float seed, float size) {
	vec2 id = floor(p / cell);
	float a = hash(id + seed + 7.3) * 6.283;
	vec2 at = vec2(hash(id + seed + 1.7), hash(id + seed + 3.1)) * (cell * 0.5) + cell * 0.25;
	at += vec2(sin(t * 0.21 + a), sin(t * 0.16 + a * 2.0)) * cell * 0.2;
	vec2 d = floor(p - id * cell) - floor(at);
	float hit = step(0.0, d.x) * step(0.0, d.y) * step(d.x, size - 1.0) * step(d.y, size - 1.0);
	return hit * step(0.45, hash(id + seed)) * smoothstep(-0.2, 0.9, sin(t * 0.35 + a * 3.0));
}

void fragment() {
	vec2 px = floor(world / pixel);
	float s = specks(px - floor(view.xy * 0.1), 26.0, clock, 0.0, 1.0) * 0.6;             // far
	s = max(s, specks(px, 41.0, clock * 1.2, 50.0, 1.0));
	s = max(s, specks(px + floor(view.xy * 0.25), 84.0, clock * 1.5, 90.0, 2.0) * 0.42);  // close, big and soft
	if (s < 0.05) {
		discard;
	}
	float light = dot(textureLod(game, SCREEN_UV, 4.0).rgb, vec3(0.3, 0.5, 0.2));
	float open = smoothstep(darkest, darkest + 0.055, light);
	COLOR = vec4(color.rgb, min(1.0, floor(s * 5.0 + 0.5) / 5.0 * amount * open * (0.8 + smoothstep(0.14, 0.3, light) * 0.6)));
}
