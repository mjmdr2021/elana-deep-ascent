class_name AntQueenArt
extends Sprite2D
# Only the look of the Ant Queen. The game's own script decides when she lays, hardens, gets hurt and dies, and calls:
#   lay()   harden()   break_armor()   hit()   die()
# While her armor is up she uses the golden pictures by herself.

signal egg_out(where: Vector2)           # the egg leaves her now, in world coordinates. Comes once for every lay()
signal hardened                          # the golden shell is closed
signal armor_broken                      # her normal shell is back
signal died                              # she lies still. The last picture stays

const DIR := "res://assets/ant_queen/"
const COLUMNS := 6
const FLOOR := 116.0                     # the floor, from the top of the picture
const EGG_FRAME := 8                     # of lay, counted from 0
const EGG_PLACE := Vector2(202, 106)
const TIMES := {                         # seconds for every frame
	idle = [0.125, 0.125, 0.125, 0.125, 0.125, 0.125, 0.125, 0.125, 0.125, 0.125, 0.125, 0.125],
	idle_flutter = [0.125, 0.125, 0.125, 0.0625, 0.0625, 0.0625, 0.0625, 0.0625, 0.0625, 0.0625, 0.0625, 0.0625, 0.0625, 0.0625, 0.0625, 0.125, 0.125, 0.125],
	idle_flutter_armor = [0.125, 0.125, 0.125, 0.0625, 0.0625, 0.0625, 0.0625, 0.0625, 0.0625, 0.0625, 0.0625, 0.0625, 0.0625, 0.0625, 0.0625, 0.125, 0.125, 0.125],
	lay = [0.08, 0.1, 0.085, 0.08, 0.08, 0.08, 0.08, 0.09, 0.09, 0.08, 0.08, 0.09, 0.09],
	idle_armor = [0.125, 0.125, 0.125, 0.125, 0.125, 0.125, 0.125, 0.125, 0.125, 0.125, 0.125, 0.125],
	lay_armor = [0.08, 0.1, 0.085, 0.08, 0.08, 0.08, 0.08, 0.09, 0.09, 0.08, 0.08, 0.09, 0.09],
	harden = [0.09, 0.1, 0.07, 0.07, 0.07, 0.07, 0.07, 0.07, 0.07, 0.09],
	armor_break = [0.05, 0.09, 0.06, 0.07, 0.08, 0.09, 0.09],
	hit_armor = [0.05, 0.05, 0.06, 0.06],
	hit = [0.06, 0.07, 0.07, 0.07],
	death = [0.07, 0.08, 0.08, 0.08, 0.08, 0.08, 0.09, 0.09, 0.09, 0.09, 0.1, 0.11, 0.13, 0.4],
}

@export var fx: AntQueenFx               # gold pieces when the armor breaks. Can stay empty
@export_range(0.3, 3.0, 0.05) var speed := 1.0
@export var flutter_after := Vector2i(2, 4)      # her old wings flutter after this many rounds of idle, picked at random

var armored := false
var dead := false
var _now := "idle"
var _t := 0.0
var _egg_due := false
var _next := ""                          # what comes after the running animation
var _pictures := {}
var _rounds := 3                         # rounds of idle until the next flutter

func _ready() -> void:
	centered = false
	hframes = COLUMNS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for a in TIMES:
		_pictures[a] = load(DIR + "queen_" + a + ".png")
	_play("idle")

# Lays one egg. Listen to egg_out for the right moment to make the real egg
func lay() -> void:
	if dead:
		return
	if _now in ["harden", "armor_break", "lay", "lay_armor"]:
		if _next == "":
			_next = "lay"
		return
	_play("lay_armor" if armored else "lay")
	_egg_due = true

func harden() -> void:
	if dead or armored:
		return
	if _now == "lay":                    # lets her finish, it is about a second
		_next = "harden"
		return
	armored = true
	_play("harden")

func break_armor() -> void:
	if _next == "harden":                # it broke before she could even show it
		_next = ""
	if dead or not armored:
		return
	armored = false
	_play("armor_break")

# She was hit. With armor it is only a clang and sparks, without armor it hurts. It never interrupts the laying.
# where = the place of the hit in the world, for the sparks. Can be left out
func hit(where := Vector2.INF) -> void:
	if dead:
		return
	if armored:
		if fx and where != Vector2.INF:
			fx.sparks(where, global_transform * Transform2D(0.0, offset))
		if _now.begins_with("idle") or (_now == "hit_armor" and frame >= 2):
			_play("hit_armor")
	elif _now.begins_with("idle") or (_now == "hit" and frame >= 2):
		_play("hit")

func die() -> void:
	if dead:
		return
	dead = true
	armored = false
	_egg_due = false
	_next = ""
	_play("death")

# Back to the start, for example when the player respawns. with_armor for loading a save
func reset(with_armor := false) -> void:
	dead = false
	armored = with_armor
	_egg_due = false
	_next = ""
	_play("idle_armor" if armored else "idle")

func _play(a: String) -> void:
	if _egg_due:                         # she was interrupted before the egg came out: it comes now
		_give_egg()
	_now = a
	texture = _pictures[a]
	vframes = int(ceil(TIMES[a].size() / float(COLUMNS)))
	frame = 0
	_t = TIMES[a][0]

func _give_egg() -> void:
	_egg_due = false
	egg_out.emit(to_global(EGG_PLACE + offset))

func _process(delta: float) -> void:
	_t -= delta * speed
	while _t <= 0.0:
		var list: Array = TIMES[_now]
		if frame + 1 < list.size():
			frame += 1
			_t += list[frame]
			if _egg_due and frame == EGG_FRAME + 1:
				_give_egg()
			if _now == "armor_break" and frame == 3 and fx:
				fx.burst(global_transform * Transform2D(0.0, offset))
			continue
		if _now == "death":
			_t = INF
			died.emit()
			return
		if _now.begins_with("idle"):     # every round ends where the next one starts, so she can change here
			var left := _t
			_rounds -= 1
			if _rounds <= 0 and not _now.contains("flutter"):
				_rounds = randi_range(flutter_after.x, maxi(flutter_after.x, flutter_after.y))
				_play("idle_flutter_armor" if armored else "idle_flutter")
			else:
				_play("idle_armor" if armored else "idle")
			_t += left
			continue
		var was := _now
		var wanted := _next
		_next = ""
		_play("idle_armor" if armored else "idle")
		if was == "harden":
			hardened.emit()
		elif was == "armor_break":
			armor_broken.emit()
		if wanted == "lay":
			lay()
		elif wanted == "harden":
			harden()
