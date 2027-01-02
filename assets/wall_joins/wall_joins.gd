extends RefCounted
# Adds the 25 missing shapes to a TileSet, and puts them into a room that is already painted.
# Every image has 5 x 5 tiles of 16 x 16, in the order of SHAPES, row by row.

# Open sides (T L R B), open corners between two closed sides (tl tr bl br),
# and the normal tile with the same open sides in the 272x112 sheet, as a 16 x 16 grid.
const SHAPES := [
	["LB", "tr", Vector2i(3, 3)],
	["RB", "tl", Vector2i(5, 3)],
	["TL", "br", Vector2i(3, 1)],
	["TR", "bl", Vector2i(5, 1)],
	["L", "tr", Vector2i(9, 5)],
	["L", "br", Vector2i(9, 5)],
	["L", "tr br", Vector2i(9, 5)],
	["B", "tl", Vector2i(13, 5)],
	["B", "tr", Vector2i(13, 5)],
	["B", "tl tr", Vector2i(13, 5)],
	["R", "tl", Vector2i(15, 5)],
	["R", "bl", Vector2i(15, 5)],
	["R", "tl bl", Vector2i(15, 5)],
	["T", "br", Vector2i(11, 5)],
	["T", "bl", Vector2i(11, 5)],
	["T", "br bl", Vector2i(11, 5)],
	["", "tl tr", Vector2i(13, 1)],
	["", "tl bl", Vector2i(13, 1)],
	["", "tr br", Vector2i(13, 1)],
	["", "br bl", Vector2i(13, 1)],
	["", "tl tr br", Vector2i(13, 1)],
	["", "tl tr bl", Vector2i(13, 1)],
	["", "tl br bl", Vector2i(13, 1)],
	["", "tr br bl", Vector2i(13, 1)],
	["", "tl tr br bl", Vector2i(13, 1)],
]
const CORNER_TILE := Vector2i(7, 1)      # normal tile with only the bottom right corner open
# The 22 normal tiles in the 272x112 sheet
const NORMAL := {
	"TLR+": Vector2i(1, 1),
	"TL+": Vector2i(3, 1),
	"TR+": Vector2i(5, 1),
	"+br": Vector2i(7, 1),
	"+bl": Vector2i(9, 1),
	"+trbl": Vector2i(11, 1),
	"+": Vector2i(13, 1),
	"LR+": Vector2i(1, 3),
	"LB+": Vector2i(3, 3),
	"RB+": Vector2i(5, 3),
	"+tr": Vector2i(7, 3),
	"+tl": Vector2i(9, 3),
	"+tlbr": Vector2i(11, 3),
	"TLRB+": Vector2i(13, 3),
	"LRB+": Vector2i(1, 5),
	"TLB+": Vector2i(3, 5),
	"TB+": Vector2i(5, 5),
	"TRB+": Vector2i(7, 5),
	"L+": Vector2i(9, 5),
	"T+": Vector2i(11, 5),
	"B+": Vector2i(13, 5),
	"R+": Vector2i(15, 5),
}
const CORNERS := {
	"tl": [Vector2i(-1, -1), TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER],
	"tr": [Vector2i(1, -1), TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER],
	"bl": [Vector2i(-1, 1), TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER],
	"br": [Vector2i(1, 1), TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER],
}
const SIDES := { "T": Vector2i(0, -1), "L": Vector2i(-1, 0), "R": Vector2i(1, 0), "B": Vector2i(0, 1) }

# from_source is the normal 272x112 sheet of the room. Copies collision and all other settings from its tiles and
# sets the terrain. Returns the id of the new source.
static func add(tiles: TileSet, from_source: int, image: Texture2D) -> int:
	var old := tiles.get_source(from_source) as TileSetAtlasSource
	var corner := old.get_tile_data(CORNER_TILE, 0)
	var src := TileSetAtlasSource.new()
	src.texture = image
	src.texture_region_size = Vector2i(16, 16)
	var id := tiles.add_source(src)
	for i in SHAPES.size():
		var at := Vector2i(i % 5, i / 5)
		src.create_tile(at)
		var t := src.get_tile_data(at, 0)
		var closed: bool = SHAPES[i][0] == ""
		_copy(tiles, corner if closed else old.get_tile_data(SHAPES[i][2], 0), t)
		t.texture_origin = corner.texture_origin
		if corner.terrain_set < 0 or tiles.get_terrain_set_mode(corner.terrain_set) != TileSet.TERRAIN_MODE_MATCH_CORNERS_AND_SIDES:
			continue
		var bottom_right := TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER
		if closed:
			t.set_terrain_peering_bit(bottom_right, corner.terrain)
		for c: String in SHAPES[i][1].split(" "):
			t.set_terrain_peering_bit(CORNERS[c][1], corner.get_terrain_peering_bit(bottom_right))
	return id

# The shape of a cell: open sides, "+", open corners in the order tl tr bl br. Every painted cell counts as closed.
static func shape_at(layer: TileMapLayer, cell: Vector2i) -> String:
	var shape := ""
	for s: String in SIDES:
		if not _closed(layer, cell + SIDES[s]):
			shape += s
	shape += "+"
	for c: String in CORNERS:
		var d: Vector2i = CORNERS[c][0]
		if _closed(layer, cell + Vector2i(d.x, 0)) and _closed(layer, cell + Vector2i(0, d.y)) and not _closed(layer, cell + d):
			shape += c
	return shape

static func _closed(layer: TileMapLayer, cell: Vector2i) -> bool:
	return layer.get_cell_source_id(cell) != -1

# Same as shape_at() above, but for a TileMap node (this project doesn't use TileMapLayer).
static func shape_at_tilemap(tm: TileMap, layer: int, cell: Vector2i) -> String:
	var shape := ""
	for s: String in SIDES:
		if not _closed_tilemap(tm, layer, cell + SIDES[s]):
			shape += s
	shape += "+"
	for c: String in CORNERS:
		var d: Vector2i = CORNERS[c][0]
		if _closed_tilemap(tm, layer, cell + Vector2i(d.x, 0)) and _closed_tilemap(tm, layer, cell + Vector2i(0, d.y)) and not _closed_tilemap(tm, layer, cell + d):
			shape += c
	return shape

static func _closed_tilemap(tm: TileMap, layer: int, cell: Vector2i) -> bool:
	return tm.get_cell_source_id(layer, cell) != -1

# Fixes the wrong joins of a painted layer, and the normal tiles right next to them if those are wrong too.
# from_sources: the sources of this room that may be replaced, the normal sheet first.
# With only_count it changes nothing. Returns how many joins were wrong.
static func fix(layer: TileMapLayer, from_sources: Array[int], new_source: int, only_count := false) -> int:
	var joins := {}
	for i in SHAPES.size():
		var order := ""
		for c: String in CORNERS:
			if SHAPES[i][1].split(" ").has(c):
				order += c
		joins[SHAPES[i][0] + "+" + order] = Vector2i(i % 5, i / 5)
	var wrong: Array[Vector2i] = []
	for cell in layer.get_used_cells():
		if from_sources.has(layer.get_cell_source_id(cell)) and joins.has(shape_at(layer, cell)):
			wrong.append(cell)
	if only_count:
		return wrong.size()
	for cell in wrong:
		layer.set_cell(cell, new_source, joins[shape_at(layer, cell)])
	for cell in wrong:
		for y in range(-1, 2):
			for x in range(-1, 2):
				var near := cell + Vector2i(x, y)
				if layer.get_cell_source_id(near) != from_sources[0]:
					continue
				var tile: Vector2i = NORMAL.get(shape_at(layer, near), Vector2i(-1, -1))
				if tile.x >= 0 and layer.get_cell_atlas_coords(near) != tile:
					layer.set_cell(near, from_sources[0], tile)
	return wrong.size()

# Same as fix() above, but for a TileMap node (this project doesn't use TileMapLayer).
static func fix_tilemap(tm: TileMap, layer: int, from_sources: Array[int], new_source: int, only_count := false) -> int:
	var joins := {}
	for i in SHAPES.size():
		var order := ""
		for c: String in CORNERS:
			if SHAPES[i][1].split(" ").has(c):
				order += c
		joins[SHAPES[i][0] + "+" + order] = Vector2i(i % 5, i / 5)
	var wrong: Array[Vector2i] = []
	for cell in tm.get_used_cells(layer):
		if from_sources.has(tm.get_cell_source_id(layer, cell)) and joins.has(shape_at_tilemap(tm, layer, cell)):
			wrong.append(cell)
	if only_count:
		return wrong.size()
	for cell in wrong:
		tm.set_cell(layer, cell, new_source, joins[shape_at_tilemap(tm, layer, cell)])
	for cell in wrong:
		for y in range(-1, 2):
			for x in range(-1, 2):
				var near := cell + Vector2i(x, y)
				if tm.get_cell_source_id(layer, near) != from_sources[0]:
					continue
				var tile: Vector2i = NORMAL.get(shape_at_tilemap(tm, layer, near), Vector2i(-1, -1))
				if tile.x >= 0 and tm.get_cell_atlas_coords(layer, near) != tile:
					tm.set_cell(layer, near, from_sources[0], tile)
	return wrong.size()

static func _copy(tiles: TileSet, a: TileData, b: TileData) -> void:
	for l in tiles.get_physics_layers_count():
		b.set_collision_polygons_count(l, a.get_collision_polygons_count(l))
		b.set_constant_linear_velocity(l, a.get_constant_linear_velocity(l))
		b.set_constant_angular_velocity(l, a.get_constant_angular_velocity(l))
		for p in a.get_collision_polygons_count(l):
			b.set_collision_polygon_points(l, p, a.get_collision_polygon_points(l, p))
			b.set_collision_polygon_one_way(l, p, a.is_collision_polygon_one_way(l, p))
			b.set_collision_polygon_one_way_margin(l, p, a.get_collision_polygon_one_way_margin(l, p))
	for l in tiles.get_occlusion_layers_count():
		b.set_occluder(l, a.get_occluder(l))
	for l in tiles.get_navigation_layers_count():
		b.set_navigation_polygon(l, a.get_navigation_polygon(l))
	for l in tiles.get_custom_data_layers_count():
		b.set_custom_data_by_layer_id(l, a.get_custom_data_by_layer_id(l))
	b.terrain_set = a.terrain_set
	if a.terrain_set >= 0:
		b.terrain = a.terrain
		for side in 16:
			if a.is_valid_terrain_peering_bit(side):
				b.set_terrain_peering_bit(side, a.get_terrain_peering_bit(side))
	b.material = a.material
	b.modulate = a.modulate
	b.z_index = a.z_index
	b.y_sort_origin = a.y_sort_origin
