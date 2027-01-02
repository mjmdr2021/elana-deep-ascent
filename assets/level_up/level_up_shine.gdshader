shader_type canvas_item;
render_mode unshaded;
// A band of light over the frame her sprite shows, then a short warm flash.
uniform sampler2D sheet : filter_nearest;
uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0);   // in pixels of the sheet
uniform bool flip = false;
uniform float band = 99.0;                         // the row the light is at
uniform float flash = 0.0;
uniform vec3 light : source_color = vec3(1.0, 0.922, 0.58);
uniform vec3 white : source_color = vec3(1.0, 0.992, 0.94);

void fragment() {
	vec2 p = floor(UV * region.zw);
	vec2 q = flip ? vec2(region.z - 1.0 - p.x, p.y) : p;
	float a = texelFetch(sheet, ivec2(region.xy + q), 0).a;
	float d = abs(p.y - band);
	float k = d < 1.0 ? 0.85 : (d < 2.5 ? 0.5 : (d < 4.5 ? 0.22 : 0.0));
	float f = floor(flash * 5.0 + 0.5) / 5.0 * 0.9;
	COLOR = vec4(f > k ? mix(light, white, f) : light, step(0.5, a) * max(k, f));
}
