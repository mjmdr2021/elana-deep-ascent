shader_type canvas_item;
render_mode unshaded;
// Draws the level as an ink map on old paper. One pixel here is one art pixel (4 screen pixels).
// tiles: one pixel per level tile. red = open and explored, green = wall and explored, black = unknown.
uniform sampler2D tiles : filter_nearest, repeat_disable;
uniform vec2 map_size = vec2(1.0);   // in tiles
uniform vec2 offset = vec2(0.0);     // top left of the view, in art pixels
uniform float tile_px = 8.0;         // art pixels per tile, this is the zoom
uniform vec2 view_size = vec2(380.0, 177.0);

const vec3 INK = vec3(0.227, 0.125, 0.063);
const vec3 INK_SOFT = vec3(0.420, 0.271, 0.149);
const vec3 INK_FAR = vec3(0.525, 0.396, 0.227);
const vec3 PAPER_DARK = vec3(0.733, 0.604, 0.388);
const vec3 PAPER = vec3(0.800, 0.682, 0.471);
const vec3 PAPER_LIGHT = vec3(0.855, 0.757, 0.565);
const vec3 CAVE = vec3(0.914, 0.839, 0.659);
const vec3 CAVE_LIGHT = vec3(0.945, 0.886, 0.733);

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

// Wobble, so straight tile edges look drawn by hand.
vec2 wobble(vec2 p) {
	float k = clamp(tile_px / 8.0, 0.45, 1.2);
	return p + k * vec2(3.0 * noise(p, 7.0, 1.0) + 1.8 * noise(p, 3.0, 2.0), 2.2 * noise(p, 9.0, 3.0) + 1.6 * noise(p, 3.0, 4.0));
}

// 1 = open, 2 = wall, 0 = unknown
int tile_at(vec2 t) {
	if (t.x < 0.0 || t.y < 0.0 || t.x >= map_size.x || t.y >= map_size.y) {
		return 0;
	}
	vec4 c = texelFetch(tiles, ivec2(t), 0);
	return c.r > 0.5 ? 1 : (c.g > 0.5 ? 2 : 0);
}

int at(vec2 p) {
	return tile_at(floor(wobble(p) / tile_px));
}

void fragment() {
	vec2 p = floor(UV * view_size) + offset + 0.5;
	float big = noise(p, 34.0, 11.0);
	float mid = noise(p, 11.0, 12.0);
	float small = noise(p, 4.0, 13.0);
	vec3 col;
	if (at(p) == 1) {
		col = big + 0.4 * mid > 0.1 ? CAVE_LIGHT : CAVE;
		// Darker wash along the edge of the cave.
		bool rim = false;
		float reach = 3.0 + 1.6 * mid;
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785398;
			if (at(p + vec2(cos(a), sin(a)) * reach) != 1) {
				rim = true;
			}
		}
		if (rim) {
			col *= vec3(0.84, 0.80, 0.72);
		}
		// The line itself: ink next to a known wall, dashes where it is still unexplored.
		bool edge = at(p + vec2(1.0, 0.0)) != 1 || at(p - vec2(1.0, 0.0)) != 1 || at(p + vec2(0.0, 1.0)) != 1 || at(p - vec2(0.0, 1.0)) != 1;
		bool wall = false;
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				if (at(p + vec2(float(x), float(y)) * 2.0) == 2) {
					wall = true;
				}
			}
		}
		if (edge) {
			if (wall) {
				col = INK;
			} else if (mod(p.x + p.y, 6.0) < 3.0) {
				col = INK_SOFT;
			}
		} else if (tile_px > 5.5 && at(p + vec2(0.0, 2.0)) == 2) {
			col = INK;  // floors are a thicker line
		}
	} else {
		float k = big + 0.35 * mid;
		col = k < -0.2 ? PAPER_DARK : (big + 0.5 * mid > 0.27 ? PAPER_LIGHT : PAPER);
		if (hash(floor(p), 21.0) > 0.9985) {
			col = PAPER_DARK;
		}
		// How far is the nearest cave, and the nearest known wall?
		vec2 w = wobble(p);
		vec2 t = floor(w / tile_px);
		float to_cave = 99.0;
		float to_wall = 99.0;
		int reach = int(ceil(16.0 / tile_px));
		for (int y = -reach; y <= reach; y++) {
			for (int x = -reach; x <= reach; x++) {
				vec2 q = t + vec2(float(x), float(y));
				int c = tile_at(q);
				if (c != 0) {
					float d = length(max(max(q * tile_px - w, w - (q + 1.0) * tile_px), 0.0));
					if (c == 1) {
						to_cave = min(to_cave, d);
					} else {
						to_wall = min(to_wall, d);
					}
				}
			}
		}
		if (to_cave < 13.0 + 6.0 * mid && to_wall < 7.0 + 4.0 * mid) {
			if (to_cave < 9.0 + 5.0 * mid) {
				col *= vec3(0.88, 0.85, 0.80);
			}
			// Little bundles of pen strokes, each in its own direction.
			vec2 c = floor((p + vec2(4.0 * noise(p, 6.0, 31.0), 4.0 * noise(p, 6.0, 32.0))) / 5.0);
			float dir = hash(c, 33.0);
			float s = dir < 0.34 ? mod(p.x, 2.0) : (dir < 0.68 ? mod(p.y, 2.0) : (dir < 0.84 ? mod(p.x + p.y, 3.0) : mod(p.x - p.y, 3.0)));
			if (s < 1.0 && to_cave > 0.8 && hash(c, 34.0) > to_cave / 26.0) {
				col = to_cave < 8.0 ? INK_SOFT : INK_FAR;
			}
		}
	}
	COLOR = vec4(col, 1.0);
}
