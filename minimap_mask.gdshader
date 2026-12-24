shader_type canvas_item;

// Recolors fog_of_war.gd's raw exploration mask for the bottom-bar minimap.
// That mask is alpha-only (1.0 = unexplored/opaque black, 0.0 = explored/
// transparent) — meant to be blended over the world's own ambient color in
// the full-screen fog shader, not displayed on its own. Sampled here with
// flat, fully-opaque colors instead so the minimap reads clearly regardless
// of whatever's behind the small panel it sits in.
uniform vec4 unexplored_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
// Baked once by fog_of_war.gd's _bake_terrain_texture() — wall vs. floor
// color per pixel, same alignment/resolution as TEXTURE (the fog mask), so
// one sample_uv reads both. Replaces the old flat explored_color with the
// room's actual shape.
uniform sampler2D terrain_tex : filter_nearest;

// Zoomed-in, player-centered view instead of the whole room at once — view_center
// is Elana's own position as a 0..1 fraction of the full mask (set every frame by
// hud.gd), view_span is how much of the full mask's width/height this box shows
// (e.g. 0.35 = about 2.85x zoom). Outside the mask's own 0..1 bounds (near a room's
// edge, the zoomed window can extend past it) reads as unexplored, same fail-safe
// fog_overlay.gdshader already uses for its own out-of-window case.
uniform vec2 view_center = vec2(0.5, 0.5);
// Per-axis now, not one scalar — set from hud.gd as an equal WORLD-space span
// divided by world_rect's own width/height separately, so the sampled window
// is a true square in world units no matter how non-square the room/mask
// image is. A single shared fraction here distorted circles into ovals
// (squashed whichever axis the room was longer along) — confirmed by
// screenshot: an obviously flattened explored trail in a wide room.
uniform vec2 view_span = vec2(0.35, 0.35);

void fragment() {
	vec2 sample_uv = view_center + (UV - 0.5) * view_span;
	bool out_of_bounds = sample_uv.x < 0.0 || sample_uv.x > 1.0 || sample_uv.y < 0.0 || sample_uv.y > 1.0;
	float fog = out_of_bounds ? 1.0 : texture(TEXTURE, sample_uv).a;
	vec4 terrain_color = texture(terrain_tex, sample_uv);
	COLOR = mix(terrain_color, unexplored_color, fog);
}
