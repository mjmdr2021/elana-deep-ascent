shader_type canvas_item;
render_mode unshaded;
// Pixel aura around a sprite. One step here is one pixel of the sprite's own art.
uniform sampler2D sheet : filter_nearest, repeat_disable;
uniform vec4 region = vec4(0.0, 0.0, 16.0, 16.0);  // the current frame inside the sheet, in pixels
uniform vec2 shift = vec2(0.0);                    // empty border of the frame, if the sheet was trimmed
uniform vec2 frame_size = vec2(16.0);
uniform vec4 box = vec4(8.0, 8.0, 6.0, 8.0);       // middle and half size of what is drawn in the frame
uniform float pad = 14.0;
uniform vec2 flip = vec2(0.0);
uniform sampler2D extra : filter_nearest, repeat_disable;   // pixels of things drawn by code, like her scarf and ponytail
uniform bool has_extra = false;
uniform bool front = false;      // true for the layer that passes in front of her
uniform int style = 0;           // 0 fire, 1 frost, 2 electricity, 3 smoke, 4 healing, 5 wind
uniform vec3 outer : source_color = vec3(0.62, 0.16, 0.06);
uniform vec3 middle : source_color = vec3(0.89, 0.36, 0.09);
uniform vec3 inner : source_color = vec3(1.0, 0.75, 0.25);
uniform float strength = 1.0;    // 0 = gone, 1 = full
uniform float thick = 1.0;
uniform float up = 0.7;          // smaller = taller above the head
uniform float rough = 0.6;       // how uneven the edge is
uniform float grain = 5.0;       // size of the shapes, in pixels
uniform float fps = 7.0;
uniform float rise = 1.0;        // pixels the shapes move up each step
uniform float bits = 0.004;      // loose pixels around her
uniform float bit_rise = 1.0;

float hash(vec2 p, float s) {
	vec3 a = fract(vec3(p.xyx + s * 17.31) * 0.1031);
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

float noise(vec2 p, float size, float s) {
	p /= size;
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i, s), hash(i + vec2(1.0, 0.0), s), f.x), mix(hash(i + vec2(0.0, 1.0), s), hash(i + vec2(1.0, 1.0), s), f.x), f.y) - 0.5;
}

bool solid(vec2 p) {
	if (has_extra) {
		ivec2 e = ivec2(floor(p + pad));
		ivec2 n = textureSize(extra, 0);
		if (e.x >= 0 && e.y >= 0 && e.x < n.x && e.y < n.y && texelFetch(extra, e, 0).r > 0.5) {
			return true;
		}
	}
	p = mix(p, frame_size - 1.0 - p, flip) - shift;
	if (p.x < 0.0 || p.y < 0.0 || p.x >= region.z || p.y >= region.w) {
		return false;
	}
	return texelFetch(sheet, ivec2(region.xy + p), 0).a > 0.5;
}

// Wind and electricity: short lines that run in circles around her.
// Gives 0 for nothing, up to 1 for the brightest part.
float circles(vec2 p, float t) {
	float best = 0.0;
	bool low = box.w < 7.0;               // a flat shape, like a spear, gets one long circle
	int count = low ? 2 : 3;
	bool bolt = style == 2;
	for (int i = 0; i < count; i++) {
		float fi = float(i);
		vec2 mid = box.xy;
		float rx = box.z + (bolt ? 2.5 : 3.5) + (low ? 0.0 : mod(fi, 2.0));
		float ry = low ? box.w + 1.0 : (bolt ? 2.6 : 3.0);
		float tilt = 0.0;
		if (!low) {
			// Lightning goes all around her. Wind stays below her face.
			mid.y += bolt ? (fi - 1.0) * box.w * 0.62 : (0.02 + fi * 0.38) * box.w;
			tilt = bolt ? 0.42 * (mod(fi, 2.0) < 0.5 ? 1.0 : -1.0) : 0.08;
		}
		float way = bolt && i == 1 ? -1.0 : 1.0;
		float around = bolt ? (low ? 0.16 : 0.34) : (low ? 0.05 : 0.085);
		float head = way * t * around * (bolt ? 1.0 + 0.13 * fi : 1.0) + fi * 2.1;
		float len = low ? 1.5 : (bolt ? 1.9 : 2.9);
		for (int k = 0; k < 40; k++) {
			float f = float(k) / 39.0;
			float a = head - way * f * len;
			float s = sin(a);
			if ((s > 0.0) != front) {
				continue;
			}
			vec2 at = mid + vec2(cos(a) * rx, s * ry);
			at.y += (at.x - mid.x) * tilt;
			if (bolt) {
				// Sharp corners. They change shape a few times each second, not on every step.
				float seg = f * 7.0;
				float j = floor(seg);
				float roll = floor(t / 3.0) + fi * 31.0;
				at.y += mix(hash(vec2(j, roll), 5.0), hash(vec2(j + 1.0, roll), 5.0), fract(seg)) * 5.0 - 2.5;
			} else {
			}
			if (all(equal(floor(at), p))) {
				best = max(best, bolt ? 1.0 - f * 0.75 : sin(f * 3.0) * 0.8 + 0.1);
			}
		}
	}
	return best;
}

void fragment() {
	vec2 p = floor(UV * (frame_size + 2.0 * pad)) - pad;
	float t = mod(floor(TIME * fps), 4096.0);
	COLOR = vec4(0.0);
	if (strength > 0.01 && !(solid(p) && !front)) {
		float line = (style == 2 || style == 5) ? circles(p, t) : 0.0;
		if (line > (1.0 - strength) * 0.9 + 0.08) {
			COLOR = vec4(line > 0.62 ? inner : (line > 0.3 ? middle : outer), 1.0);
		} else if (!front) {
			// Smoke leans from side to side while it goes up.
			vec2 lean = style == 3 ? vec2(floor(sin(p.y * 0.33 + t * 0.22) * 1.3 + 0.5), 0.0) : vec2(0.0);
			float d = 99.0;
			int tall = style == 3 ? 15 : 8;
			for (int y = -4; y <= tall; y++) {
				for (int x = -6; x <= 6; x++) {
					if (solid(p + lean * clamp(float(y) * 0.2, 0.0, 1.0) + vec2(float(x), float(y)))) {
						float dy = y > 0 ? float(y) * up : float(y) * 1.3;
						d = min(d, length(vec2(float(x), dy)));
					}
				}
			}
			vec2 q = p + vec2(0.0, rise * t);
			float n = noise(q, grain, 3.0) * 1.5 + noise(q + vec2(0.0, style == 1 ? -0.045 * t : floor(rise * 0.5 * t)), max(grain * 0.55, 1.5), 7.0) * 0.9;
			float v = d + n * 1.9 * rough;
			float k = thick * strength;
			if (style == 1) {
				k *= 1.0 + 0.13 * sin(t * 0.3 + p.y * 0.25);   // the ice slowly breathes
			}
			float hot = 0.75;
			float warm = 1.5;
			float cool = 2.3;
			if (style == 3) {
				hot = 0.35;
				warm = 1.35;
			}
			if (style == 4) {
				// Healing: a calm outline, with a band of light that runs from her feet to her head.
				float span = box.w * 2.0 + 10.0;
				float band = box.y + box.w + 3.0 - mod(t * 0.9, span + 9.0);
				float near = 1.0 - clamp(abs(p.y - band) / 4.0, 0.0, 1.0);
				hot = mix(0.0, 1.5, near);
				warm = mix(1.15, 2.3, near);
				cool = mix(1.9, 3.1, near);
			}
			if (v < hot * k) {
				COLOR = vec4(inner, 1.0);
			} else if (v < warm * k) {
				COLOR = vec4(middle, 1.0);
			} else if (v < cool * k) {
				COLOR = vec4(outer, 1.0);
			}
			if (style == 1 && COLOR.a > 0.5 && hash(p, 61.0 + floor((t + hash(p, 60.0) * 24.0) / 12.0)) > 0.965) {
				COLOR = vec4(inner, 1.0);   // ice glitter
			}
			if (style == 4) {
				// Small plus signs that float up beside her.
				for (int i = 0; i < 4; i++) {
					float life = t * 0.55 + float(i) * 9.0;
					float turn = floor(life / 36.0);
					float age = mod(life, 36.0);
					float side = mod(float(i), 2.0) < 0.5 ? -1.0 : 1.0;
					vec2 at = floor(vec2(box.x + side * (box.z + 2.0 + 4.0 * hash(vec2(float(i), turn), 71.0)), box.y + box.w - age * 0.75 - 2.0));
					vec2 e = abs(p - at);
					float arm = age < 4.0 || age > 28.0 ? 0.0 : 1.0;
					if (age < 32.0 && box.w > 6.0 && strength > 0.5 && min(e.x, e.y) < 0.5 && max(e.x, e.y) < arm + 0.5) {
						COLOR = vec4(max(e.x, e.y) < 0.5 ? inner : middle, 1.0);
					}
				}
			}
			if (COLOR.a < 0.5 && d > 2.4 && d < 6.5) {
				vec2 b = p + vec2(0.0, bit_rise * floor(t * 0.7));
				float h = hash(floor(b), 41.0);
				if (h < bits * strength) {
					COLOR = vec4(h < bits * strength * 0.5 ? inner : middle, 1.0);
				}
			}
		}
	}
}
