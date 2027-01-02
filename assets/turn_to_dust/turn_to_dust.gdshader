shader_type canvas_item;
// Dissolves one frame of a sprite sheet from one end to the other, with a golden edge.
uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0);   // the frame on the sheet, in pixels: x, y, width, height
uniform vec2 ends = vec2(0.0, 1.0);               // where the body starts and ends inside the frame, in pixels
uniform float front = -1.0;                       // 0 to 1: how far it is dissolved
uniform bool from_right = true;
uniform vec3 gold : source_color = vec3(1.0, 0.84, 0.5);

float hash(vec2 p) {
	vec3 a = fract(vec3(p.xyx) * 0.1031);
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

void fragment() {
	vec2 p = floor(UV / TEXTURE_PIXEL_SIZE - region.xy);
	float along = (p.x - ends.x) / max(ends.y - ends.x, 1.0);
	along = from_right ? 1.0 - along : along;
	float left = along * 0.8 + hash(p) * 0.14 + hash(floor(p / 5.0)) * 0.06 - front;
	if (left < 0.0) {
		COLOR.a = 0.0;
	} else {
		COLOR.rgb = mix(COLOR.rgb, gold, 0.85 * clamp(1.0 - left / 0.05, 0.0, 1.0));
	}
}
