extends StaticBody2D

const WIDTH: float = 12.0
const HEIGHT: float = 32.0
const LIFETIME: float = 30.0

var hp: float = 0.0
var _sprite: AnimatedSprite2D
var _lifetime_remaining: float = LIFETIME
# ElementArt.setup() always names the animation "default" regardless of
# which picture it's showing, and a looping animation keeps re-emitting
# animation_finished every cycle — so this flag, not the animation's own
# name, is what tells "still forming" from "already swapped to the loop".
var _formed: bool = false

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0

	# Spawned at Elana's feet (elana.gd's _herb_ice_wall()), so the box is
	# anchored by its bottom edge, not its center, matching the sprite's own
	# feet-anchored offset — otherwise half of it would sit underground.
	var shape = CollisionShape2D.new()
	var rect = RectangleShape2D.new()
	rect.size = Vector2(WIDTH, HEIGHT)
	shape.shape = rect
	shape.position = Vector2(0, -HEIGHT / 2.0)
	add_child(shape)

	# Blocks from the first moment, growing or not (collision above is
	# unconditional) — the picture is just bigger than the 12x32 collision
	# because of the fog/ice dust around it (assets/elemental_attacks/README.md
	# step 4).
	_sprite = AnimatedSprite2D.new()
	_sprite.z_index = 2
	_sprite.animation_finished.connect(_on_form_finished)
	add_child(_sprite)
	ElementArt.setup(_sprite, "ice_wall_form")

	var hurtbox = Area2D.new()
	hurtbox.name = "Hurtbox"
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	var hb_shape = CollisionShape2D.new()
	var hb_rect = RectangleShape2D.new()
	hb_rect.size = Vector2(WIDTH, HEIGHT)
	hb_shape.shape = hb_rect
	hb_shape.position = Vector2(0, -HEIGHT / 2.0)
	hurtbox.add_child(hb_shape)
	add_child(hurtbox)

func _on_form_finished() -> void:
	if _formed:
		return
	_formed = true
	ElementArt.setup(_sprite, "ice_wall")

func _process(delta: float) -> void:
	_lifetime_remaining -= delta
	if _lifetime_remaining <= 0.0:
		# assets/effects_update README part 1: ice also destroys "when its
		# time is over", not just when hit down to 0.
		Shatter.destroy(_sprite, "ice", INF, Vector2.ZERO)
		queue_free()

func on_hit(hit_direction: int, damage: int, _is_magic: bool = false, _attacker: Node = null) -> void:
	hp -= damage
	if hp <= 0:
		Shatter.destroy(_sprite, "ice", INF, Vector2(hit_direction, 0))
		queue_free()
		return
	Shatter.chips(_sprite, "ice", Vector2.INF, Vector2(hit_direction, 0))
	_sprite.modulate = Color(2.5, 2.5, 2.5)
	await get_tree().create_timer(0.1).timeout
	if is_instance_valid(self):
		_sprite.modulate = Color.WHITE

func on_elemental_hit(_element: String, hit_direction: int, damage: int, attacker: Node = null) -> void:
	on_hit(hit_direction, damage, true, attacker)
