extends CharacterBody2D
# Decorative-only "it died and fell" effect for crazed_bat.gd's on_death().
# The real enemy node is removed on hit_handler.gd's own flash+despawn timing
# (left untouched) -- this is a separate, disconnected visual that plays out
# assets/bat's full death/death_fall/death_land sequence, which needs real
# gravity and floor collision to actually land on (a plain AnimatedSprite2D
# alone couldn't "lie on the ground, not in it").

const GRAVITY: float = 520.0
const MAX_FALL_SPEED: float = 320.0

@onready var sprite: AnimatedSprite2D = $Sprite

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1  # world
	sprite.animation_finished.connect(_on_animation_finished)
	sprite.play("death")

func _physics_process(delta: float) -> void:
	if sprite.animation != "death_fall":
		return
	velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)
	var hit := move_and_collide(velocity * delta)
	if hit and hit.get_normal().y < -0.5:
		sprite.play("death_land")
		set_physics_process(false)

func _on_animation_finished() -> void:
	match sprite.animation:
		"death": sprite.play("death_fall")
		"death_land": queue_free()
