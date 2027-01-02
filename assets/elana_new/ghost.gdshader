shader_type canvas_item;
render_mode unshaded;
// Draws a sprite tinted in one color. Used for the trail of the dash.
varying vec4 paint;

void vertex() {
	paint = COLOR;
}

void fragment() {
	vec4 own = texture(TEXTURE, UV);
	COLOR = vec4(mix(own.rgb, paint.rgb, 0.65), step(0.5, own.a) * paint.a);
}
