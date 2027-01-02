extends Area2D

const ELEMENT_COLORS = {
	"fire": Color(1.0, 0.4, 0.1),
	"frost": Color(0.3, 0.7, 1.0),
	"elec": Color(1.0, 0.95, 0.2),
}
const FROST_MAX_DISTANCE = 100.0
const FROST_TICK_INTERVAL = 0.2

var aim_direction: Vector2 = Vector2.RIGHT
var speed: float = 350.0
var lifetime: float = 3.0
var damage: int = 10
var element: String = "fire"
# Only ever fired by elana.gd (_spawn_elemental_proj()) — set there. Passed
# through to on_elemental_hit() so a kill from this counts as Elana's own
# for XP purposes (see hit_handler.gd's _die()).
var source: Node = null
var _distance_traveled: float = 0.0
var _frost_targets: Dictionary = {}  # enemy -> time since last hit
var _frost_sprite: AnimatedSprite2D = null
var _frost_light: PointLight2D = null
const FROST_GLOW_ENERGY: float = 0.6

const TRAIL_SPAWN_INTERVAL: float = 0.05
var _trail_spawn_timer: float = 0.0
# "moved 1 px up, down or not at all by turns" (assets/elemental_attacks/README.md)
const FIRE_TRAIL_OFFSETS: Array[float] = [1.0, -1.0, 0.0]
var _fire_trail_index: int = 0

const FROST_TRAIL_INTERVAL: float = 0.075
const FROST_TRAIL_BEHIND: float = 4.0
# "-2, 2, 0, 3, -3 px in this order" (assets/elemental_attacks/README.md)
const FROST_TRAIL_OFFSETS: Array[float] = [-2.0, 2.0, 0.0, 3.0, -3.0]
var _frost_trail_timer: float = 0.0
var _frost_trail_index: int = 0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 5  # 1 = terrain, 4 = enemy Hurtbox layer

	var circle = CircleShape2D.new()
	var shape = CollisionShape2D.new()

	if element == "frost":
		speed = 90.0
		circle.radius = 9.0
		_add_frost_sprite()
	elif element == "fire":
		circle.radius = 6.0
		_add_fire_sprite()
	elif element == "elec":
		circle.radius = 6.0
		_add_elec_sprite()
	else:
		circle.radius = 6.0
		_add_colorrect_visual(Vector2(10, 10), Vector2(-5, -5))

	shape.shape = circle
	add_child(shape)

	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

func _add_colorrect_visual(size: Vector2, pos: Vector2) -> void:
	var visual = ColorRect.new()
	visual.size = size
	visual.position = pos
	visual.color = ELEMENT_COLORS.get(element, Color.WHITE)
	add_child(visual)

# Red hot core fading out to bright yellow at the edge — shared by the main
# fireball glow and each trail afterimage's own fading glow.
const FIRE_GLOW_INNER: Color = Color(1.0, 0.15, 0.05)
const FIRE_GLOW_OUTER: Color = Color(1.0, 0.9, 0.2)

# Bright-core/fading-edge gradient texture, same idea as the enemy eye
# glows, but the actual hue is baked into the gradient itself (inner_color
# at the hot core, outer_color as it fades out) instead of a single flat
# tint, so a glow can shift color from center to edge. width/height control
# how wide vs. how narrow/elongated it reads.
func _build_glow_texture(inner_color: Color, outer_color: Color, tex_width: int, tex_height: int) -> GradientTexture2D:
	var gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0, 0.35, 1])
	gradient.colors = PackedColorArray([
		Color(inner_color.r * 3, inner_color.g * 3, inner_color.b * 3, 1),
		Color(outer_color.r, outer_color.g, outer_color.b, 0.6),
		Color(outer_color.r, outer_color.g, outer_color.b, 0),
	])
	var tex = GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1, 0.5)
	tex.width = tex_width
	tex.height = tex_height
	return tex

# elongated stretches/narrows the texture into a tight line instead of a
# circle (rotated with the caller) — used for the electric bolt.
func _add_glow(inner_color: Color, outer_color: Color, energy: float, glow_scale: float,
		elongated: bool = false, angle: float = 0.0, tex_width: int = 256, tex_height: int = 48) -> PointLight2D:
	var tex = _build_glow_texture(inner_color, outer_color,
		tex_width if elongated else 128, tex_height if elongated else 128)
	var light = PointLight2D.new()
	light.texture = tex
	light.color = Color.WHITE
	light.energy = energy
	light.texture_scale = glow_scale
	light.rotation = angle
	add_child(light)
	return light

func _add_fire_sprite() -> void:
	var sprite = AnimatedSprite2D.new()
	ElementArt.setup(sprite, "fireball")
	sprite.rotation = aim_direction.angle()
	add_child(sprite)

	# assets/elemental_attacks/README.md step 6: fire lights are e45c18.
	_add_glow(FIRE_GLOW_INNER, FIRE_GLOW_OUTER, 1.3, 0.5).color = Color("e45c18")

# Dead path — elec never actually reaches _spawn_elemental_proj() (see
# elana.gd's _cast_elemental(), which branches to _cast_elec_bolt() and
# returns before getting here). Kept consistent with the new art anyway
# rather than left pointing at deleted picture files.
func _add_elec_sprite() -> void:
	var sprite = AnimatedSprite2D.new()
	ElementArt.setup(sprite, "elec_bolt")
	sprite.rotation = aim_direction.angle()
	add_child(sprite)

	# Linear, not radial — stretched to follow the bolt's own direction
	# instead of glowing as a circular blob around it. Much higher energy,
	# and a shorter texture height keeps it a tight line instead of spreading
	# into a wide oval. assets/elemental_attacks/README.md step 6: elec lights
	# are ffd93c.
	_add_glow(Color(1.0, 1.0, 0.6), Color(1.0, 0.9, 0.2), 4.5, 0.9, true, aim_direction.angle(), 220, 40).color = Color("ffd93c")

func _add_frost_sprite() -> void:
	var sprite = AnimatedSprite2D.new()
	ElementArt.setup(sprite, "frost_orb")
	add_child(sprite)
	_frost_sprite = sprite

	# Light from the upper-left is baked into the picture, so unlike fire's
	# the sprite above never rotates — and the glow stays at one flat
	# brightness instead of pulsing (assets/elemental_attacks/README.md:
	# "the fog already moves"). Step 6: frost lights are 6fb4ee.
	_frost_light = _add_glow(Color(0.5, 0.85, 1.0), Color(0.5, 0.85, 1.0), FROST_GLOW_ENERGY, 0.6)
	_frost_light.color = Color("6fb4ee")

func _on_body_entered(body) -> void:
	# Ignore enemy bodies — damage only comes through the Hurtbox
	# area_entered path below. This normally never matters (every other
	# enemy's collision_layer is enemy-only, layer 2, which isn't in this
	# projectile's mask at all) but Hollowfang's body also sits on the
	# terrain layer (so Elana can't walk through it), which put it in this
	# mask too — without this check, the bolt was hitting the boss's solid
	# body and queue_free()ing here with zero damage dealt, before it could
	# ever reach the Hurtbox.
	if body.is_in_group("enemies"):
		return
	_spawn_impact_glow()
	queue_free()

func _on_area_entered(area) -> void:
	if area.name != "Hurtbox":
		return
	var enemy = area.get_parent()
	var hit_dir: int = 1 if aim_direction.x >= 0.0 else -1
	if element == "frost":
		if not _frost_targets.has(enemy):
			_frost_targets[enemy] = 0.0
			enemy.on_elemental_hit(element, hit_dir, damage, source)
	else:
		enemy.on_elemental_hit(element, hit_dir, damage, source)
		_spawn_impact_glow()
		queue_free()

# Where it hits, in front of the enemies (assets/elemental_attacks/README.md
# step 1) — Fire only for now (frost hits repeatedly via its own DoT ticks,
# which would make a burst-per-tick spammy/wrong).
func _spawn_impact_glow() -> void:
	if element != "fire":
		return
	ElementArt.once(get_parent(), global_position, "fireball_hit", 1)

func _spawn_trail_afterimage() -> void:
	var offset_y = FIRE_TRAIL_OFFSETS[_fire_trail_index % FIRE_TRAIL_OFFSETS.size()]
	_fire_trail_index += 1
	var pos = global_position - aim_direction * 18.0 + Vector2(0, offset_y)
	ElementArt.once(get_parent(), pos, "fireball_trail", -1)

func _spawn_frost_trail() -> void:
	var id = "frost_trail_a" if _frost_trail_index % 2 == 0 else "frost_trail_b"
	var offset_y = FROST_TRAIL_OFFSETS[_frost_trail_index % FROST_TRAIL_OFFSETS.size()]
	_frost_trail_index += 1
	var pos = global_position - aim_direction * FROST_TRAIL_BEHIND + Vector2(0, offset_y)
	ElementArt.once(get_parent(), pos, id, -1)

func _physics_process(delta) -> void:
	var move = aim_direction * speed * delta
	position += move

	if element == "fire":
		_trail_spawn_timer -= delta
		if _trail_spawn_timer <= 0.0:
			_trail_spawn_timer = TRAIL_SPAWN_INTERVAL
			_spawn_trail_afterimage()

	if element == "frost":
		_frost_trail_timer += delta
		if _frost_trail_timer >= FROST_TRAIL_INTERVAL:
			_frost_trail_timer -= FROST_TRAIL_INTERVAL
			_spawn_frost_trail()
		_distance_traveled += speed * delta
		if _distance_traveled >= FROST_MAX_DISTANCE:
			queue_free()
			return
		var hit_dir: int = 1 if aim_direction.x >= 0.0 else -1
		for enemy in _frost_targets.keys():
			if not is_instance_valid(enemy):
				_frost_targets.erase(enemy)
				continue
			_frost_targets[enemy] += delta
			if _frost_targets[enemy] >= FROST_TICK_INTERVAL:
				_frost_targets[enemy] -= FROST_TICK_INTERVAL
				enemy.on_elemental_hit(element, hit_dir, damage, source)
	else:
		lifetime -= delta
		if lifetime <= 0:
			queue_free()
