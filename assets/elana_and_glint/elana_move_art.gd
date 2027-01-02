class_name ElanaMoveArt
extends RefCounted
## Elana's per-move attack/plunge/movement art (assets/elana_and_glint/README.md).
## Adds every animation below into her EXISTING AnimatedSprite2D.sprite_frames
## (the one already baked in elana.tscn with idle/walk/jump/dash per weapon) —
## same AtlasTexture-slicing pattern AntArt/ElementArt use elsewhere, just
## merged into the shared resource instead of a dedicated one, since elana.gd
## keeps picking animations off a single SpriteFrames object.
## Animation name = the file name without "elana_" — e.g. elana_hammer_up.png -> "hammer_up".
## Times are thousandths of a second (ms) per frame, exactly as the README gives them;
## _update_sprite()'s duration-stretch reads their real proportions, not just a frame count.

const ATTACK_DIR := "res://assets/elana_and_glint/attacks/"
const MOVEMENT_DIR := "res://assets/elana_and_glint/movement/"

## anim name -> [frame_w, frame_h, frame_count, times_ms, loop]
const ATTACKS := {
	"fist_punch_up": [94, 75, 5, [45, 24, 32, 40, 60], false],
	"fist_punch_down": [94, 75, 5, [45, 24, 32, 40, 60], false],
	"fist_air_slam": [94, 75, 7, [80, 80, 20, 32, 42, 42, 90], false],
	"fist_uppercut_charge": [94, 75, 4, [65, 65, 65, 65], true],
	"fist_uppercut_start": [94, 75, 1, [35], false],
	"fist_uppercut_rise": [94, 75, 4, [30, 30, 30, 30], true],
	"fist_uppercut_end": [94, 75, 2, [60, 120], false],
	"sword_up": [94, 75, 6, [45, 22, 24, 34, 38, 55], false],
	"sword_slam": [94, 75, 5, [55, 22, 30, 40, 60], false],
	"sword_sweep": [94, 27, 6, [90, 35, 35, 50, 50, 70], false],
	"sword_heavy_up": [94, 67, 9, [120, 110, 130, 35, 35, 45, 60, 70, 130], false],
	"sword_dash": [46, 27, 1, [220], false],
	"sword_air_dash": [46, 27, 1, [220], false],
	"sword_air_down": [94, 75, 7, [70, 60, 20, 32, 45, 45, 80], false],
	"spear_sweep": [94, 27, 9, [90, 40, 40, 40, 40, 40, 45, 55, 70], false],
	"spear_up": [94, 75, 8, [70, 28, 28, 28, 35, 40, 45, 90], false],
	"spear_dash": [46, 27, 4, [30, 30, 30, 30], true],
	"spear_air_dash": [46, 27, 4, [30, 30, 30, 30], true],
	"spear_charge": [126, 47, 4, [60, 60, 60, 60], true],
	"spear_charge_more": [126, 47, 2, [60, 60], true],
	"spear_charge_full": [126, 47, 2, [60, 60], true],
	"spear_charged_dash": [126, 47, 4, [30, 30, 30, 30], true],
	"spear_air_down": [94, 75, 10, [75, 30, 25, 22, 22, 24, 34, 40, 40, 75], false],
	"claw_sweep": [94, 27, 9, [45, 25, 25, 25, 25, 25, 25, 35, 45], false],
	"claw_up_start": [94, 75, 3, [40, 45, 25], false],
	"claw_up_rise": [94, 75, 4, [30, 30, 30, 30], true],
	"claw_up_end": [94, 75, 3, [35, 40, 90], false],
	"claw_dash": [62, 27, 4, [30, 30, 30, 30], true],
	"claw_air_dash": [62, 27, 4, [30, 30, 30, 30], true],
	"hammer_up": [94, 75, 9, [70, 75, 95, 24, 24, 34, 55, 95, 115], false],
	"hammer_down": [94, 75, 8, [70, 80, 110, 22, 34, 60, 130, 120], false],
	"hammer_side": [94, 75, 9, [70, 80, 95, 24, 24, 30, 60, 110, 130], false],
	"hammer_air_down": [94, 75, 8, [70, 80, 100, 22, 34, 55, 90, 110], false],
	"hammer_spin_charge": [94, 75, 2, [105, 105], true],
	# assets/elana_and_glint -- _heavy_warhammer()'s own 5-swing sequence (5 x
	# 0.12s hitbox + 4 x 0.05s gap between = 0.8s fixed total, never player-
	# held) gives the spin a slow first swing, a flat middle, and a slow
	# last swing. _up/_down reuse hammer_spin's own sheet (6th table entry)
	# just with different per-frame proportions, stretched in elana.gd to
	# each swing's own real window instead of hammer_spin's flat one.
	"hammer_spin_up": [94, 75, 6, [120, 105, 90, 75, 62, 50], false, "hammer_spin"],
	"hammer_spin": [94, 75, 6, [34, 34, 34, 34, 34, 34], true],
	"hammer_spin_down": [94, 75, 6, [50, 62, 75, 90, 105, 120], false, "hammer_spin"],
	"hammer_spin_end": [94, 75, 1, [320], false],
	"plunge_sword_start": [94, 75, 2, [60, 30], false],
	"plunge_sword_fall": [94, 75, 4, [25, 25, 25, 25], true],
	"plunge_sword_land": [94, 75, 4, [30, 40, 45, 90], false],
	"plunge_spear_start": [94, 75, 2, [55, 35], false],
	"plunge_spear_fall": [94, 75, 4, [25, 25, 25, 25], true],
	"plunge_spear_land": [94, 75, 4, [30, 40, 45, 90], false],
	"plunge_hammer_start": [94, 75, 2, [190, 30], false],
	"plunge_hammer_fall": [94, 75, 4, [25, 25, 25, 25], true],
	"plunge_hammer_land": [142, 75, 4, [35, 50, 75, 260], false],
	"plunge_claw_start": [94, 75, 2, [50, 95], false],
	"plunge_claw_fall": [94, 75, 1, [25], true],
	"plunge_claw_land": [94, 75, 9, [30, 28, 28, 28, 28, 28, 30, 45, 60], false],
}

## anim name -> [frame_w, frame_h, frame_count, times_ms, loop]
const MOVEMENT := {
	"dodge_roll": [46, 27, 10, [45, 36, 36, 36, 36, 36, 36, 36, 36, 50], false],
	"wall_grab": [46, 27, 3, [60, 90, 350], false],
	"wall_slide": [46, 27, 4, [71, 71, 71, 71], true],
	"wall_jump": [46, 27, 3, [60, 80, 100], false],
	"idle_play_fist": [78, 59, 48, [], false],
	"idle_play_sword": [78, 59, 48, [], false],
	"idle_play_spear": [78, 59, 58, [], false],
	"idle_play_claw": [78, 59, 60, [], false],
	"idle_play_hammer": [78, 59, 64, [], false],
}
const IDLE_PLAY_FRAME_TIME := 83

static func setup(sprite_frames: SpriteFrames) -> void:
	_add_all(sprite_frames, ATTACKS, ATTACK_DIR)
	_add_all(sprite_frames, MOVEMENT, MOVEMENT_DIR)

static func _add_all(sprite_frames: SpriteFrames, table: Dictionary, dir: String) -> void:
	for anim_name in table.keys():
		if sprite_frames.has_animation(anim_name):
			continue
		var data: Array = table[anim_name]
		var frame_size := Vector2(data[0], data[1])
		var frame_count: int = data[2]
		var times: Array = data[3]
		if times.is_empty():                 # idle_play_* — flat, uniform timing
			times = []
			times.resize(frame_count)
			times.fill(IDLE_PLAY_FRAME_TIME)
		var loop: bool = data[4]
		# Optional 6th entry -- a different source file to slice (e.g.
		# hammer_spin_up/_down reusing hammer_spin's own sheet with
		# different per-frame proportions instead of a separate image).
		var source_name: String = data[5] if data.size() > 5 else anim_name
		var tex: Texture2D = load(dir + "elana_" + source_name + ".png")
		sprite_frames.add_animation(anim_name)
		sprite_frames.set_animation_speed(anim_name, 1000.0)   # durations are in ms -> seconds
		sprite_frames.set_animation_loop(anim_name, loop)
		for i in frame_count:
			var t := AtlasTexture.new()
			t.atlas = tex
			t.region = Rect2(Vector2(i * frame_size.x, 0.0), frame_size)
			t.filter_clip = true
			sprite_frames.add_frame(anim_name, t, times[i])
