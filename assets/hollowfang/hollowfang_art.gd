class_name HollowfangArt
extends Node2D
# All of Hollowfang's looks in one node. It holds one picture per attack and shows only the one that is used.
# The game's hollowfang.gd stays the boss: it decides what happens when, and calls the functions here.
#
# Place: the picture's left edge is x = 0, the floor is y = 224, his chest ends at x = 390. He looks to the right.
# To make him look to the left, set scale.x = -1 on this node.

const DIR := "res://assets/hollowfang/"
const FLOOR := 224.0

@export var player: Node2D
@export var shake: CameraShake           # leave empty if the game has its own camera shake
@export var stalactites: Stalactites     # leave empty if the game drops its own
@export var ceiling_height := 210.0      # from the floor to the ceiling, for the small stones that fall when he roars

var fx: BossFx
var slam: HollowfangSlamArt              # BA
var thrust: HollowfangThrustArt          # CA
var tail_slam: HollowfangTailSlamArt     # CD
var spit: HollowfangSpitArt              # Spit Volley
var eject: HollowfangEjectArt            # Eject Spikes
var tail: Sprite2D
var far_tail: HollowfangFarTailArt       # Tail Strike (TS)
var entrance: HollowfangEntranceArt      # sleep / wake / landed sequence
var idle: HollowfangIdleArt              # breathes, tail sways, blinks — shown whenever he does nothing
var death: HollowfangDeathArt            # die() / lie_dead() — see assets/glow_decor_bone_floor_hollowfang_death/README.md part 3

var _body: Sprite2D                      # the body picture that shows now

func _ready() -> void:
	fx = BossFx.new()
	fx.z_index = 3
	fx.ceiling = ceiling_height
	add_child(fx)
	slam = _add(HollowfangSlamArt.new(), "hollowfang_slam.png", 0)
	thrust = _add(HollowfangThrustArt.new(), "hollowfang_thrust.png", 0)
	spit = _add(HollowfangSpitArt.new(), "hollowfang_spit.png", 0)
	eject = _add(HollowfangEjectArt.new(), "hollowfang_spikes.png", 0)
	idle = _add(HollowfangIdleArt.new(), "hollowfang_idle.png", 0)
	tail_slam = _add(HollowfangTailSlamArt.new(), "hollowfang_tail_slam.png", 1)
	tail = _add(Sprite2D.new(), "hollowfang_tail.png", 1)
	tail.centered = false
	tail.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	thrust.tail = tail
	far_tail = _add(HollowfangFarTailArt.new(), "hollowfang_far_tail.png", 1)
	entrance = _add(HollowfangEntranceArt.new(), "hollowfang_entrance.png", 1)
	death = _add(HollowfangDeathArt.new(), "hollowfang_death.png", 0)
	death.fx = fx
	death.shake = shake
	death.visible = false
	for s in [far_tail, entrance]:
		s.fx = fx
		s.shake = shake
		s.visible = false
		s.finished.connect(rest)
	tail_slam.player = player
	tail_slam.stalactites = stalactites
	for s in [slam, thrust, spit, eject, tail_slam]:
		s.fx = fx
		s.shake = shake
	slam.finished.connect(rest)
	thrust.finished.connect(rest)
	tail_slam.finished.connect(rest)
	spit.closed.connect(rest)
	eject.uncurled.connect(rest)
	rest()

func _add(s: Sprite2D, picture: String, z: int) -> Sprite2D:
	s.texture = load(DIR + picture)
	s.z_index = z
	add_child(s)
	return s

# --- the attacks ---

func rest() -> void:                     # the still pose
	_use(idle)

func head_slam() -> void:                # listen to slam.roar_started, slam.hit_ground ...
	_use(slam)
	slam.attack()

func thrusts() -> void:                  # listen to thrust.thrust(number), thrust.bite(number) ...
	_use(thrust)
	thrust.attack()

func tail_slams(times := 3) -> void:     # listen to tail_slam.slam_started(number), hit_ground(number), slam_ended(number)
	_use(slam)
	tail.visible = false
	tail_slam.visible = true
	tail_slam.slams = times
	tail_slam.attack()

func spit_open() -> void:
	_use(spit)
	spit.open()

func eject_curl() -> void:
	_use(eject)
	eject.curl()

func far_tail_strike() -> void:
	_use(slam)
	tail.visible = false
	far_tail.visible = true
	far_tail.attack()

# He sleeps until landed() or wake() is called on the entrance node directly.
func sleep() -> void:
	_use(slam)
	slam.visible = false
	tail.visible = false                 # it is in the entrance pictures
	entrance.visible = true
	entrance.sleep()

# Stops everything at once, for example when he dies or changes phase
func cancel() -> void:
	for s in [slam, thrust, tail_slam, spit, eject, far_tail, entrance]:
		s.cancel()
	rest()

func die() -> void:
	_show_death()
	death.die()

func lie_dead() -> void:                 # she comes back to the room later
	_show_death()
	death.lie_dead()

func _show_death() -> void:
	cancel()
	for s in get_children():             # every other picture of him, the tail too
		if s is Sprite2D:
			s.visible = s == death

func _use(s: Sprite2D) -> void:
	for b in [slam, thrust, spit, eject, idle]:
		if b != s and b.visible:
			b.cancel()
		b.visible = b == s
	tail_slam.visible = false
	far_tail.visible = false
	entrance.visible = false
	tail.visible = s != idle             # the idle has its own tail
	_body = s

# --- for the hitboxes ---

# The middle of his head right now, in the world. Move the game's head node here every frame
func head_place() -> Vector2:
	var h := _head()
	return _body.to_global(Vector2(h.x, h.y))

# How much his head is turned right now, in radians. 0 = rest pose
func head_angle() -> float:
	return deg_to_rad(_head().z) * signf(global_scale.y) * signf(global_transform.determinant())

func _head() -> Vector3:
	if _body == idle:
		return HollowfangHeadPlaces.IDLE[idle.frame]
	if _body == thrust:
		return HollowfangHeadPlaces.THRUST[thrust.frame]
	if _body == spit:
		return HollowfangHeadPlaces.SPIT[spit.frame]
	if _body == eject:
		return HollowfangHeadPlaces.EJECT[eject.frame]
	return HollowfangHeadPlaces.SLAM[slam.frame]

func _process(_delta: float) -> void:
	fx.ground = to_global(Vector2(0, FLOOR)).y
	fx.pixel_size = absf(global_scale.y)
