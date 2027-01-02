shader_type canvas_item;
// Mixes a rock with the color of the wall behind it and makes it darker. Lights still work on it.
uniform vec3 wall : source_color = vec3(0.27, 0.16, 0.095);
uniform float amount : hint_range(0.0, 1.0) = 0.6;     // 0 = not mixed, 1 = only the wall color
uniform float dark : hint_range(0.0, 1.0) = 0.88;      // 1 = not darker

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, wall, amount) * dark;
}
