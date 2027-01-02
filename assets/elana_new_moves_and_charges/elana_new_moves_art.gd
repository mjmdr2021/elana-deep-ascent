class_name ElanaNewMovesArt
extends RefCounted
## Elana's second wave of attack/charge/movement art (assets/elana_new_moves_and_charges/README.md).
## Same AtlasTexture-slicing convention as ElanaMoveArt (assets/elana_and_glint) —
## this just targets a different source folder and, unlike that one, REPLACES
## any animation of the same name instead of skipping it (README: "Files with
## a name that exists already replace the old ones"). Call AFTER
## ElanaMoveArt.setup() so these overrides win.

const ATTACK_DIR := "res://assets/elana_new_moves_and_charges/attacks/"
const MOVEMENT_DIR := "res://assets/elana_new_moves_and_charges/movement/"

## anim name -> [frame_w, frame_h, frame_count, times_ms, loop]
const ATTACKS := {
	"fist_punch_down": [94, 75, 5, [110, 35, 45, 50, 80], false],
	"plunge_fist_start": [94, 75, 2, [90, 45], false],
	"plunge_fist_fall": [94, 75, 4, [25, 25, 25, 25], true],
	"plunge_fist_land": [94, 75, 4, [35, 45, 60, 130], false],
	"sword_charge": [94, 67, 4, [60, 60, 60, 60], true],
	"sword_charge_more": [94, 67, 2, [60, 60], true],
	"sword_charge_full": [94, 67, 2, [60, 60], true],
	"spear_charged_dash": [142, 59, 4, [30, 30, 30, 30], true],
	"claw_air_down_start": [94, 75, 2, [80, 40], false],
	"claw_air_down_fall": [94, 75, 4, [25, 25, 25, 25], true],
	"claw_air_down_land": [94, 75, 4, [35, 45, 60, 130], false],
	"sword_air_attack": [46, 27, 8, [55, 45, 24, 30, 40, 45, 50, 50], false],
	"spear_air_attack": [46, 27, 6, [60, 50, 26, 40, 45, 60], false],
	"hammer_air_attack": [46, 27, 7, [90, 130, 32, 45, 80, 90, 90], false],
	"claw_air_attack": [46, 27, 6, [50, 45, 26, 35, 45, 60], false],
	"hammer_spin_charge": [94, 75, 4, [60, 60, 60, 60], true],
	"hammer_spin_charge_more": [94, 75, 2, [60, 60], true],
	"hammer_spin_charge_full": [94, 75, 2, [60, 60], true],
	"claw_charge_spin_slow": [94, 75, 8, [40, 40, 40, 40, 40, 40, 40, 40], true],
	"claw_charge_spin_fast": [94, 75, 8, [25, 25, 25, 25, 25, 25, 25, 25], true],
	"claw_charge_spin_full": [94, 75, 8, [17, 17, 17, 17, 17, 17, 17, 17], true],
	"claw_shoot": [94, 75, 2, [45, 100], false],
	"claw_pulled_by_chain": [78, 59, 4, [35, 35, 35, 35], true],
	"claw_arrive_cut": [94, 75, 3, [50, 60, 140], false],
}

## anim name -> [frame_w, frame_h, frame_count, times_ms, loop]
const MOVEMENT := {
	"jump": [78, 59, 2, [60, 100], false],
	"fall_start": [78, 59, 1, [70], false],
	"fall": [78, 59, 2, [80, 80], true],
	"jump_sword": [78, 59, 2, [60, 100], false],
	"fall_sword_start": [78, 59, 1, [70], false],
	"fall_sword": [78, 59, 2, [80, 80], true],
	"jump_spear": [78, 59, 2, [60, 100], false],
	"fall_spear_start": [78, 59, 3, [50, 50, 50], false],
	"fall_spear": [78, 59, 2, [80, 80], true],
	"jump_hammer": [78, 59, 2, [60, 100], false],
	"fall_hammer_start": [78, 59, 1, [70], false],
	"fall_hammer": [78, 59, 2, [80, 80], true],
	"jump_claw": [78, 59, 2, [60, 100], false],
	"fall_claw_start": [78, 59, 1, [70], false],
	"fall_claw": [78, 59, 2, [80, 80], true],
	# Frame order/timing matches the weaponless "dash" pose exactly -- driven
	# by _update_dash_frame() setting .frame by hand, same as that one, so the
	# loop flag here is never actually read during play.
	"air_dash_sword": [78, 59, 6, [33, 33, 33, 83, 83, 70], false],
	"air_dash_spear": [78, 59, 6, [33, 33, 33, 83, 83, 70], false],
	"air_dash_hammer": [78, 59, 6, [33, 33, 33, 83, 83, 70], false],
	"air_dash_claw": [78, 59, 6, [33, 33, 33, 83, 83, 70], false],
	"wall_grab_sword": [78, 59, 3, [60, 90, 350], false],
	"wall_slide_sword": [78, 59, 4, [71, 71, 71, 71], true],
	"wall_jump_sword": [78, 59, 3, [60, 80, 100], false],
	"wall_grab_spear": [78, 59, 3, [60, 90, 350], false],
	"wall_slide_spear": [78, 59, 4, [71, 71, 71, 71], true],
	"wall_jump_spear": [78, 59, 3, [60, 80, 100], false],
	"wall_grab_hammer": [78, 59, 3, [60, 90, 350], false],
	"wall_slide_hammer": [78, 59, 4, [71, 71, 71, 71], true],
	"wall_jump_hammer": [78, 59, 3, [60, 80, 100], false],
	"wall_grab_claw": [78, 59, 3, [60, 90, 350], false],
	"wall_slide_claw": [78, 59, 4, [71, 71, 71, 71], true],
	"wall_jump_claw": [78, 59, 3, [60, 80, 100], false],
}

static func setup(sprite_frames: SpriteFrames) -> void:
	_add_all(sprite_frames, ATTACKS, ATTACK_DIR)
	_add_all(sprite_frames, MOVEMENT, MOVEMENT_DIR)

static func _add_all(sprite_frames: SpriteFrames, table: Dictionary, dir: String) -> void:
	for anim_name in table.keys():
		if sprite_frames.has_animation(anim_name):
			sprite_frames.remove_animation(anim_name)
		var data: Array = table[anim_name]
		var frame_size := Vector2(data[0], data[1])
		var frame_count: int = data[2]
		var times: Array = data[3]
		var loop: bool = data[4]
		var tex: Texture2D = load(dir + "elana_" + anim_name + ".png")
		sprite_frames.add_animation(anim_name)
		sprite_frames.set_animation_speed(anim_name, 1000.0)   # durations are in ms -> seconds
		sprite_frames.set_animation_loop(anim_name, loop)
		for i in frame_count:
			var t := AtlasTexture.new()
			t.atlas = tex
			t.region = Rect2(Vector2(i * frame_size.x, 0.0), frame_size)
			t.filter_clip = true
			sprite_frames.add_frame(anim_name, t, times[i])
