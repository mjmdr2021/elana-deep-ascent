class_name ElementArt
extends RefCounted
## Pictures and times of Elana's elemental attacks.
##   ElementArt.setup($AnimatedSprite2D, "fireball")          a sprite that stays
##   ElementArt.once(get_parent(), global_position, "fireball_hit")   plays one time and removes itself
## Everything flies or looks to the RIGHT.

const DIR := "res://assets/elemental_attacks/"
## frames, frame size, milliseconds per frame, repeats, offset (so that the node sits on the right spot of the picture)
const ART := {
	"fireball": [6, Vector2(38, 12), 45, true, Vector2(-14, 0)],
	"fireball_trail": [5, Vector2(12, 12), 70, false, Vector2(0, 0)],
	"fireball_hit": [11, Vector2(48, 48), 65, false, Vector2(0, -2)],
	"fire_blast": [14, Vector2(120, 80), 65, false, Vector2(0, -40)],
	"small_explosion": [11, Vector2(72, 48), 65, false, Vector2(0, -24)],
	"frost_orb": [10, Vector2(45, 45), 80, true, Vector2(0, 0)],
	"frost_trail_a": [9, Vector2(22, 22), 90, false, Vector2(0, 0)],
	"frost_trail_b": [9, Vector2(22, 22), 90, false, Vector2(0, 0)],
	"ice_wall": [16, Vector2(40, 48), 90, true, Vector2(0, -24)],
	"ice_wall_form": [10, Vector2(40, 48), 45, false, Vector2(0, -24)],
	"elec_bolt": [4, Vector2(24, 16), 50, true, Vector2(0, 0)],
	"enemy_shot": [4, Vector2(24, 10), 60, true, Vector2(-7, 0)],
}

static var _made := {}


static func frames(id: String) -> SpriteFrames:
	if _made.has(id):
		return _made[id]
	var a: Array = ART[id]
	var tex: Texture2D = load(DIR + id + ".png")
	var sf := SpriteFrames.new()
	sf.set_animation_speed("default", 1000.0 / a[2])
	sf.set_animation_loop("default", a[3])
	for i in a[0]:
		var t := AtlasTexture.new()
		t.atlas = tex
		t.region = Rect2(Vector2(i * a[1].x, 0.0), a[1])
		t.filter_clip = true
		sf.add_frame("default", t)
	_made[id] = sf
	return sf


static func setup(sprite: AnimatedSprite2D, id: String) -> void:
	sprite.sprite_frames = frames(id)
	sprite.offset = ART[id][4]
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.play("default")


static func once(parent: Node, at: Vector2, id: String, z := 0) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	setup(s, id)
	s.z_index = z
	parent.add_child(s)
	s.global_position = at.round()
	s.animation_finished.connect(s.queue_free)
	return s
