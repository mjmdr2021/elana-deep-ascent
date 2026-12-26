extends CharacterBody2D

const MAX_HP: float = 1000.0
const HP_REGEN: float = 80.0
# 2026-09-06, user explicit: "add property of training dummy to be
# floating. so it doesnt have gravity" -- useful as a test rig for the new
# air-juggle system (base_enemy.gd's own _juggle_float_timer) without the
# dummy needing an actual hit to stay airborne first. Same "just skip
# adding gravity" shape flying_enemy.gd's own _apply_gravity() no-op
# already uses for real flying enemies -- knockback still pushes it around
# normally, it just never falls back down on its own.
@export var floating: bool = true
# 2026-12-23, user explicit: "have dummy infinite hp in practice room" --
# read by hit_handler.gd's _apply_damage() (duck-typed .get() check, so it
# stays a no-op for every other enemy that doesn't declare this field) to
# skip HP loss entirely on a normal/elemental hit. Also guards the burn/
# poison DoT ticks below, which subtract hp directly and never went
# through hit_handler.gd in the first place.
@export var infinite_hp: bool = false

var hp: float = MAX_HP
var defense: int = 0
var is_stunned: bool = false
var is_frozen: bool = false
var stun_timer: float = 0.0
var freeze_immune_timer: float = 0.0
var burn_damage: int = 0
var burn_ticks_remaining: int = 0
var burn_tick_timer: float = 0.0
var poison_damage: int = 0
var poison_ticks_remaining: int = 0
var poison_tick_timer: float = 0.0
var _pending_knockback: Vector2 = Vector2.ZERO
# 2026-09-06, real bug found (user report: "Invalid assignment of property
# or key '_juggle_float_timer'... on a base object of type CharacterBody2D
# (training_dummy.gd)") -- hit_handler.gd's on_hit()/on_elemental_hit()
# now try to arm this on any hit landed while airborne, same as every
# other duck-typed field below it in this file, but this one didn't exist
# here yet. Added so the dummy can actually demonstrate the juggle system
# it was just made floating to test.
var _juggle_float_timer: float = 0.0
# Same floaty-knockup-arc fields as base_enemy.gd -- see its own comment
# for the full explanation. Only matters while `floating` above is false
# (a floating dummy already skips gravity entirely, so there's no arc to
# shape); kept in sync for whenever it's toggled off for grounded testing.
var _knockup_active: bool = false
var _resolving_plain_knockback: bool = false  # see _physics_process()'s own comment -- clears on confirmed landing, not a timer
# Gates the floaty arc to only the specific attacks tagged into it -- see
# base_enemy.gd's own comment on this same field.
var _pending_knockup_special_float: bool = false
# 2026-09-07, rebuilt as one smooth symmetric curve -- see base_enemy.gd's
# own comment for the full explanation/why. Range is now dynamic (75% of
# each launch's own strength), not a flat shared constant -- see
# base_enemy.gd's own comment on _knockup_ease_range.
const KNOCKUP_EASE_RANGE_FALLBACK: float = 150.0
var _knockup_ease_range: float = KNOCKUP_EASE_RANGE_FALLBACK
const KNOCKUP_PEAK_GRAVITY_SCALE: float = 0.02  # see base_enemy.gd's own comment -- exactly 0 is a real dead-stop bug
const KNOCKUP_STUN_PLACEHOLDER: float = 999.0
const KNOCKUP_LANDING_STUN_BUFFER: float = 0.3
var direction: int = 1
var regen_delay_timer: float = 0.0
var xp_reward: int = 0
var immortal: bool = true
var original_color := Color.WHITE

var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")

var _hp_fill: ColorRect
var _hp_bg: ColorRect

func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 2
	collision_mask = 1

	$AnimatedSprite2D.play("idle")

	var shape = CollisionShape2D.new()
	var rect = RectangleShape2D.new()
	rect.size = Vector2(20, 40)
	shape.position = Vector2(0, -20)
	shape.shape = rect
	add_child(shape)

	var hurtbox = Area2D.new()
	hurtbox.name = "Hurtbox"
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	var hb_shape = CollisionShape2D.new()
	var hb_rect = RectangleShape2D.new()
	hb_rect.size = Vector2(20, 40)
	hb_shape.position = Vector2(0, -20)
	hb_shape.shape = hb_rect
	hurtbox.input_pickable = false
	hurtbox.add_child(hb_shape)
	add_child(hurtbox)

	_hp_bg = ColorRect.new()
	_hp_bg.color = Color(0.2, 0.2, 0.2)
	_hp_bg.size = Vector2(36, 5)
	_hp_bg.position = Vector2(-18, -50)
	add_child(_hp_bg)

	_hp_fill = ColorRect.new()
	_hp_fill.color = Color(0.2, 0.75, 0.2)
	_hp_fill.size = Vector2(36, 5)
	_hp_fill.position = Vector2(-18, -50)
	add_child(_hp_fill)

	var label = Label.new()
	label.text = "DUMMY"
	label.position = Vector2(-18, -63)
	label.add_theme_font_size_override("font_size", 12)
	add_child(label)

	var hit_handler = load("res://hit_handler.gd").new()
	hit_handler.name = "HitHandler"
	add_child(hit_handler)
	# 2026-12-23, temp diagnostic -- user: "give gravity when u spawn the
	# training dummies. it floats when u spawn them." Logging spawn-time
	# state directly instead of reasoning about it. Remove once confirmed.
	_trace_spawn_state()

func _trace_spawn_state() -> void:
	for i in 30:
		await get_tree().physics_frame
		if not is_instance_valid(self):
			return
		var line: String = "[SpawnTrace] %s frame %d: pos_y=%.1f vel=%s floating=%s is_on_floor=%s is_stunned=%s" % [name, i, global_position.y, velocity, floating, is_on_floor(), is_stunned]
		print(line)
		GameData.dev_log(line)

func _physics_process(delta: float) -> void:
	if _pending_knockback != Vector2.ZERO:
		velocity = _pending_knockback
		# Same real-landing-based stun as base_enemy.gd's own rework -- see
		# its comment (the old flight-time formula stopped being valid once
		# gravity during the arc became non-constant). Kept in sync here
		# since this dummy duck-types the same knockback contract for
		# testing purposes.
		# Gated to knockup_special_float-tagged attacks only -- see
		# base_enemy.gd's own comment.
		if _pending_knockback.y < 0.0 and _pending_knockup_special_float:
			_knockup_active = true
			# 2026-09-07, widened 75% -> 120% alongside the steepness
			# change below -- see base_enemy.gd's own comment.
			_knockup_ease_range = abs(_pending_knockback.y) * 1.2
			stun_timer = max(stun_timer, KNOCKUP_STUN_PLACEHOLDER)
		else:
			stun_timer = max(stun_timer, 0.5)
		# 2026-12-23, real bug found (user: "still fucking floats") -- my
		# previous fix gated the plain-gravity path on is_stunned, but
		# is_stunned clears on a flat 0.5s timer regardless of whether the
		# fall has actually finished. A bigger plain knockback (e.g.
		# Warhammer's base knockback_y is -220, which takes close to 0.5s
		# just to arc back down) could have stun end WHILE it was still
		# airborne, freezing velocity again at whatever it still had. This
		# flag only clears on confirmed landing instead, same robust
		# pattern _knockup_active already uses below.
		_resolving_plain_knockback = true
		is_stunned = true
		_pending_knockback = Vector2.ZERO
		_pending_knockup_special_float = false
	if stun_timer > 0.0:
		stun_timer -= delta
		if stun_timer <= 0.0:
			is_stunned = false
			if is_frozen:
				is_frozen = false
				$AnimatedSprite2D.modulate = original_color
	if freeze_immune_timer > 0.0:
		freeze_immune_timer -= delta
	if burn_ticks_remaining > 0:
		burn_tick_timer -= delta
		if burn_tick_timer <= 0.0:
			burn_tick_timer = 1.0
			burn_ticks_remaining -= 1
			if not infinite_hp:
				hp -= burn_damage
				hp = max(0.0, hp)
				regen_delay_timer = 3.0
			GameData.spawn_damage_number(burn_damage, global_position, Color(1.0, 0.45, 0.05))
	if poison_ticks_remaining > 0:
		poison_tick_timer -= delta
		if poison_tick_timer <= 0.0:
			poison_tick_timer = 1.0
			poison_ticks_remaining -= 1
			if not infinite_hp:
				hp -= poison_damage
				hp = max(0.0, hp)
			regen_delay_timer = 3.0
			GameData.spawn_damage_number(poison_damage, global_position, Color(0.4, 0.9, 0.3))
	if _juggle_float_timer > 0.0:
		_juggle_float_timer -= delta
	# 2026-09-07, same reorder as base_enemy.gd's own fix -- _knockup_active
	# now checked BEFORE the juggle-float flat freeze (that freeze used to
	# fire first every time, masking the whole eased curve below for up to
	# JUGGLE_FLOAT_DURATION since both get armed by the same hit).
	# Real bug found same day (user: "npoe not working. im doing it on
	# dummy"): this used to also require `not floating` -- since `floating`
	# defaults to true, the whole branch was dead on an unmodified dummy,
	# AND floating=true skips the plain-gravity fallback below too, so a
	# knocked-back floating dummy just kept sailing in a straight line
	# forever, nothing ever touched velocity.y again. A real knockup should
	# always play out physically regardless of the idle-float toggle --
	# `floating` now only controls the NO-knockup idle behavior.
	if _knockup_active:
		# 2026-09-07, real bug found from the user's own logs (every single
		# knockup logged "LANDED" instantly, no airborne frames ever
		# printed) -- is_on_floor() reflects the PREVIOUS frame's
		# move_and_slide(), and the dummy was standing on the ground right
		# up until the hit landed, so it was still true on the exact same
		# frame the launch fired. velocity.y >= 0.0 required first -- can't
		# have landed while still rising.
		if velocity.y >= 0.0 and is_on_floor():
			_knockup_active = false
			stun_timer = KNOCKUP_LANDING_STUN_BUFFER
		else:
			# Ease-out exponential, dynamic range (120% of this launch's own
			# strength) -- see base_enemy.gd's own comment.
			var t: float = clamp(abs(velocity.y) / _knockup_ease_range, 0.0, 1.0)
			# 2026-09-07, steepness 10 -> 4 -- see base_enemy.gd's own
			# comment (caps ~93.9% scale instead of ~99.9%, accepted).
			var eased_t: float = 1.0 - pow(2.0, -4.0 * t)
			var gravity_scale: float = lerp(KNOCKUP_PEAK_GRAVITY_SCALE, 1.0, eased_t)
			velocity.y += gravity * gravity_scale * delta
	elif _juggle_float_timer > 0.0 and velocity.y >= 0.0:
		velocity.y = 0.0
	# 2026-12-23, real bug found (user: "dummy still flying after i hit
	# them," confirmed via the arc trace -- velocity.y frozen at a constant
	# non-zero value for 40 straight frames while floating=true). The
	# September fix above only extended "gravity applies regardless of
	# floating" to the _knockup_active (tagged) path -- a plain/untagged
	# knockback (e.g. a normal Base hit) still fell through to the old
	# floating-skips-gravity check below, so it just drifted in a straight
	# line forever instead of arcing back down.
	elif _resolving_plain_knockback and not is_on_floor():
		velocity.y += gravity * delta
		# Same landing-confirmation shape as _knockup_active's own check
		# above (velocity.y >= 0, i.e. falling, not still rising) -- clears
		# the instant it's actually settled, not on a fixed timer (see this
		# flag's own comment for why a timer wasn't reliable).
		if velocity.y >= 0.0 and is_on_floor():
			_resolving_plain_knockback = false
	elif not floating and not is_on_floor():
		velocity.y += gravity * delta
	if not is_stunned:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	if regen_delay_timer > 0.0:
		regen_delay_timer -= delta
	elif hp < MAX_HP:
		hp = min(MAX_HP, hp + HP_REGEN * delta)
	_hp_fill.size.x = (hp / MAX_HP) * _hp_bg.size.x
	move_and_slide()

func apply_burn(damage_per_tick: int, ticks: int = 5) -> void:
	burn_damage = max(burn_damage, damage_per_tick)
	burn_ticks_remaining = max(burn_ticks_remaining, ticks)
	burn_tick_timer = 1.0

func apply_poison(damage_per_tick: int, ticks: int = 8) -> void:
	poison_damage = max(poison_damage, damage_per_tick)
	poison_ticks_remaining = max(poison_ticks_remaining, ticks)
	poison_tick_timer = 1.0

func on_hit(hit_direction: int, damage: int, is_magic: bool = false, attacker: Node = null) -> void:
	$HitHandler.on_hit(hit_direction, damage, is_magic, attacker)

func on_elemental_hit(element: String, hit_direction: int, damage: int, attacker: Node = null) -> void:
	$HitHandler.on_elemental_hit(element, hit_direction, damage, attacker)
