class_name MineApple
extends CharacterBody2D
# Heals when Elana touches it. It pops up, falls and stays on the ground.
# The origin is the middle of the apple.

# Connect this to the player's own health code.
signal eaten(player: Node2D, part: float)

@export var heal_part := 0.05          # 0.05 = 5% of her total health
@export var player_group := "player"
@export var pop := 95.0
@export var gravity := 420.0
@export var wait := 0.25               # she can not take it before this, so it is seen

var _bounced := false
var _age := 0.0

func _ready() -> void:
	velocity = Vector2(randf_range(-14, 14), -pop) * scale

func _physics_process(delta: float) -> void:
	_age += delta
	var fall := velocity.y
	velocity.y += gravity * scale.y * delta
	move_and_slide()
	if is_on_floor():
		velocity = Vector2.ZERO
		if not _bounced:
			_bounced = true
			velocity.y = -absf(fall) * 0.35
	if _age < wait:
		return
	for b in $Touch.get_overlapping_bodies():
		if b.is_in_group(player_group):
			_eat(b)
			return

func _eat(player: Node2D) -> void:
	set_physics_process(false)
	eaten.emit(player, heal_part)
	if player.has_method("heal_part"):
		player.heal_part(heal_part)
	queue_free()
