extends RefCounted
# Adds the uneven and broken ceiling and wall tiles to a TileSet, and mixes them into a room that is already painted.
# In every image tiles 0 to 5 are uneven, 6 is cracked, 7 is chipped, 8 is crumbled.

enum Part { CEILING, LEFT_WALL, RIGHT_WALL }       # left and right side of the room

const CELL := { Part.CEILING: Vector2i(16, 22), Part.LEFT_WALL: Vector2i(22, 16), Part.RIGHT_WALL: Vector2i(22, 16) }
const ORIGIN := { Part.CEILING: Vector2i(0, -3), Part.LEFT_WALL: Vector2i(-3, 0), Part.RIGHT_WALL: Vector2i(3, 0) }
const TILE := { Part.CEILING: Vector2i(13, 5), Part.LEFT_WALL: Vector2i(15, 5), Part.RIGHT_WALL: Vector2i(9, 5) }   # the normal tile in the 272x112 sheet
const UNEVEN := 0.8        # how often each one is picked. The normal tile is 1.0
const BROKEN := 0.25

# Copies collision, terrain and all other settings from the normal tile. Returns the id of the new source.
static func add(tiles: TileSet, from_source: int, tile: Vector2i, image: Texture2D, part: Part) -> int:
	var old := (tiles.get_source(from_source) as TileSetAtlasSource).get_tile_data(tile, 0)
	var src := TileSetAtlasSource.new()
	src.texture = image
	src.texture_region_size = CELL[part]
	var id := tiles.add_source(src)
	for i in image.get_width() / int(CELL[part].x):
		var at := Vector2i(i, 0)
		src.create_tile(at)
		var t := src.get_tile_data(at, 0)
		_copy(tiles, old, t)
		t.texture_origin = old.texture_origin + ORIGIN[part]       # the bumps stick out into the room
		t.probability = UNEVEN if i < 6 else BROKEN
	return id

# Swaps the normal tiles of one layer. The same place always gets the same tile, and never the same one twice in a row.
# Returns how many changed.
static func mix(layer: TileMapLayer, from_source: int, tile: Vector2i, new_source: int, part: Part, broken := 0.12) -> int:
	var has_broken := (layer.tile_set.get_source(new_source) as TileSetAtlasSource).get_tiles_count() > 6
	var back := Vector2i(1, 0) if part == Part.CEILING else Vector2i(0, 1)
	var picked := {}
	var cells := layer.get_used_cells_by_id(from_source, tile, 0)
	cells.sort()
	for c in cells:
		var last: int = picked.get(c - back, -1)
		var r := RandomNumberGenerator.new()
		r.seed = hash(Vector3i(c.x, c.y, part))
		r.randi()
		var pick := r.randi_range(6, 8) if has_broken and last < 6 and r.randf() < broken else r.randi_range(0, 5)
		if pick == last:
			pick = (pick + 1) % 6
		layer.set_cell(c, new_source, Vector2i(pick, 0))
		picked[c] = pick
	return cells.size()

# Same as mix() above, but for a TileMap node (this project doesn't use TileMapLayer).
static func mix_tilemap(tm: TileMap, layer: int, from_source: int, tile: Vector2i, new_source: int, part: Part, broken := 0.12) -> int:
	var has_broken := (tm.tile_set.get_source(new_source) as TileSetAtlasSource).get_tiles_count() > 6
	var back := Vector2i(1, 0) if part == Part.CEILING else Vector2i(0, 1)
	var picked := {}
	var cells := tm.get_used_cells_by_id(layer, from_source, tile)
	cells.sort()
	for c in cells:
		var last: int = picked.get(c - back, -1)
		var r := RandomNumberGenerator.new()
		r.seed = hash(Vector3i(c.x, c.y, part))
		r.randi()
		var pick := r.randi_range(6, 8) if has_broken and last < 6 and r.randf() < broken else r.randi_range(0, 5)
		if pick == last:
			pick = (pick + 1) % 6
		tm.set_cell(layer, c, new_source, Vector2i(pick, 0))
		picked[c] = pick
	return cells.size()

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
