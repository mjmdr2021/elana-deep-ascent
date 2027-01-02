class_name AntHole
extends Node2D
# Hole in the back wall. Ants climb out of it when Elana is near. The origin is the middle of the hole.
# It shows a picture of the ant while it climbs, then puts the real ant in the room.

signal ant_out(ant: Node2D)

@export var ant_scene: PackedScene
@export var max_alive := 2             # ants from this hole at the same time
@export var max_total := 4             # 0 = never stops
@export var seconds_between := 2.5
@export var near := 90.0               # how close Elana must be, in pixels of the art
@export var player_group := "player"
@export var picture_faces_left := true # which way the ant looks in its own image

const CLIMB := 0.9
const LOOK := 0.4
const FLOOR := 15.0                    # where its feet stand inside the hole
const DEEP := 28.0

var _made := 0
var _alive := 0
var _wait := 0.0
var _t := -1.0
var _ant: Node2D
var _pic: Node2D
var _stand := Vector2.ZERO

func _ready() -> void:
	_made = GameData.get_purchased_count(get_tree().current_scene.scene_file_path, name)

# Starts again from zero. Use it when the room is entered again and was not loaded from new.
func reset() -> void:
	_drop_picture()
	_made = 0
	_alive = 0
	_wait = 0.0

func _process(delta: float) -> void:
	if _t >= 0.0:
		_climb(delta)
		return
	_wait -= delta
	if ant_scene == null or _wait > 0.0 or _alive >= max_alive or (max_total > 0 and _made >= max_total):
		return
	var p := get_tree().get_first_node_in_group(player_group) as Node2D
	if p and to_local(p.global_position).length() < near:
		_start(p)

func _start(p: Node2D) -> void:
	_ant = ant_scene.instantiate()
	var s := _find_sprite(_ant)
	if s == null:
		push_warning("AntHole: the ant scene has no Sprite2D or AnimatedSprite2D")
		_come_out()
		return
	_pic = Node2D.new()
	var pic: Node2D = s.duplicate(0)
	pic.transform = _path_to(s)
	pic.visible = true
	_pic.add_child(pic)
	# Stand it with its feet on the edge of the hole, in the middle.
	var box := _box(s)
	var b: Rect2 = pic.transform * box
	var right := to_local(p.global_position).x > 0.0
	_pic.scale.x = -1.0 if right == picture_faces_left else 1.0
	_stand = Vector2(-b.get_center().x * _pic.scale.x, FLOOR - b.end.y)
	_pic.position = _stand + Vector2(0, DEEP)
	$Inside.add_child(_pic)
	_t = 0.0

func _climb(delta: float) -> void:
	_t += delta
	var u := minf(1.0, _t / CLIMB)
	_pic.position = (_stand + Vector2(0, DEEP * (1.0 - u))).round()
	var l := 0.3 + 0.7 * u
	_pic.modulate = Color(l, l, l)
	if _t >= CLIMB + LOOK:
		_come_out()

func _come_out() -> void:
	var at := to_global(_stand)
	_drop_picture(false)
	_made += 1
	GameData.add_purchased_count(get_tree().current_scene.scene_file_path, name, 1)
	_alive += 1
	_wait = seconds_between
	var a := _ant
	_ant = null
	a.tree_exited.connect(func(): _alive = maxi(0, _alive - 1))
	get_parent().add_child(a)
	a.global_position = at
	ant_out.emit(a)

func _drop_picture(also_ant := true) -> void:
	_t = -1.0
	if is_instance_valid(_pic):
		_pic.queue_free()
	_pic = null
	if also_ant and is_instance_valid(_ant):
		_ant.free()
		_ant = null

func _exit_tree() -> void:
	if is_instance_valid(_ant) and not _ant.is_inside_tree():
		_ant.free()

func _find_sprite(n: Node) -> Node2D:
	for c in n.find_children("*", "", true, false):
		if (c is Sprite2D or c is AnimatedSprite2D) and c.visible:
			return c
	return null

func _path_to(s: Node2D) -> Transform2D:
	var t := s.transform
	var n := s.get_parent()
	while n and n != _ant:
		if n is Node2D:
			t = n.transform * t
		n = n.get_parent()
	return t

# The part of its image that has something drawn in it, around the origin of the sprite.
func _box(s: Node2D) -> Rect2:
	var tex: Texture2D
	var full: Vector2
	var region := Rect2()
	if s is Sprite2D:
		tex = s.texture
		if tex == null:
			return Rect2(-8, -8, 16, 16)
		region = s.region_rect if s.region_enabled else Rect2(Vector2.ZERO, tex.get_size())
		region.size /= Vector2(s.hframes, s.vframes)
		region.position += region.size * Vector2(s.frame_coords)
	else:
		tex = s.sprite_frames.get_frame_texture(s.animation, s.frame)
		if tex == null:
			return Rect2(-8, -8, 16, 16)
		region = Rect2(Vector2.ZERO, tex.get_size())
	full = region.size
	var im := tex.get_image()
	var used := Rect2(Vector2.ZERO, full)
	if im:
		if im.is_compressed():
			im.decompress()
		used = Rect2(im.get_region(Rect2i(region)).get_used_rect())
	return Rect2(used.position + s.offset - (full / 2.0 if s.centered else Vector2.ZERO), used.size)
