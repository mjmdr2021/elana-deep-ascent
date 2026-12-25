extends Control

var connections: Array = []
var node_positions: Dictionary = {}
var node_sizes: Dictionary = {}    # node_id -> actual box size (80 for ability nodes, 64 otherwise)
var node_colors: Dictionary = {}   # node_id -> Color, keyed by each connection's SOURCE node
var node_unlocked: Dictionary = {} # node_id -> bool (invested, rank > 0) — refreshed live, unlike the above

const NODE_W: float = 64.0
const NODE_H: float = 64.0
const GAP_Y: float = 20.0       # how far past the source node's real bottom edge the detour dips
const PIPE_WIDTH: float = 6.0
const SHADOW_WIDTH: float = 2.0
const SHADOW_OFFSET: float = 2.0
const DEFAULT_COLOR := Color(0.4, 0.55, 0.4, 0.65)
const LOCKED_DIM: float = 0.35  # how much a not-yet-unlocked pipe is darkened

func _node_size(id: String) -> float:
	return node_sizes.get(id, NODE_H)

# A pipe shows the branch's full bright color once the node it LEADS INTO is
# unlocked (invested) — until then it stays dim, like the flow hasn't
# reached it yet.
func _pipe_color(a_id: String, b_id: String) -> Color:
	var base: Color = node_colors.get(a_id, DEFAULT_COLOR)
	if node_unlocked.get(b_id, false):
		return base
	return Color(base.r * LOCKED_DIM, base.g * LOCKED_DIM, base.b * LOCKED_DIM, base.a)

func _draw() -> void:
	# Several connections sharing the same source (e.g. herb_mastery's 4
	# branch roots) can overlap on the exact same gap-detour path, since they
	# all route through the same gap_y. When that happens, whichever one
	# draws last wins on the shared pixels — so dim (locked) ones draw
	# first and bright (unlocked) ones draw after, guaranteeing an unlocked
	# connection never gets hidden under a locked sibling's overdraw.
	var sorted_connections: Array = connections.duplicate()
	sorted_connections.sort_custom(func(c1, c2):
		return int(node_unlocked.get(c1[1], false)) < int(node_unlocked.get(c2[1], false)))
	for conn in sorted_connections:
		var a_id: String = conn[0]
		var b_id: String = conn[1]
		if not (node_positions.has(a_id) and node_positions.has(b_id)):
			continue
		var a_pos: Array = node_positions[a_id]
		var b_pos: Array = node_positions[b_id]
		# Centers sit at the same grid-slot regardless of box size (an ability
		# node grows symmetrically around the same center a normal one would
		# occupy there), so the normal NODE_W/NODE_H always finds the center.
		var a_center := Vector2(a_pos[0] + NODE_W * 0.5, a_pos[1] + NODE_H * 0.5)
		var b_center := Vector2(b_pos[0] + NODE_W * 0.5, b_pos[1] + NODE_H * 0.5)
		var color := _pipe_color(a_id, b_id)

		# Right-angle only, and never cut through a node square that isn't
		# part of this connection (e.g. a same-row connection that skips a
		# middle node, or a diagonal whose bend point lands on a sibling).
		# When the direct route would cross one, detour through the empty
		# gap between rows instead — that space never has a node in it.
		if is_equal_approx(a_center.y, b_center.y):
			if _row_blocked(a_center.y, a_center.x, b_center.x, a_id, b_id):
				_draw_gap_detour(a_center, b_center, color)
			else:
				_draw_pipe_segment(a_center, b_center, color)
		else:
			var bend := Vector2(b_center.x, a_center.y)
			if _row_blocked(a_center.y, a_center.x, b_center.x, a_id, b_id):
				_draw_gap_detour(a_center, b_center, color)
			else:
				_draw_pipe_segment(a_center, bend, color)
				_draw_pipe_segment(bend, b_center, color)

# One axis-aligned "pipe" segment: a thick colored line with a dark shadow
# stripe along one edge (bottom for horizontal runs, right for vertical ones)
# — consistent with a light source from the top-left, giving it a bit of a
# 3D, tube-like look instead of a flat line.
func _draw_pipe_segment(a: Vector2, b: Vector2, color: Color) -> void:
	draw_line(a, b, color, PIPE_WIDTH)
	var shadow_color := Color(0, 0, 0, 0.55)
	var offset: Vector2 = Vector2(0, SHADOW_OFFSET) if is_equal_approx(a.y, b.y) else Vector2(SHADOW_OFFSET, 0)
	draw_line(a + offset, b + offset, shadow_color, SHADOW_WIDTH)

# True if some OTHER node's center sits on row y, between x1 and x2 — i.e. a
# straight/elbow line along that row would visibly cut through its square.
func _row_blocked(y: float, x1: float, x2: float, exclude_a: String, exclude_b: String) -> bool:
	var lo: float = min(x1, x2)
	var hi: float = max(x1, x2)
	for id in node_positions.keys():
		if id == exclude_a or id == exclude_b:
			continue
		var p: Array = node_positions[id]
		var cy: float = p[1] + NODE_H * 0.5
		if not is_equal_approx(cy, y):
			continue
		var cx: float = p[0] + NODE_W * 0.5
		# Inclusive of the endpoints too — the bend point of a diagonal
		# connector lands exactly on another node's column constantly in a
		# grid layout (e.g. phantom_blur -> double_jump_skill's bend sits
		# right on luminosity_plus), not just strictly between them.
		if cx > lo - 1.0 and cx < hi + 1.0:
			return true
	return false

# Biggest footprint of any node sharing row y — a detour through that row's
# gap has to clear ALL of them, not just the one it's departing from (a's own
# row can easily contain a bigger ability-sized sibling, e.g. the gateway row
# mixes 64px herb_mastery with two 80px ability nodes).
func _row_max_size(y: float) -> float:
	var max_size: float = NODE_H
	for id in node_positions.keys():
		var p: Array = node_positions[id]
		var cy: float = p[1] + NODE_H * 0.5
		if is_equal_approx(cy, y):
			max_size = max(max_size, _node_size(id))
	return max_size

# Dips from a_center down past the REAL bottom edge of the tallest node in
# a's row (which may be bigger than the normal 64 footprint) into the gap
# below it, crosses to b's column in that empty gap, then rises into b_center.
func _draw_gap_detour(a_center: Vector2, b_center: Vector2, color: Color) -> void:
	var gap_y: float = a_center.y + _row_max_size(a_center.y) * 0.5 + GAP_Y
	var a_exit := Vector2(a_center.x, gap_y)
	var b_entry := Vector2(b_center.x, gap_y)
	_draw_pipe_segment(a_center, a_exit, color)
	_draw_pipe_segment(a_exit, b_entry, color)
	_draw_pipe_segment(b_entry, b_center, color)
