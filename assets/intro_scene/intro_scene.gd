class_name IntroScene
extends Node
# The story scenes at the start: every line, and what Elana, Glint and the Stone Being do with it.
# The game gives its own dialogue box, flash and abilities. See README.md.
#   await intro.run(IntroScene.WALL_AND_GLINT)

signal grant(what: String)           # "power", "weapon" or "air_dash": give it to the player now

# ["do", act]                = plays and waits until it is over
# ["say", who, text, act]    = shows the line. The act, if there is one, starts with it
# ["grant", what]
const WALL_AND_GLINT := [
	["do", "touch_wall"],
	["say", "Elana", "Where am I?"],
	["say", "Elana", "It's rock all around..."],
	["do", "glint_sneaks_in"],
	["do", "meet_eyes"],
	["say", "Elana", "AAAH!", "both_shocked"],
	["do", "glint_gets_scared"],
	["say", "Elana", "Oh... you're more scared than I am."],
	["do", "kneel_down"],
	["say", "Elana", "Hey, it's okay. I won't hurt you.", "hold_out_hand"],
	["do", "glint_sniffs"],
	["say", "Elana", "See? I'm not scary.", "smile"],
	["say", "Elana", "Are you lost too?", "glint_nods"],
	["do", "pet_glint"],
	["say", "Elana", "You're so soft... and you glow."],
	["say", "Elana", "I'll call you Glint."],
	["say", "Elana", "You like it? Okay, Glint. Let's find a way out.", "happy_loop"],
]
const STONE_BEING := [
	["say", "Stone Being", "Human..."],
	["say", "Elana", "What was that?", "look_around"],
	["say", "Elana", "Glint, was that you?", "glint_shakes_head"],
	["do", "touch_stone"],
	["say", "Elana", "Just a weird rock..."],
	["say", "Stone Being", "Did you come from the surface?", "stone_wakes"],
	["say", "Elana", "THE ROCK IS TALKING!", "stone_shock"],
	["say", "Stone Being", "I need your help. For this corruption to end.", "calm_down"],
	["say", "Elana", "What? Why me? Can't you do it yourself?", "doubt"],
	["do", "long_pause"],
	["say", "Stone Being", "...I can't. I've been affected by the corruption in this world."],
	["say", "Stone Being", "Bring me the Corruption Core. It is found in the deepest depths of this world."],
	["say", "Elana", "I can't even find my way out!", "arms_out"],
	["say", "Stone Being", "The way out is down there too. Past the core.", "stand"],
	["say", "Stone Being", "And if you leave it be, the corruption will reach the surface. Eventually, the whole world."],
	["say", "Stone Being", "It spreads from seeds. Destroy them wherever you find them."],
	["say", "Stone Being", "If it takes too much of this place, nothing can stop it."],
	["say", "Elana", "But how can I even do that? I'm just a girl.", "sad"],
	["say", "Stone Being", "Do not worry, human. I will share some of my power with you.", "stand"],
	["say", "Stone Being", "And with your little companion.", "glint_tilts"],
	["do", "power_starts"],
	["say", "Elana", "Wait, what's happening?!"],
	["do", "power_bursts"],
	["grant", "power"],
	["say", "Elana", "I can feel it... in my hands.", "feel_the_power"],
	["say", "Stone Being", "You now carry a spark of my power. It will grow as you do.", "stand"],
	["say", "Stone Being", "Your companion can now become your weapon.", "glint_becomes_sword"],
	["grant", "weapon"],
	["say", "Elana", "Weapon? Are there monsters?", "startled"],
	["say", "Stone Being", "The corruption has spread to the dwellers of this world. You may need to defeat them to get to the core."],
	["say", "Stone Being", "I also grant you the ability to air dash. It will be handy on your journey."],
	["grant", "air_dash"],
	["say", "Elana", "Thanks? I guess?", "look_at_hands"],
	["say", "Stone Being", "The fate of the world is in your hands now.", "stand"],
	["say", "Elana", "I guess I have no choice.", "turn_to_glint"],
	["say", "Elana", "Let's do this, Glint! Let's save the world!", "fist_up"],
]
const DEEP_HOLE := [
	["do", "peek"],
	["say", "Stone Being", "That hole leads straight to the core. But strong corrupted creatures block the way."],
	["say", "Stone Being", "Find another route, and strengthen yourself. You are still weak."],
	["say", "Elana", "So if I jumped in there... I'll surely die?", "peek"],
	["say", "Stone Being", "Definitely."],
	["say", "Elana", "Okay then. I don't want to die...", "back_away"],
]

const BODY := 7.5                    # she stands this far left of the middle of her frame, looking right
const GLINT_HOME := Vector2(-30, -12)   # his place behind her, from the middle of her body

@export var elana: Node2D
@export var sprite: AnimatedSprite2D
@export var glint: Node2D            # the node with glint_sprite.gd
@export var stone: Sprite2D          # only for STONE_BEING and DEEP_HOLE
@export var idle_anim := &"idle"
@export var walk_anim := &"walk"
@export var pixel_size := 1.0        # size of one art pixel in the world
@export var wall_side := -1          # the wall of the first scene: -1 = left

var say: Callable                    # func(who: String, text: String): shows the line, returns when the player goes on
var flash: Callable                  # func(): the white flash of the whole screen
var turn: Callable                   # func(dir: int): lets Elana look left (-1) or right (1). Empty = only flip_h

var dir := 1                         # the way she looks
var running := false
var _busy := 0
var _hold := false
var _spot := GLINT_HOME              # Glint, from the middle of her body, in art pixels. x is mirrored with _side
var _side := 1                       # where the scene plays: 1 = the thing she looks at is on her right
var _shake := 0.0
var _t := 0.0
var _feet := 11.0
var _face: StoneFace
var _awake := false
var _power: StoryPower
var _base := 0.0
var _textures := {}

func _ready() -> void:
	process_priority = 50                # after the script that moves Glint
	_add_poses()

func run(scene: Array) -> void:
	running = true
	if scene == DEEP_HOLE:
		_awake = true                    # she has met him already
	_hold = true
	_base = sprite.position.y
	dir = -1 if sprite.flip_h else 1
	_side = dir
	_spot = (glint.global_position - body()) / pixel_size * Vector2(_side, 1)
	if stone:
		if scene == STONE_BEING:
			_side = 1 if stone.global_position.x > body().x else -1
			_spot = (glint.global_position - body()) / pixel_size * Vector2(_side, 1)
		if _face == null:
			_face = StoneFace.on(stone)
		_face.eyes = StoneFace.LIT if _awake else StoneFace.OFF
	if scene == WALL_AND_GLINT:
		_side = -wall_side
		_spot = Vector2(125, -10)
		glint.visible = false
	elif scene == STONE_BEING:
		_look(_side)
		_glint(GLINT_HOME, 0.5)
	for step in scene:
		while _busy > 0:
			await get_tree().process_frame
		match step[0]:
			"do":
				await _act(step[1])
			"grant":
				grant.emit(step[1])
			"say":
				if _face and _awake:
					_face.eyes = StoneFace.TALK if step[1] == "Stone Being" else StoneFace.LIT
				if step.size() > 3:
					_act(step[3])
				await say.call(step[1], step[2])
	while _busy > 0:
		await get_tree().process_frame
	_end()

func _act(act: String) -> void:
	_busy += 1
	await call(act)
	_busy -= 1

func _end() -> void:
	if _face:
		_face.eyes = StoneFace.LIT
	_stand()
	_glint_face("")
	_shake = 0.0
	_hold = false
	running = false

func _process(delta: float) -> void:
	_t += delta
	if not _hold or _power != null:
		return
	var p: Vector2 = body() + _spot * Vector2(_side, 1) * pixel_size
	if _shake > 0.0:
		p.x += (pixel_size if fmod(_t, 0.16) < 0.08 else 0.0) * _shake
	glint.global_position = p

# ---------- small helpers

# The middle of her body in the world.
func body() -> Vector2:
	return sprite.to_global(sprite.offset + Vector2(-BODY * (-1.0 if sprite.flip_h else 1.0), 0.0))

func _add_poses() -> void:
	var frames := sprite.sprite_frames
	var folder: String = get_script().resource_path.get_base_dir() + "/elana/"
	for pose in ["wall_touch", "shocked", "kneel", "kneel_hand_out", "kneel_smile", "kneel_pet", "listen", "touch_stone", "look_closer", "palms", "arms_out", "floating", "look_down", "fist_up", "peek"]:
		var anim := StringName("story_" + pose)
		if frames.has_animation(anim):
			continue
		var sheet: Texture2D = load(folder + "elana_story_%s.png" % pose)
		frames.add_animation(anim)
		frames.set_animation_speed(anim, 3.7 if pose == "kneel_pet" else 2.3)
		frames.set_animation_loop(anim, true)
		for i in sheet.get_width() / 46:
			var a := AtlasTexture.new()
			a.atlas = sheet
			a.region = Rect2(46 * i, 0, 46, 27)
			frames.add_frame(anim, a)

func _pose(pose: String) -> void:
	sprite.play("story_" + pose)

func _stand() -> void:
	sprite.play(idle_anim)

func _look(to: int) -> void:
	dir = to
	if turn.is_valid():
		turn.call(to)
	else:
		sprite.flip_h = to < 0

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout

# "" = his own animations again
func _glint_face(look: String) -> void:
	glint.set_process(look == "")
	if look == "":
		glint.call("play", "breathe")
		return
	if not _textures.has(look):
		_textures[look] = load(get_script().resource_path.get_base_dir() + "/glint/glint_%s.png" % look)
	glint.set("frame", 0)
	glint.set("hframes", 1)
	glint.set("texture", _textures[look])
	glint.set("offset", Vector2(0, 1))

func _glint_idle(anim: String) -> void:
	_glint_face("")
	glint.call("play", anim)

func _glint_looks(to: int) -> void:
	glint.set("flip_h", to < 0)

func _glint(to: Vector2, seconds: float) -> void:
	var w := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	w.tween_property(self, "_spot", to, seconds)
	await w.finished

func _walk_to(x: float) -> void:
	var way := x - body().x
	if absf(way) < pixel_size:
		return
	_look(1 if way > 0.0 else -1)
	sprite.play(walk_anim)
	var w := create_tween()
	w.tween_property(elana, "global_position:x", elana.global_position.x + (x - body().x), absf(way) / pixel_size / 36.0)
	await w.finished
	_stand()

# A jump back. Glint stays where he is on the screen, his own move is glint_by.
func _hop(back: float, up: float, glint_to: Vector2) -> void:
	var from := elana.global_position.x
	var spot := _spot
	var w := create_tween()
	w.tween_method(func(u: float):
		elana.global_position.x = from + back * u * pixel_size
		sprite.position.y = _base - roundf(up * sin(u * PI)) * absf(sprite.scale.y)
		_spot = spot.lerp(glint_to, u) + Vector2(0, -4.0 * sin(u * PI)), 0.0, 1.0, 0.45)
	await w.finished
	sprite.position.y = _base

# ---------- scene 1 and 2: the wall, meeting Glint

func touch_wall() -> void:
	_look(wall_side)
	_pose("wall_touch")
	await _wait(0.8)

func glint_sneaks_in() -> void:
	glint.visible = true
	_glint_face("")
	_glint_looks(wall_side)
	glint.modulate.a = 0.0
	create_tween().tween_property(glint, "modulate:a", 1.0, 0.5)
	await _glint(Vector2(27, -10), 2.0)

func meet_eyes() -> void:
	_look(-wall_side)
	_stand()
	await _wait(0.4)

func both_shocked() -> void:
	_pose("shocked")
	_glint_face("shocked")
	await _hop(0.0, 7.0, Vector2(39, -10))
	_shake = 1.0
	await _wait(0.7)
	_shake = 0.0

func glint_gets_scared() -> void:
	_stand()
	await _glint(Vector2(46, 1), 0.5)
	_glint_face("scared")
	_shake = 1.0

func kneel_down() -> void:
	var x := body().x
	var spot := _spot
	var w := create_tween()
	sprite.play(walk_anim)
	var from := elana.global_position.x
	w.tween_method(func(u: float):
		elana.global_position.x = from + 17.0 * _side * u * pixel_size
		_spot.x = spot.x - (body().x - x) * _side / pixel_size, 0.0, 1.0, 0.65)
	await w.finished
	_pose("kneel")
	await _wait(0.3)

func hold_out_hand() -> void:
	_pose("kneel_hand_out")

func glint_sniffs() -> void:
	_pose("kneel_hand_out")
	await _glint(Vector2(21, 1), 0.9)
	_shake = 0.0
	_glint_face("")
	for i in 2:
		await _glint(Vector2(20, 0), 0.12)
		await _glint(Vector2(21, 1), 0.18)

func smile() -> void:
	_pose("kneel_smile")

func glint_nods() -> void:
	_pose("kneel_hand_out")
	await _wait(0.4)
	for i in 2:
		await _glint(Vector2(21, 3), 0.14)
		await _glint(Vector2(21, 0), 0.16)

func pet_glint() -> void:
	_glint_face("sleep")
	_pose("kneel_pet")
	await _glint(Vector2(15, 3), 0.3)

func happy_loop() -> void:
	_stand()
	_glint_idle("breathe")
	var w := create_tween()
	w.tween_method(func(a: float): _spot = Vector2(15.0 + 12.0 * sin(a), -12.0 + 9.0 * cos(a) - 2.0), 0.0, TAU, 1.5)
	await w.finished

# ---------- scene 3: the Stone Being

func look_around() -> void:
	_look(-_side)
	await _wait(0.7)
	_look(_side)
	await _wait(0.6)
	_pose("listen")
	await _wait(0.8)

func glint_shakes_head() -> void:
	_stand()
	_look(-_side)
	_glint_looks(_side)
	await _wait(0.5)
	await _shake_head()

func _shake_head() -> void:
	_glint_face("")
	for i in 6:
		_glint_looks(-_side if i % 2 == 0 else _side)
		await _wait(0.16)
	_glint_looks(_side)

func touch_stone() -> void:
	var half := stone.get_rect().size.x * 0.5 * absf(stone.global_scale.x)
	await _walk_to(stone.global_position.x - _side * (half + 9.0 * pixel_size))
	_look(_side)
	_pose("look_closer")
	_glint_idle("tilt")
	await _wait(0.7)
	_pose("touch_stone")

func stone_wakes() -> void:
	_awake = true
	_face.eyes = StoneFace.LIT
	await _wait(0.5)
	_face.eyes = StoneFace.TALK

func stone_shock() -> void:
	_pose("shocked")
	_glint_face("shocked")
	await _hop(-36.0 * _side, 12.0, Vector2(-26, -12))
	_shake = 1.0
	await _wait(1.0)
	_shake = 0.0

func calm_down() -> void:
	_stand()
	_glint_face("scared")
	await _wait(1.2)
	_glint_face("")

func stand() -> void:
	_look(_side)
	_stand()

func doubt() -> void:
	await _wait(0.5)
	_pose("palms")

func long_pause() -> void:
	_stand()
	_face.eyes = StoneFace.OFF
	await _wait(1.6)
	_face.eyes = StoneFace.LIT

func arms_out() -> void:
	_pose("arms_out")

func sad() -> void:
	await _wait(0.8)
	_pose("look_down")
	await _glint(Vector2(-20, -10), 0.5)
	for i in 2:
		await _glint(Vector2(-17, -10), 0.14)
		await _glint(Vector2(-20, -10), 0.2)

func glint_tilts() -> void:
	_glint(GLINT_HOME, 0.4)
	await _wait(0.5)
	_glint_idle("tilt")

# ---------- scene 4: the power

func power_starts() -> void:
	_stand()
	_look(_side)
	await _glint(GLINT_HOME, 0.2)
	_face.eyes = StoneFace.TALK
	var w := create_tween()
	w.tween_property(_face, "cracks", 1.0, 0.9)
	await w.finished
	_power = StoryPower.start(elana, sprite, glint, _face, body(), body().y + _feet * pixel_size, pixel_size)
	await _wait(0.45)
	_pose("shocked")
	_glint_face("shocked")
	await _wait(1.2)
	_pose("floating")
	_glint_face("")

func power_bursts() -> void:
	while _power.power() < 1.0:              # also when the player clicks fast
		await get_tree().process_frame
	await _wait(0.5)
	if flash.is_valid():
		flash.call()
	_face.eyes = StoneFace.LIT
	_power.burst()
	await _power.finished
	_power = null
	_stand()

# the power crackles in her hands for a moment
func feel_the_power() -> void:
	_pose("palms")
	var sparks := Node2D.new()
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	sparks.material = glow
	elana.get_parent().add_child(sparks)
	sparks.global_position = body() + Vector2(6.5 * dir, -3.0) * pixel_size
	sparks.global_scale = Vector2.ONE * pixel_size
	sparks.z_index = elana.z_index + 1
	sparks.draw.connect(func():
		for hand in 2:
			var p := Vector2(hand * 2 * dir, 0)
			for i in 7:
				p += Vector2(randi_range(-1, 1), -randi_range(0, 2))
				sparks.draw_rect(Rect2(p, Vector2.ONE), Color("fffdf0") if i < 2 else (Color("ffeb94") if i < 4 else Color("ffcb3d"))))
	for i in 11:
		sparks.queue_redraw()
		await _wait(0.16)
	sparks.queue_free()

func look_at_hands() -> void:
	_pose("palms")

# ---------- scene 5: the gifts

func glint_becomes_sword() -> void:
	await _wait(0.6)
	_look(-_side)
	_stand()
	await _blink()
	_glint_face("sword")
	await _wait(1.1)
	await _blink()
	_glint_face("shocked")
	await _wait(0.7)
	_glint_face("")

func _blink() -> void:
	var was: Color = glint.self_modulate
	glint.self_modulate = Color(8, 8, 8)
	await _wait(0.18)
	glint.self_modulate = was

func startled() -> void:
	_look(_side)
	_pose("shocked")
	await _wait(0.8)
	_stand()

func turn_to_glint() -> void:
	_stand()
	_look(-_side)
	await _wait(0.9)
	_face.eyes = StoneFace.PINK              # she does not see it
	await _wait(0.9)
	_face.eyes = StoneFace.LIT

func fist_up() -> void:
	_look(_side)
	_pose("fist_up")
	var w := create_tween()
	w.tween_method(func(a: float):
		_spot = GLINT_HOME + Vector2(21.0 * (1.0 - cos(a * 0.5)), -18.0 * absf(sin(a * 0.5)))
		sprite.position.y = _base - roundf(3.0 * maxf(0.0, sin(a * 1.5))) * absf(sprite.scale.y), 0.0, TAU * 2.0, 2.8)
	await w.finished
	sprite.position.y = _base

# ---------- scene 6: the deep hole

func peek() -> void:
	_pose("peek")
	await _wait(0.5)

func back_away() -> void:
	var w := create_tween()
	_stand()
	w.tween_property(elana, "global_position:x", elana.global_position.x - 10.0 * dir * pixel_size, 0.5)
	await w.finished
	await _shake_head()
