extends Control

# A horizontal rule that starts solid near the left edge and progressively
# breaks up into smaller, more transparent, more widely-spaced dots toward
# the right — used under the skill name in the info panel.
var line_color: Color = Color(0.85, 0.85, 0.65)

func _draw() -> void:
	var w: float = size.x
	if w <= 0.0:
		return
	var y: float = size.y / 2.0
	var x: float = 0.0
	while x < w:
		var t: float = x / w
		var seg_len: float = lerp(6.0, 2.0, t)
		var gap: float = lerp(0.0, 12.0, t)
		var alpha: float = lerp(0.9, 0.1, t)
		var seg_color := Color(line_color.r, line_color.g, line_color.b, alpha)
		draw_line(Vector2(x, y), Vector2(min(x + seg_len, w), y), seg_color, 2.0)
		x += seg_len + gap
