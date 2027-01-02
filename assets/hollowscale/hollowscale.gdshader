shader_type canvas_item;
render_mode unshaded;
// Shell that wraps a sprite, the same thickness everywhere. One step here is one pixel of the sprite's own art.
uniform sampler2D sheet : filter_nearest, repeat_disable;
uniform vec4 region = vec4(0.0, 0.0, 16.0, 16.0);
uniform vec2 shift = vec2(0.0);
uniform vec2 frame_size = vec2(16.0);
uniform vec4 box = vec4(8.0, 8.0, 6.0, 8.0);      // middle and half size of what is drawn in the frame
uniform float pad = 14.0;
uniform sampler2D extra : filter_nearest, repeat_disable;   // pixels of things drawn by code, like her scarf and ponytail
uniform bool has_extra = false;
uniform vec2 flip = vec2(0.0);
uniform vec3 shine : source_color = vec3(0.92, 1.0, 0.96);
uniform vec3 light : source_color = vec3(0.57, 0.87, 0.77);
uniform vec3 middle : source_color = vec3(0.275, 0.69, 0.61);
uniform vec3 dark : source_color = vec3(0.11, 0.385, 0.41);
uniform int thick = 1;           // 1 or 2 pixels
uniform float grow = 1.0;        // 0 = nothing, 1 = whole. It fills from the feet up
uniform float flash = 0.0;       // 1 = all white
uniform float sweep = -99.0;     // where the shimmer is now
uniform vec2 star = vec2(-99.0); // small sparkle
uniform float star_size = 0.0;

float solid(vec2 p) {
	if (has_extra) {
		ivec2 e = ivec2(floor(p + pad));
		ivec2 n = textureSize(extra, 0);
		if (e.x >= 0 && e.y >= 0 && e.x < n.x && e.y < n.y && texelFetch(extra, e, 0).r > 0.5) {
			return 1.0;
		}
	}
	p = mix(p, frame_size - 1.0 - p, flip) - shift;
	if (p.x < 0.0 || p.y < 0.0 || p.x >= region.z || p.y >= region.w) {
		return 0.0;
	}
	return step(0.5, texelFetch(sheet, ivec2(region.xy + p), 0).a);
}

// Distance to her nearest pixel. 0 = on her, 1 = touching her side, 1.4 = touching a corner.
float near(vec2 p) {
	float d = 9.0;
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			vec2 o = vec2(float(x), float(y));
			if (solid(p + o) > 0.5) {
				d = min(d, length(o));
			}
		}
	}
	return d;
}

void fragment() {
	vec2 p = floor(UV * (frame_size + 2.0 * pad)) - pad;
	COLOR = vec4(0.0);
	float feet = box.y + box.w;
	float top = feet - grow * (box.w * 2.0 + 4.0);
	if (grow > 0.0 && p.y <= feet && (p.y >= top || grow >= 1.0)) {
		float d = near(p);
		bool line = d > 0.5 && d < 1.1;                       // the line that touches her
		bool rim = !line && d > 0.5 && d < (thick > 1 ? 2.1 : 0.0);
		float beam = abs(p.x + (feet - p.y) * 0.7 - sweep);
		bool lit = p.x + p.y * 0.35 < box.x + box.y * 0.35 + 1.0;   // light comes from the top left
		if (line) {
			COLOR = vec4(beam < 3.5 ? shine : light, 1.0);
		} else if (rim) {
			COLOR = vec4(beam < 3.5 ? shine : (lit ? middle : mix(dark, middle, 0.6)), 1.0);
		}
		if (COLOR.a > 0.0 && (flash > 0.5 || (grow < 1.0 && p.y < top + 1.5))) {
			COLOR.rgb = shine;
		}
	}
	vec2 e = abs(p - star);
	if (star_size > 0.0 && min(e.x, e.y) < 0.5 && max(e.x, e.y) < star_size) {
		COLOR = vec4(max(e.x, e.y) < 1.5 ? shine : light, 1.0);
	}
}
