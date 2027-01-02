class_name AntArt
extends RefCounted
## Pictures and times of the five ants. Use it like this:
##   AntArt.setup($AnimatedSprite2D, "warrior_ant")
##   $AnimatedSprite2D.play("walk")
## Every picture of one ant has the same frame size. The ant stands on the bottom row, in the middle, and looks to the LEFT.
## setup() puts the point between the feet at the position of the sprite node.

const DIR := "res://assets/ants/"
const SIZE := {"normal_ant": Vector2(64, 44), "flying_ant": Vector2(76, 56), "warrior_ant": Vector2(124, 60), "shellback": Vector2(68, 34), "swarmer": Vector2(32, 26)}
const LOOPS := ["drop_loop", "fly", "idle", "jump_down", "jump_up", "walk"]
## animation, sheet, first frame, milliseconds of each frame
const ANIMS := {
	"flying_ant": [
		["attack", "attack", 0, [45, 45, 45, 45, 45, 35, 35, 45, 45, 50, 50, 50]],
		["drop_start", "drop", 0, [50, 60]],
		["drop_loop", "drop", 2, [60, 60, 60, 60]],
		["fly", "fly", 0, [45, 45, 45, 45, 45, 45]],
		["land", "land", 0, [50, 55, 60, 80, 400]],
		["slash", "slash", 0, [35, 45, 45, 50, 50]],
	],
	"normal_ant": [
		["attack", "attack", 0, [80, 150, 45, 50, 110, 80, 80]],
		["death", "death", 0, [60, 60, 55, 55, 55, 60, 50, 55, 55, 55, 55, 90, 90, 200, 45, 400]],
		["idle", "idle", 0, [1000, 45, 45, 45, 1300, 45, 45, 45, 850, 50, 55, 55, 55, 420, 1500, 45, 45, 1050, 55, 520, 45, 50, 700, 45, 45]],
		["jump_start", "jump", 0, [60, 90, 50]],
		["jump_up", "jump", 3, [70, 70]],
		["jump_top", "jump", 5, [90]],
		["jump_down", "jump", 6, [70, 70]],
		["jump_land", "jump", 8, [60, 70, 60]],
		["leap", "leap", 0, [80, 90, 150, 45, 60, 130, 80, 80]],
		["walk", "walk", 0, [40, 40, 40, 40, 40, 40, 40, 40]],
	],
	"shellback": [
		["attack", "attack", 0, [110, 110, 260, 55, 60, 150, 120, 120]],
		["death", "death", 0, [60, 90, 80, 90, 80, 200, 60, 50, 50, 50, 60, 50, 50, 240, 45, 400]],
		["idle", "idle", 0, [1250, 56, 56, 56, 1625, 56, 56, 56, 1062, 62, 68, 68, 68, 525, 1875, 56, 56, 1312, 68, 650, 56, 62, 875, 56, 56]],
		["walk", "walk", 0, [80, 80, 80, 80, 80, 80, 80, 80]],
	],
	"swarmer": [
		["attack", "attack", 0, [80, 110, 45, 50, 90, 80, 70]],
		["death", "death", 0, [50, 50, 50, 50, 50, 45, 50, 50, 50, 70, 160, 45, 400]],
		["idle", "idle", 0, [850, 45, 45, 1200, 45, 45, 45, 950, 55, 55, 55, 380, 1350, 50, 500, 45, 700, 45, 45]],
		["walk", "walk", 0, [26, 26, 26, 26, 26, 26]],
	],
	"warrior_ant": [
		["attack", "attack", 0, [90, 90, 170, 45, 50, 110, 90, 90]],
		["death", "death", 0, [60, 90, 80, 90, 80, 200, 60, 50, 50, 50, 60, 50, 50, 240, 45, 400]],
		["idle", "idle", 0, [1000, 45, 45, 45, 1300, 45, 45, 45, 850, 50, 55, 55, 55, 420, 1500, 45, 45, 1050, 55, 520, 45, 50, 700, 45, 45]],
		["jump_start", "jump", 0, [60, 90, 50]],
		["jump_up", "jump", 3, [70, 70]],
		["jump_top", "jump", 5, [90]],
		["jump_down", "jump", 6, [70, 70]],
		["jump_land", "jump", 8, [60, 70, 60]],
		["stab", "stab", 0, [70, 80, 90, 45, 45, 45, 45, 50, 80, 70, 75, 70]],
		["slash", "slash", 0, [35, 45, 45, 50, 50]],
		["walk", "walk", 0, [52, 52, 52, 52, 52, 52, 52, 52]],
	],
}

static var _made := {}


static func frames(ant: String) -> SpriteFrames:
	if _made.has(ant):
		return _made[ant]
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	var size: Vector2 = SIZE[ant]
	for a: Array in ANIMS[ant]:
		var tex: Texture2D = load(DIR + ant + "_" + a[1] + ".png")
		sf.add_animation(a[0])
		sf.set_animation_speed(a[0], 20.0)
		sf.set_animation_loop(a[0], a[0] in LOOPS)
		for i in a[3].size():
			var t := AtlasTexture.new()
			t.atlas = tex
			t.region = Rect2(Vector2((a[2] + i) * size.x, 0.0), size)
			t.filter_clip = true
			sf.add_frame(a[0], t, a[3][i] / 50.0)
	_made[ant] = sf
	return sf


static func setup(sprite: AnimatedSprite2D, ant: String) -> void:
	sprite.sprite_frames = frames(ant)
	sprite.centered = true
	sprite.offset = Vector2(0.0, -SIZE[ant].y / 2.0)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
