shader_type canvas_item;
// Slow fog between the back wall and the terrain. It gets the same lights as the room.

uniform vec4 view = vec4(0.0, 0.0, 480.0, 270.0);   // top left corner and size of the screen, in art pixels
uniform float pixel = 1.0;                          // size of one art pixel in the world
uniform float clock = 0.0;
uniform vec4 color : source_color = vec4(0.62, 0.45, 0.33, 1.0);
uniform float amount : hint_range(0.0, 1.0) = 0.5;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float cloud(vec2 p) {
	return noise(p) * 0.6 + noise(p * 2.1 + 17.0) * 0.28 + noise(p * 4.3 + 41.0) * 0.12;
}

void fragment() {
	vec2 px = floor(world / pixel);
	// two soft layers that slide past each other. They are far away, so they move less than the room
	vec2 a = px - floor(view.xy * 0.25);
	vec2 b = px - floor(view.xy * 0.1);
	float f = cloud(a / vec2(120.0, 46.0) + vec2(clock * 0.018, 0.0)) * 0.55 + cloud(b / vec2(76.0, 30.0) - vec2(clock * 0.026, 4.0)) * 0.45;
	f = smoothstep(0.36, 0.78, f + ((px.y - view.y) / view.w - 0.5) * 0.16);      // a bit thicker near the bottom
	f = floor(f * 7.0 + 0.5) / 7.0;                                                // steps, like the lights
	COLOR = vec4(color.rgb, f * amount * 0.5);
}
