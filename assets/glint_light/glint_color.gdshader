shader_type canvas_item;
// Gives Glint new colors. His dark fur becomes line, his light face becomes fill, everything between is mixed.
// His eyes stay dark, and his pink cheeks stay pink.
uniform vec3 line : source_color = vec3(0.263, 0.859, 0.933);
uniform vec3 fill : source_color = vec3(0.82, 0.973, 0.988);
uniform float amount : hint_range(0.0, 1.0) = 0.0;      // 0 = his own colors, 1 = the new ones
uniform float dark = 0.62;      // brightness of his darkest fur
uniform float bright = 0.94;    // brightness of his face

void fragment() {
	vec3 own = texture(TEXTURE, UV).rgb;
	float l = dot(own, vec3(0.299, 0.587, 0.114));
	vec3 new_color = l < 0.4 ? line * 0.3 : mix(line, fill, clamp((l - dark) / (bright - dark), 0.0, 1.0));
	float teal = step(own.r + 0.04, own.b);              // cheeks, ears and the speck of dust are not teal
	vec3 tint = mix(own, new_color, amount * teal);
	COLOR.rgb *= tint / max(own, vec3(0.004));           // keeps any modulate that is already on him
}
