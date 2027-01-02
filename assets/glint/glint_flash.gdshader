shader_type canvas_item;
render_mode unshaded;
// Draws only the shape of a sprite, in one color. Used for the glow and the edge around Elana.
varying vec4 paint;

void vertex() {
	paint = COLOR;
}

void fragment() {
	COLOR = vec4(paint.rgb, step(0.5, texture(TEXTURE, UV).a) * paint.a);
}
