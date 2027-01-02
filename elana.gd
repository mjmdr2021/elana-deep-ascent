extends CharacterBody2D

@export var flip_offset_x: float = 0.0  # nudges the sprite when facing left, to compensate for off-center art
var _sprite_base_x: float = 0.0
# 2026-08-22, user request: "elana should sink" while on webBridge tiles.
var _sprite_base_y: float = 0.0
const WEB_BRIDGE_SINK_DEPTH: float = 32.0  # max downward sprite offset at full wrap, webBridge only
const MOVE_SPEED = 100.0
const JUMP_VELOCITY = -300.0
const WALL_SLIDE_MAX_SPEED = 40.0
const WALL_CLIMB_SPEED: float = 80.0
const FLOAT_FALL_SPEED: float = 15.0
const SWIM_SPEED: float = 55.0
const SWIM_ACCEL: float = 220.0
const SWIM_DRIFT_SPEED: float = 12.0
const WATER_ENTRY_DAMPING: float = 0.2
const SURFACE_JUMP_MULT: float = 0.55
const SURFACE_JUMP_TERRAIN_RANGE: float = 24.0
var _in_water: bool = false
var _was_in_water: bool = false
var _at_water_surface: bool = false
# Wall-jump-only water check, box-sampled across her actual collision extents
# (13x23 -> ~6.5/11.5 half-extents) rather than the single origin point
# _in_water uses. Confirmed via logged repro (2026-09-05): a wall-jump could
# still fire with _in_water == false because her collision box was already
# overlapping a water tile at a wall corner while her exact origin point sat
# on the dry cell next to it. Kept separate from _in_water on purpose — that
# narrow point check is relied on elsewhere (swim physics, oxygen, floor
# snap) for exactly when she's centered over water, and widening it there
# would change behavior nobody asked to change.
const WALL_JUMP_WATER_CHECK_OFFSETS: Array[Vector2] = [Vector2(0, 0), Vector2(0, 11), Vector2(-6, 11), Vector2(6, 11), Vector2(-6, 0), Vector2(6, 0), Vector2(0, -11)]
var _touching_water_wide: bool = false
var _knockback_timer: float = 0.0
var _knockback_ignores_gravity: bool = false
var _last_valid_position: Vector2 = Vector2.ZERO
var _nan_recovery_streak: int = 0
var _last_recovery_position: Vector2 = Vector2.INF
const NAN_RECOVERY_SAFE_DISTANCE: float = 30.0
var _default_floor_snap_length: float = 0.0
const WALL_JUMP_PUSH = 240.0
const GRAPPLE_PULL_SPEED: float = 325.0
const DialogueData = preload("res://dialogue_data.gd")
var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")
var is_attacking = false
var spawn_point = Vector2(30, 0)
var facing = 1
var is_wall_sliding = false
var _wall_jump_input_locked = false
var _wall_jump_lock_timer = 0.0
const WALL_JUMP_LOCK_DURATION: float = 0.4
var _auto_stick_timer = 0.0
const AUTO_STICK_DURATION: float = 1.0
var can_double_jump = false
var is_dodging = false
var _is_dead = false
var is_stunned: bool = false
var is_frozen: bool = false
# Distinct from is_frozen — both block input the same way (is_stunned
# gates that) and both zero velocity, but freeze's zero is a per-frame
# suspension for its whole duration (apply_freeze()'s dedicated
# is_frozen early-return re-zeros velocity every physics frame, so she
# hangs in place until it ends) while shock's is a single hit at the
# instant apply_shock() lands — gravity resumes normally the very next
# frame, so a mid-air shock still falls afterward, it just loses whatever
# momentum it had first instead of carrying it through. Cleared alongside
# is_frozen when stun_timer expires.
var is_shocked: bool = false
# Position pinned to _trap_anchor every physics frame (see the early-return
# block near the top of _physics_process) — e.g. Ceiling Grabber's tongue
# hold. Not merged into is_frozen/is_shocked's shared stun_timer countdown;
# released explicitly by whatever trapped her (release_trap()), not on a
# timer, since how long it lasts is up to that source (breaking the tongue,
# killing the grabber, etc.), not a fixed duration.
var is_trapped: bool = false
var _trap_anchor: Node = null
var _trap_offset: Vector2 = Vector2.ZERO
var stun_timer: float = 0.0
var slow_timer: float = 0.0
var slow_factor: float = 1.0
var jump_weight_timer: float = 0.0
var jump_weight_factor: float = 1.0
var burn_damage: int = 0
var burn_ticks_remaining: int = 0
var burn_tick_timer: float = 0.0
var poison_damage: int = 0
var poison_ticks_remaining: int = 0
var poison_tick_timer: float = 0.0
var on_slippery_tile: bool = false
const SLIPPERY_ACCEL: float = 120.0
# Broodspawner's web-floor mechanic — set externally by terrain_hazards.gd,
# same pattern as on_slippery_tile above. Standing still on it builds a
# wrap meter that slows her (capped at 50% speed reduction even at full
# wrap) and, past half wrap, also locks out jump/dodge-roll entirely. Any
# movement (walk or jump) resets it to 0 instantly -- UNLESS she's already
# fully engulfed (web_wrap >= 1.0), at which point walking/jumping no longer
# breaks it at all (2026-08-22, user request) -- only a charged attack of
# any weapon does, see heavy_attack() -- see _tick_web_wrap().
var on_web_tile: bool = false
# webBridge tiles specifically (2026-08-22, user request: "when walking on
# webBridge, elana sinks and triggers the web wrap even when moving, will
# continue the web wrap as long as in contact with webBridge hazard tile")
# -- a separate flag from on_web_tile (still true for webBridge too, see
# terrain_hazards.gd) since it drives a different rule in _tick_web_wrap():
# no standing-still requirement at all, walking across a bridge doesn't
# pause or reset the ramp the way webFloor's does.
var on_web_bridge_tile: bool = false
var web_wrap: float = 0.0  # 0.0 (free) .. 1.0 (fully wrapped)
var _web_still_timer: float = 0.0
# No grace period (2026-08-22, user request: "the web wrap will start once
# elana stops moving") -- was 5.0.
const WEB_STILL_THRESHOLD: float = 0.0  # seconds standing still before wrap starts building
# 2026-08-22, user request: "takes 1 second to fully engulf elana", then
# retuned once more same session ("make the ramp rate 1.5 seconds on both" --
# both webFloor's standing-still ramp and webBridge's continuous ramp share
# this one constant) -- was 6.0, then 1.0.
const WEB_WRAP_RAMP_TIME: float = 1.5  # seconds from 0 to full wrap once it starts
const WEB_WRAP_LOCK_THRESHOLD: float = 0.5  # wrap fraction past which jump/dodge lock out
# 2026-08-22, user request: full wrap now means fully immobilized (0% speed),
# not just slowed -- was 0.5 (50% speed floor). Combined with jump/dodge
# already locking out past WEB_WRAP_LOCK_THRESHOLD and movement no longer
# breaking wrap once fully engulfed (see on_web_bridge_tile's comment
# block), 100% wrap now means completely stuck -- only heavy_attack()'s
# instant-zero escape hatch frees her.
const WEB_WRAP_MAX_SLOW: float = 1.0  # speed floor at full wrap (1.0 - this)
var dodge_timer = 0.0
var dodge_cooldown = 0.0
var is_air_dashing = false
var air_dash_timer = 0.0
var can_air_dash = true
var _dash_dir: int = 1
var elemental_cooldown_timer: float = 0.0
var _hit_this_swing: Array = []
# 2026-09-06, user explicit spec (backlog: "weapon variety on light attack
# hit + air-juggle system") -- v1 mechanics-only pass, same swing animation
# for every variety until real per-variety art exists (user explicit: "yes,
# mechanics first"). Attack Base always fires first after the window's
# closed; _variety_window_open flips on once she's landed it, letting
# subsequent presses roll among the other varieties instead. Deliberately
# NOT called a "combo" (user: "maybe stray away from the word combo. its
# not a combo right?") -- no hit-count tracking or damage scaling, just a
# plain window gating which roster a swing picks from. Selection is a
# random roll for now (user explicit: "random roll for now... implement
# direction based input later") -- isolated into _pick_ground_variety()/
# _pick_air_variety() specifically so swapping the roll for
# Input.is_action_pressed() checks later is a one-function change, not a
# rewire.
enum GroundAttackVariety { BASE, SWING_UP, SWING_DOWN, SWEEP, GROUND_THRUST }
enum AirAttackVariety { BASE, SLAM_DOWN, AIR_THRUST }
var _variety_window_open: bool = false
var _variety_window_timer: float = 0.0
const VARIETY_WINDOW_DURATION: float = 1.0
var _current_attack_variety: int = GroundAttackVariety.BASE
var _current_air_variety: int = AirAttackVariety.BASE
# Which of the two above is actually live for the CURRENT swing -- without
# this, _on_hitbox_area_entered() would have no way to tell "read
# _current_attack_variety" from "read _current_air_variety" apart, and
# could read a stale value left over from a different swing type (e.g. a
# ground SWING_UP still sitting in _current_attack_variety from a minute
# ago, while she's now mid-air on Attack Base).
var _current_swing_is_air: bool = false
# 2026-09-06, full per-weapon variety spec given by the user -- every
# weapon now has its own roster/numbers instead of one shared set:
# - sword: SWING_UP / SWING_DOWN / SWEEP (standard 1-hit-unlocks-window)
# - chain_claw: SWING_UP / GROUND_THRUST / SWEEP, but needs 4 landed BASE
#   hits before the window even opens (see CHAIN_CLAW_HITS_BEFORE_VARIETY)
# - spear: SWING_UP / GROUND_THRUST / SWEEP (standard 1-hit-unlock)
# - warhammer: SWING_UP / SWING_DOWN only (no Sweep) -- and unlike every
#   other weapon, Base is NOT guaranteed first; every swing (including the
#   very first) rolls among [BASE, SWING_UP, SWING_DOWN], excluding
#   whichever one fired last so it can never repeat back-to-back.
# - fist: SWING_UP / SWING_DOWN only (no Sweep -- removed 2026-12-23, user:
#   "i dont even know how that would look... can we remove that?" -- its
#   knockback direction never made sense for fist anyway, see the removed
#   FIST_SWEEP_KNOCKBACK history below if this ever needs resurrecting).
# GROUND_THRUST (chain_claw + spear's "Swing Down" replacement) is a
# forward dash Elana herself does, not just an enemy knockback -- see
# _ground_thrust_timer/_ground_thrust_speed and its own tick block.
# Ground Sweep now also hits behind her, not just in front (see
# _apply_variety_hit() below) -- direction-from-Elena-center per enemy,
# not a fixed hitbox-side.
# 2026-12-23, user explicit: light Swing Up (-420) was launching HIGHER
# than fist's own heavy uppercut (-260, see _apply_heavy_knockback) --
# "isnt the heavy attack a uppercut that launches the enemy up? thats just
# weird." Dropped well below the heavy's number so the heavy keeps its
# identity as the real launcher; this is just a small disruption.
const FIST_SWING_UP_KNOCKBACK: Vector2 = Vector2(0.0, -90.0)
# 2026-12-23, user explicit: "why is swing down launching up? ... i think a
# horizontal movement is good too" -- reworked from a vertical launch (was
# 100 upward, delayed 0.12s to telegraph it) into an instant horizontal
# push, matching Swing Up's new magnitude (90) so the two read as a
# deliberate pair -- one vertical, one horizontal -- rather than two
# differently-tuned launches. No delay needed anymore since there's no
# "literal upward launch" to telegraph.
const FIST_SWING_DOWN_KNOCKBACK: float = 50.0
# 2026-12-23, user explicit: "the only useful thing for the fist varieties
# is the damage variety... increase the damage of swings by 2" -- fist has
# no dash/juggle utility like the other weapons' varieties, so its payoff
# is pure damage instead. Previously fist had no case at all in
# _get_variety_damage_mult()'s match, silently falling through to the
# default x1.0 -- these are its first real damage bonuses.
const FIST_SWING_UP_DAMAGE_MULT: float = 2.0
const FIST_SWING_DOWN_DAMAGE_MULT: float = 2.0
const SWEEP_HITBOX_WIDTH_MULT: float = 1.6
const AIR_HITBOX_SIZE_MULT: float = 1.5
const AIR_SLAM_DOWN_CHANCE: float = 0.35  # vs Air Thrust, Sword/Spear/Chain Claw only
# 2026-12-23, user explicit: "did u increase the default attack box size? i
# meant to only change it during airborne... only increase when on air" --
# these only ever apply via _get_air_hitbox_size(), on top of the already-
# air-scaled size, never touching GameData.weapon_hitbox_size (the shared
# ground+air base value) itself.
const SWORD_AIR_WIDTH_BOOST: float = 12.0
const SPEAR_AIR_HEIGHT_BOOST: float = 8.0
const SLAM_DOWN_KNOCKBACK: Vector2 = Vector2(0.0, 520.0)
# Sword
const SWORD_SWEEP_KNOCKBACK: float = 90.0  # away from Elena, "more than base" (base kb_x=55) -- exact number not specified, tuned a bit above base
const SWORD_SWEEP_DAMAGE_MULT: float = 0.70
const SWORD_SWING_UP_KNOCKUP: float = 150.0
const SWORD_SWING_UP_DAMAGE_MULT: float = 1.10
# Swing Down clarified as a literal upward launch (user: "literally
# upward"), delayed -- a telegraphed "pause then launch" hit, not an
# instant one like Swing Up.
const SWORD_SWING_DOWN_KNOCKUP: float = 100.0
const SWORD_SWING_DOWN_DAMAGE_MULT: float = 1.50
const KNOCKUP_DELAY: float = 0.12  # shared by fist/sword/hammer's delayed Swing Down
# 2026-12-23, user explicit: "id like to add a ground thrust too to sword"
# -- new mechanic, same shape as Chain Claw/Spear's own Ground Thrust (self
# dash + dedicated hitbox-live-during-the-dash timing, since Sword's normal
# windup (0.15s) sits right at the edge of the dash's own 0.15s duration).
const SWORD_GROUND_THRUST_DISTANCE: float = 60.0
const SWORD_GROUND_THRUST_KNOCKBACK: float = 100.0
const SWORD_GROUND_THRUST_DAMAGE_MULT: float = 1.10
const SWORD_GROUND_THRUST_HITBOX_SIZE: Vector2 = Vector2(40.0, 20.0)
const SWORD_GROUND_THRUST_OFFSET: float = 20.0  # positive = in front of her, facing-safe (see attack()'s own math)
# Warhammer Swing Down AOE -- see _warhammer_swing_down_aoe()'s own comment.
const WARHAMMER_SWING_DOWN_AOE_PAD_PCT: float = 0.10
const WARHAMMER_SWING_DOWN_AOE_MULT: float = 0.4
# Chain Claw
const CHAIN_CLAW_HITS_BEFORE_VARIETY: int = 4
const CHAIN_CLAW_SWEEP_KNOCKBACK_MIN: float = 5.0  # at the hitbox's far edge
const CHAIN_CLAW_SWEEP_KNOCKBACK_MAX: float = 85.0  # right at Elena's center
const CHAIN_CLAW_SWEEP_DAMAGE_MULT: float = 0.70
const CHAIN_CLAW_SWING_UP_KNOCKUP: float = 420.0
const CHAIN_CLAW_SWING_UP_KNOCKBACK: float = 50.0
const CHAIN_CLAW_SWING_UP_SELF_RISE: float = 500.0  # Elana rises too, not just the enemy
const CHAIN_CLAW_SWING_UP_DAMAGE_MULT: float = 1.20
const CHAIN_CLAW_GROUND_THRUST_DISTANCE: float = 30.0  # was 80, "too much"
const CHAIN_CLAW_GROUND_THRUST_DAMAGE_MULT: float = 1.00  # same as base, explicitly
# 2026-12-23, dedicated hitbox override -- see attack()'s own comment.
const CHAIN_CLAW_GROUND_THRUST_HITBOX_SIZE: Vector2 = Vector2(40.0, 14.0)
const CHAIN_CLAW_GROUND_THRUST_HITBOX_OFFSET_X: float = 10.0
# User explicit: "disable attack for 0.2 seconds after swing up" (chain
# claw's self-rise specifically).
var _chain_claw_rise_lock_timer: float = 0.0
const CHAIN_CLAW_RISE_LOCK_DURATION: float = 0.2
# Spear
const SPEAR_SWEEP_KNOCKBACK: float = 120.0
const SPEAR_SWEEP_DAMAGE_MULT: float = 1.00
const SPEAR_SWING_UP_KNOCKUP: float = 420.0
const SPEAR_SWING_UP_DAMAGE_MULT: float = 1.00
# 2026-12-23, user explicit: "spear has no attack that makes enemy
# airborne... introducing the swing up with a windup in variety can give
# elana juggling mechanics" -- telegraphs the launch instead of firing it
# instantly, same delayed-knockback mechanism sword/hammer/fist's Swing
# Downs already use.
const SPEAR_SWING_UP_DELAY: float = 0.15
const SPEAR_GROUND_THRUST_DISTANCE: float = 80.0
const SPEAR_GROUND_THRUST_KNOCKBACK: float = 150.0
const SPEAR_GROUND_THRUST_DAMAGE_MULT: float = 1.20
const SPEAR_GROUND_THRUST_OFFSET: float = 10.0  # positive = in front of her; see attack()'s facing-safe math for how this is applied
# Warhammer
const HAMMER_SWING_UP_KNOCKBACK: float = 100.0
const HAMMER_SWING_UP_KNOCKUP: float = 400.0
const HAMMER_SWING_UP_DAMAGE_MULT: float = 1.00
# Swing Down clarified as literal upward launch too, same delay as sword's.
const HAMMER_SWING_DOWN_KNOCKUP: float = 200.0
const HAMMER_SWING_DOWN_KNOCKBACK: float = 20.0
const HAMMER_SWING_DOWN_DAMAGE_MULT: float = 1.50
# Ground Thrust's own dash movement -- separate fields from
# _spear_dash_timer/_spear_dash_speed above on purpose (that pair belongs
# to spear's EXISTING heavy-attack lunge, an unrelated pre-existing
# mechanic -- reusing it here would let the two dashes stomp each other).
var _ground_thrust_timer: float = 0.0
var _ground_thrust_speed: float = 0.0
const GROUND_THRUST_DURATION: float = 0.15
# 2026-12-23, Air Thrust's own dash -- separate fields from Ground Thrust's
# (same reasoning as Ground Thrust being separate from the heavy spear
# lunge: two different mechanics reusing the same pair would fight over
# state if they ever overlapped, though in practice air/ground can't both
# be true for the same swing anyway).
var _air_thrust_timer: float = 0.0
var _air_thrust_speed: float = 0.0
const AIR_THRUST_DASH_DISTANCE: float = 80.0
# 2026-12-23, whatever enemy Air Thrust connects with -- see the attach
# comment at the hit site and _physics_process()'s own tick block for how
# this gets forcibly repositioned every frame for the dash's duration.
# 2026-12-23, user explicit: "i want spear to hit multiple on the air
# thrust. also on sword" -- Chain Claw stays single-target ("that is fine
# for chain tho. it can only juggle 1/attach 1 on the thrust"), so this is
# an array now: Chain Claw replaces its single slot each hit, Sword/Spear
# append so every enemy connected with this swing gets held at once.
var _air_thrust_held_enemies: Array = []
const AIR_THRUST_HOLD_Y_OFFSET: float = 0.0  # fallback default for weapons without their own override (Fist, Warhammer)
const SPEAR_AIR_THRUST_ATTACH_DISTANCE: float = 20.0  # close in front of her, not the weapon's full tip reach
const SWORD_AIR_THRUST_HOLD_Y_OFFSET: float = 0.0
const SWORD_AIR_THRUST_ATTACH_DISTANCE: float = 20.0  # closer than the full air-scaled hitbox width
const SPEAR_AIR_THRUST_HOLD_Y_OFFSET: float = 10.0
const CHAIN_CLAW_AIR_THRUST_HOLD_Y_OFFSET: float = 20.0
const AIR_THRUST_RELEASE_FLOAT_UP_SPEED: float = -100.0  # Sword/Spear only, see the release site's own comment
# Warhammer's Air Slam Down -- dedicated fast pacing, see attack()'s own branch. 0.15+0.2+0.4 = 0.75s total.
const WARHAMMER_SLAM_DOWN_WINDUP: float = 0.15
const WARHAMMER_SLAM_DOWN_SWING_WINDOW: float = 0.2
const WARHAMMER_SLAM_DOWN_COOLDOWN: float = 0.4
# Hammer's no-repeat tracking -- "dont repeat variety, must roll to others
# after attack" (scoped to hammer only, per the spec's own wording).
var _last_hammer_variety: int = -1
# 2026-12-23, user explicit: "add the do not repeat option only for swing
# down and swing up. you can roll base as much" -- unlike hammer's version
# above, Base is NEVER excluded (only Up/Down bar themselves from firing
# twice in a row), so this only ever gets set to SWING_UP or SWING_DOWN,
# never BASE -- see _pick_ground_variety()'s fist branch.
var _last_fist_variety: int = -1
# Guards chain_claw's Swing Up self-rise (Elana's own launch) to fire once
# per swing even if the hitbox somehow catches more than one enemy.
var _self_rise_applied_this_swing: bool = false
# 2026-12-23, "float time" at the peak of chain_claw's self-rise -- see
# _physics_process()'s own comment. _rise_watching arms the moment the
# self-rise fires and clears the instant the peak is caught (one-shot per
# rise); the hangtime id mirrors _air_hangtime_id's own generation-guard
# shape so a later suppression (a fresh attack, etc.) can't get stomped by
# this release firing late.
var _chain_claw_rise_watching: bool = false
var _chain_claw_rise_hangtime_id: int = 0
const CHAIN_CLAW_RISE_HANGTIME: float = 0.6
# Chain Claw's "4 base attacks before rolling" -- counts consecutive Base
# swings (attempts, not confirmed landed hits -- the spec says "4 base
# attacks," not "4 landed hits"), reset alongside the shared variety
# window timing out (same "stop attacking long enough and you lose your
# progress" shape as every other weapon's window).
var _chain_claw_base_streak: int = 0
var _elec_was_active: bool = false
var jump_buffer_timer: float = 0.0
var is_charging: bool = false
var charge_timer: float = 0.0
var is_heavy_attack: bool = false
var is_plunge_attacking: bool = false
var is_blocking: bool = false
var _is_spinning: bool = false
var _spear_dash_timer: float = 0.0
var _spear_dash_speed: float = 0.0
var _grapple_direction: Vector2 = Vector2.ZERO
var _grapple_timer: float = 0.0
var _story_glow_active: bool = false
var _override_hitbox_size: Vector2 = Vector2.ZERO
var _sprite: AnimatedSprite2D = null
var _herb_aura: HerbAura = null
var _herb_aura_last_herb: String = ""
var _herb_aura_last_integrated: bool = false
var _glint_light: GlintLight = null
# assets/glint — the ball-of-light glow/transform animation played whenever
# Glint turns into a weapon or back. Lives on Elana (not Glint) per the
# pack's own README, since it reads whatever frame elana_sprites show.
@onready var _glint_transform: GlintTransform = $GlintTransform
# While true, _tick_animation()'s visual_weapon stays "fist" regardless of
# GameData.current_weapon — set/cleared from inside the scout-transform's
# own swap callback (see _input()'s scout_glint handling) instead of
# instantly off GameData.glint_scouting, so the glow actually has a moment
# to cover the pose change instead of her just popping into the fist frame.
var _scout_visual_is_fist: bool = false
var _hollowscale: HollowscaleShell = null
var _hollowscale_was_ready: bool = false
var _hollowscale_was_unlocked: bool = false
var _was_attacking_anim: bool = false
var _fist_attack_anim: String = "attack_fist"
var _idle_timer: float = 0.0
var _idle_normal_active: bool = false
const IDLE_NORMAL_THRESHOLD: float = 5.0
# assets/elana_and_glint -- per-move attack/plunge art bookkeeping. Snapshot
# vars (not live re-reads) so a swing's art stays consistent through its own
# post-hit recovery tail even after is_heavy_attack/is_plunge_attacking have
# already flipped back to false for that same swing.
var _attack_is_heavy_snapshot: bool = false
var _hitbox_was_live_this_swing: bool = false
var _plunge_elapsed: float = 0.0
var _was_plunge_attacking_anim: bool = false
var _plunge_landing: bool = false
var _charge_elapsed: float = 0.0
var _was_charging_anim: bool = false
var _wall_cling_elapsed: float = 0.0
var _was_wall_sliding_anim: bool = false
var _wall_jump_anim_timer: float = 0.0
const WALL_JUMP_ANIM_DURATION: float = 0.24     # sum of wall_jump's 3 frame times
const WALL_GRAB_ANIM_DURATION: float = 0.5      # sum of wall_grab's 3 frame times
# assets/elana_new_moves_and_charges -- claw_arrive_cut, a one-shot shown the
# instant the chain-grapple pull (_grapple_timer) ends, same pattern as
# _wall_jump_anim_timer above.
var _was_grappling_anim: bool = false
var _chain_arrive_anim_timer: float = 0.0
const CHAIN_ARRIVE_ANIM_DURATION: float = 0.25  # sum of claw_arrive_cut's 3 frame times
# assets/elana_new_moves_and_charges -- jump (rising) -> fall_start (apex,
# once) -> fall (looping) while airborne, replacing the old flat jump_<weapon>
# pose for the whole time she's off the ground. 0 = rising/grounded, 1 =
# fall_start playing, 2 = falling loop.
var _air_fall_phase: int = 0
var _idle_play_timer: float = 0.0
var _idle_play_threshold: float = 0.0
var _idle_play_active: bool = false
var _hammer_spin_elapsed: float = 0.0
var _was_hammer_spinning_anim: bool = false
var _hammer_spin_visual_facing: int = 1
# assets/elana_new -- scarf/ponytail physics + jump/land dust + dash ghost
# trail. sprite is wired directly in _ready() instead of via these nodes'
# own exported NodePath, same reason _glint_transform's own exports are
# (see that comment) -- NodePath-typed .tscn exports don't reliably resolve
# in this project.
@onready var _elana_fx: ElanaFx = $ElanaFx
@onready var _scarf: Swing = $Scarf
@onready var _ponytail: Swing = $Ponytail
# How long the CURRENT attack's sprite animation should take to visually
# play through, set by attack()'s own common/light-attack path right before
# its windup await (so it's already correct by the next _update_sprite()
# call) -- 0.0 means "don't rescale, just play at the animation's own baked
# speed" for every other attack path (heavy attacks, Ground/Air Thrust,
# Slam Down), which already have their own short, fixed, weapon-agnostic
# timings that don't scale with the attack-speed stat the same way.
var _attack_anim_duration: float = 0.0
var _was_on_floor: bool = true
var _max_fall_speed: float = 0.0
var _just_jumped: bool = false
var _was_dashing_fx: bool = false
const DASH_FRAME_TICK: float = 1.0 / 12.0  # frames 3/4 loop rate
const DASH_INTRO_TICK: float = 1.0 / 30.0  # frames 0/1/2 -- kickoff + two smears
const DASH_OUTRO_TIME: float = 0.07  # frame 5 -- straightens up as the dash ends
var _zoom_target: Vector2 = Vector2(4.0, 4.0)
var _zoom_return_timer: float = 0.0
var _zoom_lerp_speed: float = 5.0
# Screen shake — trauma-based (Camera2D.offset = camera_offset_base + shake,
# shake amount = trauma², so it's calm most of the time with sharp spikes on
# hard hits instead of a constant jitter). camera_offset_base is public
# because dialog_marker.gd's boss-arena pan tweens it directly instead of
# Camera.offset, so the two never fight over the same property.
var camera_offset_base: Vector2 = Vector2.ZERO
# Godot's own "effectively unlimited" defaults, captured in _ready() —
# _update_camera_lock() swaps $Camera's limit_left/top/right/bottom
# between these and a boss's actual bounds.
var _default_camera_limit_left: int
var _default_camera_limit_top: int
var _default_camera_limit_right: int
var _default_camera_limit_bottom: int
var _shake_trauma: float = 0.0
const SHAKE_DECAY: float = 2.5
const SHAKE_MAX_OFFSET: float = 5.0
var _suppress_gravity: bool = false
var is_herb_charging: bool = false
var herb_charge_timer: float = 0.0
var _herb_skill_pending: bool = false
var _casting_herb_skill: bool = false
var _cast_lock_timer: float = 0.0
const HERB_CAST_LOCK_DURATION: float = 0.3
var _storm_active: bool = false
var _blood_fury_active: bool = false
var _life_barrier_active: bool = false
var _iron_body_timer: float = 0.0
var _last_stand_triggered: bool = false
var _overheal_shield_hp: float = 0.0
var _iron_body_shield_hp: float = 0.0
var _life_barrier_visual: LifeBarrier = null
var _blood_fury_visual: RageOverlay = null
var _sprite_effects_material: ShaderMaterial = null
const ATTACK_WINDUP: float = 0.1
# 2026-09-06, user explicit: "im planning on making Elana float longer
# after an attack to trigger a chain attack in air" (part of a larger
# planned air-attack-variety/juggle system, see the backlog memory) --
# attack()'s existing _suppress_gravity window (already zeroes velocity.y
# and holds it for the whole windup+swing while airborne) now holds a bit
# longer past the swing itself specifically while still in the air, giving
# a real window to chain a follow-up air attack instead of immediately
# resuming the fall the instant the hitbox closes. No effect while
# grounded (_apply_gravity() never adds gravity on the floor regardless of
# this flag, so extending it there is a harmless no-op).
# Gated + retuned same day (user: "only apply additional hangtime when
# enemy is hit, also increase hangtime to cooldown+.25 seconds") -- only
# kicks in if _hit_this_swing actually landed something this swing (a
# whiff in air no longer floats her), and the real suppression duration is
# now get_attack_cooldown() + this buffer, not this value alone -- she
# hangs through her whole attack cooldown once she's confirmed a hit,
# plus this much extra grace to actually input the next one.
const AIR_ATTACK_HANGTIME: float = 0.35
# Generation counter for _release_air_hangtime() -- see its own comment.
var _air_hangtime_id: int = 0
const CHARGE_THRESHOLD = 0.3
const HERB_CHARGE_THRESHOLD: float = 0.4
const DODGE_SPEED = 200.0
const DODGE_DURATION = 0.18
const DODGE_COOLDOWN = 0.8
const AIR_DASH_SPEED = 280.0
const AIR_DASH_DURATION = 0.22
const ELEMENTAL_COOLDOWN = 0.5
const JUMP_BUFFER_WINDOW = 0.15

# Ladder climbing (assets/mine_decor/ladder.gd) -- 45px/s per the pack's own
# README. LADDER_SLIDE_SPEED is this project's own addition, not from the
# README: 2026-12-26, user explicit: "slides down if let go of the key" --
# idle on a ladder drifts down instead of holding position.
const LADDER_CLIMB_SPEED: float = 45.0
const LADDER_SLIDE_SPEED: float = 27.0
# Her collision shape (CollisionShape2D, size 13x23) is centered on her own
# origin with no offset -- half its height is how far her feet sit below
# global_position.y, matching the README's own "feet"/"HALF" naming.
const LADDER_FEET_OFFSET: float = 11.5
# Half her CollisionShape2D's width (13px, centered on her origin) -- how far
# the nearest wall surface sits from her own center when she's pinned to it.
const ELANA_HALF_WIDTH: float = 6.5
var is_climbing: bool = false
var _ladder: MineLadder = null
const PLUNGE_SPEED: float = 325.0
const PLUNGE_SPEED_CHAIN: float = 525.0
const PLUNGE_DESCENT_MULT: float = 0.3
const PLUNGE_LAND_MULT: float = 0.85
const ATTACK_SPEED_R_MAX: float = 0.40
const ATTACK_SPEED_P: float = 0.75

func _ready():
	_default_floor_snap_length = floor_snap_length
	_build_oxygen_bar()
	# assets/effects_update elana_effects -- life_barrier.gd/rage_overlay.gd,
	# replacing the old placeholder gradient-texture Sprite2Ds.
	_life_barrier_visual = LifeBarrier.new()
	_life_barrier_visual.position = Vector2(0, -4)
	_life_barrier_visual.z_index = 3
	add_child(_life_barrier_visual)
	_sprite = get_node_or_null("AnimatedSprite2D")
	if _sprite:
		_sprite.z_index = 2
		# RageOverlay copies whatever frame _sprite shows right now, so it
		# needs _sprite to already be resolved -- built here instead of
		# alongside LifeBarrier above.
		_blood_fury_visual = RageOverlay.new()
		_blood_fury_visual.sprite = _sprite
		_blood_fury_visual.also = [_scarf, _ponytail]
		# move_child() below only fixes tree order, which Godot only uses as
		# a tiebreak -- z_index decides draw order first, and _sprite's is
		# explicitly 2 above, so without a higher z_index here the overlay
		# was drawing (correctly, active and all) behind her real sprite,
		# fully hidden the entire time.
		_blood_fury_visual.z_index = _sprite.z_index + 1
		add_child(_blood_fury_visual)
		move_child(_blood_fury_visual, _sprite.get_index() + 1)
		_sprite_base_x = _sprite.position.x
		_sprite_base_y = _sprite.position.y
		_sprite_effects_material = ShaderMaterial.new()
		_sprite_effects_material.shader = preload("res://elana_sprite_effects.gdshader")
		_sprite.material = _sprite_effects_material
		# NodePath-typed exports assigned from the .tscn don't reliably
		# resolve in this project (see glint.gd's own GlintLight.body comment
		# for the same issue) -- wired directly here instead.
		_glint_transform.elana_sprites = [_sprite]
		_glint_transform.glint_sprite = $Glint/Sprite2D
		_glint_transform.elana_middle = Vector2(0, -5)
		_glint_transform.pixel_size = 1.0
		_glint_transform.elana_swings = [_scarf, _ponytail]
		_elana_fx.sprite = _sprite
		_scarf.sprite = _sprite
		_ponytail.sprite = _sprite
		# assets/level_up -- gain_xp() emits this once per call that crosses
		# at least one level (even several at once). She keeps full control;
		# this only spawns the effect, never pauses or stops her.
		GameData.level_up.connect(_on_game_data_level_up)
		# assets/elana_and_glint -- new per-move attack/plunge/movement art,
		# merged into the same SpriteFrames the old baked idle/walk/jump/dash
		# animations already live on. head_positions.json's per-frame scarf/
		# ponytail offsets are new entries added alongside whatever the old
		# animations already had in Swing.bob, not a replacement.
		ElanaMoveArt.setup(_sprite.sprite_frames)
		# assets/elana_new_moves_and_charges -- second wave, replaces/adds on
		# top of the above (sword/hammer/claw charge tiers, claw's air_down
		# and thrown-chain art, per-weapon jump/fall/wall/air-dash).
		ElanaNewMovesArt.setup(_sprite.sprite_frames)
		_idle_play_threshold = randf_range(8.0, 12.0)
		var _head_positions := _load_head_positions()
		_scarf.bob.merge(_head_positions)
		_ponytail.bob.merge(_head_positions)
	$Hitbox.area_entered.connect(_on_hitbox_area_entered)
	$Camera.position_smoothing_enabled = false
	$Camera.drag_vertical_enabled = true
	$Camera.drag_top_margin = 0.2
	$Camera.drag_bottom_margin = 0.2
	# Captured so _update_camera_lock() can restore them exactly once a boss
	# fight's bounds are no longer active, rather than hardcoding Godot's
	# "effectively unlimited" sentinel values.
	_default_camera_limit_left = $Camera.limit_left
	_default_camera_limit_top = $Camera.limit_top
	_default_camera_limit_right = $Camera.limit_right
	_default_camera_limit_bottom = $Camera.limit_bottom
	if GameData.use_default_spawn:
		GameData.use_default_spawn = false
		var spawn = get_tree().current_scene.get_node_or_null(GameData.default_spawn_id)
		if spawn:
			position = spawn.global_position
		else:
			position = spawn_point
	elif GameData.just_died:
		GameData.just_died = false
		position = GameData.respawn_position
	else:
		var spawn = get_tree().current_scene.get_node_or_null(GameData.spawn_point_id)
		if spawn:
			position = spawn.global_position
		else:
			position = spawn_point
	# assets/elana_new -- straightens the scarf/ponytail behind wherever she
	# actually landed above, not the scene file's pre-spawn position; swing.gd
	# has its own teleport safety net (snaps if moved >60px in one physics
	# tick) but this avoids even the one-frame flight-across-screen that'd
	# otherwise show first.
	_scarf.reset()
	_ponytail.reset()
	if GameData.pending_intro:
		GameData.pending_intro = false
		call_deferred("_start_intro_cutscene")
	_setup_body_effects()

# assets/level_up -- feet is the spot between her feet seen from elana while
# looking right (the README's own example numbers, confirmed against her
# real 46x27 frames and AnimatedSprite2D position of (8, 0)): the frame's
# body sits (-7.5, 10.5) off the frame's own center, so (8, 0) + (-7.5, 10.5)
# = (0.5, 10.5). LevelUpEffect mirrors feet.x itself off _sprite.flip_h.
func _on_game_data_level_up() -> void:
	if _sprite:
		LevelUpEffect.on(self, _sprite, Vector2(0.5, 10.5))

# assets/elana_and_glint/head_positions.json -- [x,y] per frame (or a single
# number for "up and down only", or null for "hide both"), keyed by the new
# animation names. Swing.bob already handles a plain number/Vector2/null
# entry on its own (see swing.gd's _top()) -- this just does the one JSON->
# Vector2 conversion its array values need.
func _load_head_positions() -> Dictionary:
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/elana_and_glint/head_positions.json"))
	# assets/elana_new_moves_and_charges -- same schema, second wave of
	# entries. Merged in with overwrite=true so it wins on the one shared key
	# (fist_punch_down) without needing the two files kept in sync by hand.
	var raw_new: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/elana_new_moves_and_charges/head_positions.json"))
	raw.merge(raw_new, true)
	# assets/intro_scene -- same schema again, the 15 new story_* poses.
	var raw_intro: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/intro_scene/elana/head_positions.json"))
	raw.merge(raw_intro, true)
	var out := {}
	for key in raw.keys():
		var converted: Array = []
		for f in raw[key]:
			converted.append(Vector2(f[0], f[1]) if f is Array else f)
		out[key] = converted
	return out

const OXYGEN_DRAIN_RATE: float = 12.0
const OXYGEN_REGEN_RATE: float = 30.0
const OXYGEN_DAMAGE_TICK: int = 3
const OXYGEN_DAMAGE_INTERVAL: float = 1.0
const OXYGEN_BAR_WIDTH: float = 30.0
const OXYGEN_BAR_HEIGHT: float = 4.0
var _oxygen_bar_root: Node2D
var _oxygen_bar_fill: ColorRect
var _oxygen_damage_timer: float = 0.0

# Same ColorRect Background+Fill bar pattern enemy HPBars already use,
# built the same "construct it in code" way as the other buff visuals above
# — just floating above Elana's head instead of over an enemy. Hidden by
# default; only shown while actually relevant (see _tick_oxygen()).
func _build_oxygen_bar() -> void:
	_oxygen_bar_root = Node2D.new()
	_oxygen_bar_root.position = Vector2(-15, -30)
	_oxygen_bar_root.z_index = 5
	_oxygen_bar_root.visible = false
	var bg = ColorRect.new()
	bg.size = Vector2(OXYGEN_BAR_WIDTH, OXYGEN_BAR_HEIGHT)
	bg.color = Color(0.1, 0.15, 0.2, 0.85)
	_oxygen_bar_root.add_child(bg)
	var fill = ColorRect.new()
	fill.size = Vector2(OXYGEN_BAR_WIDTH, OXYGEN_BAR_HEIGHT)
	fill.color = Color(0.35, 0.75, 1.0, 1.0)
	_oxygen_bar_root.add_child(fill)
	_oxygen_bar_fill = fill
	add_child(_oxygen_bar_root)

# Drains only while genuinely submerged (in water, not at the surface —
# treading at the surface still lets her breathe); regenerates otherwise.
# Deals periodic damage once fully depleted, same drowning-DOT shape as
# apply_player_burn/apply_player_poison.
func _tick_oxygen(delta: float) -> void:
	var submerged = _in_water and not _at_water_surface
	if submerged:
		GameData.oxygen = max(0.0, GameData.oxygen - OXYGEN_DRAIN_RATE * delta)
	else:
		GameData.oxygen = min(GameData.max_oxygen, GameData.oxygen + OXYGEN_REGEN_RATE * delta)
	_oxygen_bar_root.visible = submerged or GameData.oxygen < GameData.max_oxygen
	_oxygen_bar_fill.size.x = OXYGEN_BAR_WIDTH * (GameData.oxygen / GameData.max_oxygen)
	if GameData.oxygen <= 0.0:
		_oxygen_damage_timer -= delta
		if _oxygen_damage_timer <= 0.0:
			_oxygen_damage_timer = OXYGEN_DAMAGE_INTERVAL
			take_damage(OXYGEN_DAMAGE_TICK, false, null)
	else:
		_oxygen_damage_timer = 0.0

func _start_intro_cutscene() -> void:
	GameData.in_cutscene = true
	facing = 1
	GameData.glint_position_locked = true
	GameData.glint_lock_follows_facing = true
	HUD.show_skip_button()
	# assets/intro_scene -- she hasn't met him yet, and WALL_AND_GLINT below
	# reveals him itself once he "sneaks in" (his name must not show
	# anywhere before that either). The old wake/walk/wall-bump beats kept
	# below (not present in the new script) just play with him hidden.
	$Glint.visible = false

	HUD.show_dialogue(DialogueData.INTRO_PART1, false)
	await HUD.dialogue_finished
	if HUD.skip_requested:
		_finish_intro_cutscene()
		return

	# Scripted walk left for 1.5s — Glint (still dynamically locked, just
	# hidden) follows the facing change and ends up on Elana's right, behind
	# her, ready for WALL_AND_GLINT's reveal below.
	facing = -1
	GameData.cutscene_scripted_move = true
	var walk_time = 1.5
	while walk_time > 0.0 and not HUD.skip_requested:
		velocity.x = -MOVE_SPEED
		walk_time -= get_physics_process_delta_time()
		await get_tree().physics_frame
	velocity.x = 0.0
	GameData.cutscene_scripted_move = false
	if HUD.skip_requested:
		_finish_intro_cutscene()
		return

	HUD.show_dialogue(DialogueData.INTRO_PART2, false)
	await HUD.dialogue_finished
	if HUD.skip_requested:
		_finish_intro_cutscene()
		return

	# assets/intro_scene -- she's already facing the wall (wall_side = -1,
	# the way she just walked) close enough to touch it; WALL_AND_GLINT's
	# own touch_wall() re-affirms that same facing itself. No skip button of
	# its own (the new script has none) -- hidden for the whole run.
	HUD.hide_skip_button()
	# $Glint (the root) was hidden above; intro_scene.gd only ever toggles
	# its own child sprite's visibility (glint.visible=false at WALL_AND_
	# GLINT's own start, true again in glint_sneaks_in()) -- that has no
	# effect while the root stays hidden over it, so restore the root here
	# and let the child's own toggling actually show through.
	$Glint.visible = true
	await run_intro_scene(IntroScene.WALL_AND_GLINT)

	# run_intro_scene() already put the glint lock in the right state for the
	# gap before STONE_BEING (see its own comment) -- don't release it here.
	_finish_intro_cutscene(false)

# Single end-state applier — reached either by playing every beat above to
# its natural end, or by the skip button cutting in partway through (the
# skip paths never reached run_intro_scene() at all, so release_glint_lock
# gets them back to fully normal; the natural path passes false).
func _finish_intro_cutscene(release_glint_lock: bool = true) -> void:
	HUD.hide_skip_button()
	velocity.x = 0.0
	GameData.cutscene_scripted_move = false
	facing = 1
	if release_glint_lock:
		GameData.glint_lock_follows_facing = false
		GameData.glint_position_locked = false
	GameData.in_cutscene = false
	# assets/intro_scene -- guaranteed visible regardless of which path got
	# here (skip mid wake-up, or WALL_AND_GLINT's own natural end already
	# revealed him) -- never left stuck hidden.
	$Glint.visible = true

# ── assets/intro_scene: shared runner for WALL_AND_GLINT, STONE_BEING and
# DEEP_HOLE ───────────────────────────────────────────────────────────────
# Owns the cutscene lock and Glint's follow-pause for the whole run, same
# pattern the old stone_being.gd cutscene used. stone is only needed for
# STONE_BEING/DEEP_HOLE (his picture, for speaker position and touch_stone()/
# peek()). intro_scene.gd places Glint itself every frame once locked this
# way (see glint.gd's _update_locked_position()) and isn't told to do
# anything special with her current weapon — she starts "fist" (unarmed) by
# default at this point in a fresh game regardless.
#
# One IntroScene child, made on first use and kept rather than made fresh
# per call — it caches its own StoneFace the first time a stone is passed
# in (run()'s own "if _face == null" check) and re-adds a duplicate overlay
# on top of the rock otherwise, since STONE_BEING and DEEP_HOLE share the
# same stone but are two separate calls, often minutes apart.
var _intro_scene: IntroScene
var _intro_scene_driving_sprite: bool = false

func run_intro_scene(scene: Array, stone: Sprite2D = null) -> void:
	GameData.in_cutscene = true
	GameData.glint_position_locked = true
	GameData.glint_lock_follows_facing = false
	if _intro_scene == null:
		_intro_scene = IntroScene.new()
		_intro_scene.elana = self
		_intro_scene.sprite = _sprite
		# the node with glint_sprite.gd (play()/frame/hframes/texture/flip_h),
		# not the root Glint node -- his position stays driven by glint.gd's
		# own _process() on the root the whole time, untouched by this.
		_intro_scene.glint = $Glint/Sprite2D
		# assets/intro_scene/README.md -- "she has no weapon in these scenes";
		# bare idle_normal/walk (no weapon in hand) rather than GameData.
		# current_weapon's own idle_<weapon>/walk_<weapon> art, regardless of
		# whatever weapon she actually has equipped.
		_intro_scene.idle_anim = &"idle_normal"
		_intro_scene.walk_anim = &"walk"
		_intro_scene.pixel_size = 1.0
		_intro_scene.turn = func(dir: int): facing = dir
		_intro_scene.flash = _intro_flash
		_intro_scene.grant.connect(_on_intro_grant)
		add_child(_intro_scene)
	_intro_scene.stone = stone
	_intro_scene.say = _intro_say.bind(stone)
	# assets/intro_scene -- unlike WALL_AND_GLINT/STONE_BEING, DEEP_HOLE's own
	# run() never repositions him at its start; it just snapshots wherever he
	# already is as its fixed _spot for the whole scene. In the gap before it,
	# the dynamic lock above holds him in the close "posed in front of her
	# face" pose (see glint.gd's _update_locked_position()) -- frozen there
	# for the entire scene if left alone, overlapping her head throughout.
	# Ease him to his normal beside-her spot first so DEEP_HOLE snapshots that
	# instead -- glint_lock_follows_facing is already false at this point (set
	# just above), so _update_locked_position() is a no-op and nothing fights
	# this tween while it runs.
	if scene == IntroScene.DEEP_HOLE:
		var _glint_target: Vector2 = $Glint.natural_hover_global(self)
		if $Glint.global_position.distance_to(_glint_target) > 1.0:
			var _glint_tween := create_tween()
			_glint_tween.tween_property($Glint, "global_position", _glint_target, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			await _glint_tween.finished
	# _update_sprite() runs every frame regardless of in_cutscene (it only
	# gates input there) and would stomp the "story_*" poses the instant
	# intro_scene.gd sets them with her normal idle/walk pick -- this is the
	# only thing that stops it for the run's duration.
	_intro_scene_driving_sprite = true
	await _intro_scene.run(scene)
	_intro_scene_driving_sprite = false
	# assets/intro_scene -- DEEP_HOLE is the last of the three scenes; only
	# then does he actually go back to normal. WALL_AND_GLINT and STONE_BEING
	# leave the lock on but switch it to "dynamic" (the same follow-her mode
	# _start_intro_cutscene()'s own kept wake-up beats already use) so he
	# keeps tracking her normally through the real exploration in between,
	# instead of _update_position() picking him up from wherever this scene's
	# own choreography left him and snapping him partway back to his usual
	# spot beside her.
	if scene == IntroScene.DEEP_HOLE:
		GameData.glint_lock_follows_facing = false
		GameData.glint_position_locked = false
	else:
		GameData.glint_lock_follows_facing = true
	GameData.in_cutscene = false

# "Stone Being" gets a speaker_nodes entry (for the dialogue box's point-at
# position) whenever one is running; "Elana" and anything else fall back to
# HUD.show_dialogue()'s own "player" group lookup.
func _intro_say(who: String, text: String, stone: Node) -> void:
	# assets/intro_scene/README.md "Story glow" -- the gold outline turns on
	# right at this exact line and stays on until _intro_flash() below stops
	# it, persisting through however long the player takes to read it.
	if who == "Elana" and text == "Wait, what's happening?!":
		trigger_story_glow()
		$Glint.trigger_story_glow()
	var speaker_nodes := {}
	if stone:
		speaker_nodes["Stone Being"] = stone
	HUD.show_dialogue([{"speaker": who, "text": text}], false, speaker_nodes)
	await HUD.dialogue_finished

# Not awaited by intro_scene.gd's power_bursts() (it fires the burst/flash
# together, not one after the other) -- stopping the glow here, before
# HUD.flash_screen()'s own tween starts, is what makes it end "until the
# flash" rather than a frame or two late.
func _intro_flash() -> void:
	stop_story_glow()
	$Glint.stop_story_glow()
	HUD.flash_screen(0.3)

# "power"/"weapon" -- nothing to unlock yet in the game at either moment
# (per assets/intro_scene/README.md: "If power or weapon has nothing to
# unlock in the game, ignore it") -- received_stone_being_power (HUD/
# attack gate) is set once the whole STONE_BEING scene naturally ends
# instead, same as the old cutscene's _finish_cutscene() did.
func _on_intro_grant(what: String) -> void:
	if what == "air_dash":
		GameData.air_dash_enabled = true

# assets/mine_decor's apple.gd calls this on whatever's in player_group when
# eaten -- same heal idiom used everywhere else (lifesteal, regen, Last
# Stand), never above max_hp.
func heal_part(part: float) -> void:
	GameData.hp = min(GameData.max_hp, GameData.hp + int(GameData.max_hp * part))

func _let_go_ladder() -> void:
	is_climbing = false
	if _ladder and is_instance_valid(_ladder):
		remove_collision_exception_with(_ladder.top_floor())
	_ladder = null

func take_damage(amount = 10, is_elemental: bool = false, attacker: Node = null, element: String = ""):
	if _is_dead or is_dodging:
		return
	if GameData.dodge_chance > 0.0 and randf() < GameData.dodge_chance:
		GameData.spawn_float_text("DODGE", global_position, Color(0.7, 0.85, 1.0))
		return
	# Manual block — costs Glint HP same as landing a hit, whether or not the
	# weapon's actually been swung. No weapon (fist) or no HP left = no block.
	if is_blocking and GameData.current_weapon != "fist" and GameData.glint_hp > 0.0:
		GameData.glint_take_hit(GameData.get_weapon_hit_cost(false))
		if GameData.check_weapon_depletion():
			_play_weapon_depleted_glint()
		GameData.spawn_float_text("BLOCKED", global_position, Color(0.55, 0.8, 1.0))
		return
	if GameData.hollowscale_unlocked and GameData.hollowscale_cooldown <= 0.0:
		GameData.hollowscale_cooldown = GameData.HOLLOWSCALE_RECHARGE
		if _hollowscale:
			_hollowscale.break_shell()
		GameData.spawn_float_text("BLOCKED", global_position, Color(0.85, 0.75, 0.35))
		return
	_iron_body_timer = 0.0
	_idle_timer = 0.0
	_idle_normal_active = false
	# assets/mine_decor's ladder.gd README: "If she gets hit or stunned, she
	# lets go." A hit that gets here always lands (dodge/block already
	# returned above), so always let go, not just when is_stunned ends up
	# true below -- a non-stun-inflicting hit should still knock her off.
	if is_climbing:
		_let_go_ladder()
	var reduced_amount = float(amount) * (1.0 - GameData.damage_reduction_skill)
	if is_elemental:
		var resist = GameData.get_elemental_resist_for(element) if element != "" else GameData.elemental_resist
		if resist > 0.0:
			reduced_amount *= (1.0 - resist)
	# Ant Queen's death reward — halves damage from anything tagged
	# "hazards" (spikes, vine thorns, Hollowfang's falling rocks, future
	# floor spikes), stacking multiplicatively with the elemental-resist
	# reduction above like every other reduction here does.
	if GameData.ant_queen_defeated and attacker != null and attacker.is_in_group("hazards"):
		reduced_amount *= (1.0 - GameData.HAZARD_DAMAGE_REDUCTION)
	var final_damage = GameData.calc_damage(reduced_amount, float(GameData.get_defense()))
	# Bulwark — reflect to actual attacking enemies only. Environmental hazards
	# (vine gates, spikes, magma tiles, ice geysers/walls) deal contact damage
	# too but aren't attackers, so they're excluded via the "enemies" group.
	if GameData.bulwark_pct > 0.0 and attacker != null and attacker.is_in_group("enemies"):
		var reflect_dmg: int = max(1, int(float(final_damage) * GameData.bulwark_pct))
		attacker.on_hit(-attacker.direction, reflect_dmg, true, self)
	# Life Barrier — 90% flat damage reduction while held (right-click + Heal
	# Herb), not an absorb pool, so it never depletes on its own.
	if _life_barrier_active:
		final_damage = max(1, int(ceil(float(final_damage) * 0.10)))
		if attacker is Node2D:
			_life_barrier_visual.take_hit(attacker.global_position)
	# Passive shield (iron_body + overheal) absorbs next
	if GameData.passive_shield_hp > 0.0:
		var absorbed = min(GameData.passive_shield_hp, float(final_damage))
		var component_total = _overheal_shield_hp + _iron_body_shield_hp
		var component_drain = component_total - max(0.0, GameData.passive_shield_hp - absorbed)
		if component_total > 0.0:
			_iron_body_shield_hp = max(0.0, _iron_body_shield_hp - component_drain * (_iron_body_shield_hp / component_total))
			_overheal_shield_hp = max(0.0, _overheal_shield_hp - component_drain * (_overheal_shield_hp / component_total))
		GameData.passive_shield_hp = min(float(GameData.max_hp), _overheal_shield_hp + _iron_body_shield_hp)
		var remaining = final_damage - int(absorbed)
		GameData.spawn_damage_number(int(absorbed), global_position, Color(0.9, 0.85, 0.2))
		if remaining <= 0:
			return
		final_damage = remaining
	GameData.hp -= final_damage
	GameData.spawn_damage_number(final_damage, global_position, Color.RED)
	# Only "big" hits shake — chip damage stays quiet. Scales with how much
	# of her max HP it took, so a near-lethal hit shakes harder than one
	# that's merely above the threshold.
	if float(final_damage) >= float(GameData.max_hp) * 0.08:
		add_camera_trauma(clamp(float(final_damage) / float(GameData.max_hp), 0.3, 0.8))
	GameData.hitstop()
	# Last Stand — trigger at ≤30% HP if off cooldown
	if GameData.last_stand_heal_pct > 0.0 and GameData.last_stand_cd <= 0.0 and GameData.hp > 0 and GameData.hp <= GameData.max_hp * 0.30:
		var heal = int(GameData.max_hp * GameData.last_stand_heal_pct)
		GameData.hp = min(GameData.max_hp, GameData.hp + heal)
		GameData.last_stand_cd = 300.0
		GameData.spawn_damage_number(heal, global_position, Color(0.2, 1.0, 0.4))
	if GameData.hp <= 0:
		die()
		return
	if _sprite_effects_material != null:
		_sprite_effects_material.set_shader_parameter("flash_amount", 1.0)
	HUD.flash_damage_vignette()
	await get_tree().create_timer(0.3).timeout
	if _sprite_effects_material != null:
		_sprite_effects_material.set_shader_parameter("flash_amount", 0.0)
	if not _blood_fury_active and not _life_barrier_active:
		_update_status_tint()

func die():
	if _is_dead:
		return
	_is_dead = true
	Engine.time_scale = 1.0
	GameData.reset_boss_camera()
	# assets/glint — never leaves a glow/transform animation running into the
	# death screen or the reloaded scene (die() always ends in a full scene
	# reload — see load_and_prepare_respawn()/change_scene_to_file below —
	# which would discard it anyway, but this covers the frame or two before
	# that actually happens).
	_glint_transform.cancel()
	# Freezes her (movement/input) for the wait — die() already clears this
	# as part of its normal cleanup right after, so nothing extra to reset.
	GameData.in_cutscene = true
	# Also pauses the whole tree — show_death_screen() previously only froze
	# Elana (via in_cutscene) while every enemy/hazard/timer kept fully
	# simulating for however long the death screen was up. Confirmed bug:
	# an enemy dying from a DoT tick (or any other GameData-mutating event)
	# during that wait would have its state silently discarded the instant
	# GameData.load_and_prepare_respawn() below rewinds everything to the
	# last save — XP/kill-credit/flags like ant_queen_defeated could be lost
	# even though they genuinely happened in this session. Same get_tree().
	# paused pattern hud.gd's options menu already uses; HUD is process_mode
	# ALWAYS so the death screen's own input handling keeps working while
	# paused.
	get_tree().paused = true
	await HUD.show_death_screen()
	get_tree().paused = false
	GameData.clear_combat_stacks()
	GameData.glint_scouting = false
	GameData.glint_scout_returning = false
	GameData.in_cutscene = false
	GameData.cutscene_scripted_move = false
	GameData.glint_position_locked = false
	HUD.hide_prompt()
	# Don't reveal the HUD on a mid-prologue death — she hasn't received the
	# Stone Being's power yet, so it should stay hidden through the respawn.
	if GameData.received_stone_being_power:
		HUD.set_hud_visible(true)
	is_stunned = false
	is_frozen = false
	is_shocked = false
	stun_timer = 0.0
	slow_timer = 0.0
	slow_factor = 1.0
	burn_ticks_remaining = 0
	GameData.hollowscale_cooldown = 0.0
	GameData.danger_sense_cooldown = 0.0
	_update_status_tint()
	# Death now rolls everything back to the last Ritual Node save (XP,
	# inventory, room_state/kills, HP as it was at that save — not forced
	# to full) instead of just relocating with whatever live state she had
	# when she died. Same load_and_prepare_respawn() helper title_screen.gd's
	# Continue uses.
	if GameData.load_and_prepare_respawn():
		HUD.refresh_slots()
		HUD.set_hud_visible(GameData.received_stone_being_power)
		# Routed through loading_screen.tscn instead of a direct
		# change_scene_to_file() — same reason title_screen.gd's Continue/New
		# Game do: that call is synchronous and blocks on the full_map.tscn
		# load+instantiate with zero feedback, the loading screen threads it.
		# Deferred here (unlike title_screen.gd's own call) since this fires
		# mid-physics-frame from die(), not from a button press.
		get_tree().change_scene_to_file.call_deferred("res://loading_screen.tscn")
	else:
		# No save yet (died before ever reaching a Ritual Node) — nothing to
		# roll back to, so fall back to the original live-state respawn.
		# (HUD visibility already handled by the check earlier in this function.)
		GameData.hp = GameData.max_hp
		if GameData.respawn_scene != "":
			GameData.just_died = true
			get_tree().change_scene_to_file.call_deferred(GameData.respawn_scene)
		else:
			GameData.use_default_spawn = true
			get_tree().change_scene_to_file.call_deferred(GameData.default_scene)

# Public interface for observers (Glint) — avoids them re-deriving attack state
func is_swinging() -> bool:
	return is_attacking or is_plunge_attacking

# ── Player status effects — mirrors base_enemy.gd's pattern ─────────────────
# Freeze is Stun with extras (velocity zeroed, tint, longer duration), same
# shared-flag relationship enemies already use. Dodge i-frames block all of
# these, same rule as incoming damage.

func apply_stun(duration: float) -> void:
	if is_dodging:
		return
	is_stunned = true
	stun_timer = max(stun_timer, duration)

# Not merged with apply_stun's min/max pattern — a fresh knockback should
# always take over cleanly (e.g. Charger's dash), not blend with whatever
# velocity/timer was already active.
func apply_knockback(vec: Vector2, duration: float = 0.3, ignore_gravity: bool = false) -> void:
	if is_dodging:
		return
	# Rejected here, not just cleaned up after the fact — every knockback
	# source in the game (hazards, boss attacks, drags) funnels through this
	# one function, so validating the vector right at the point it's about
	# to become real velocity stops a bad caller (e.g. a knockback direction
	# computed via .normalized() on a near-zero vector, or a degenerate
	# collision producing NaN/Inf) from ever reaching global_position at
	# all, instead of only detecting the damage afterward.
	if not (is_finite(vec.x) and is_finite(vec.y)):
		return
	# Set velocity directly, once, here — not every frame in _physics_process
	# — so gravity (added there each frame below) actually accumulates onto
	# it into a real parabola instead of being reset to the same constant
	# base every tick. ignore_gravity opts out of that entirely — for a
	# precise drag toward an exact target (apply_drag_stun()) rather than a
	# toss, any accumulated gravity corrupts the constant velocity the caller
	# deliberately computed to land exactly on target, cutting it short.
	velocity = vec
	_knockback_timer = duration
	_knockback_ignores_gravity = ignore_gravity

# Physically drags Elana toward target over drag_duration — reuses the same
# _knockback_timer-driven movement path apply_knockback() does, so
# move_and_slide()'s own wall-collision handling applies naturally (unlike a
# raw position tween, which has no collision awareness at all and would
# drag her straight through terrain). If she ends up pressed against a wall
# once the drag finishes, she's pinned fully in place (apply_freeze — no
# gravity, no sliding) for whatever's left of total_stun_duration instead of
# just falling through a normal stun — used by Hollowfang's Eject Spikes so
# getting dragged into a wall reads as an actual pin, not a stopped shove.
func apply_drag_stun(target: Vector2, drag_duration: float, total_stun_duration: float) -> void:
	if is_dodging:
		return
	is_stunned = true
	stun_timer = max(stun_timer, total_stun_duration)
	var drag_vec: Vector2 = (target - global_position) / drag_duration
	apply_knockback(drag_vec, drag_duration, true)
	await get_tree().create_timer(drag_duration).timeout
	if not is_instance_valid(self):
		return
	if is_on_wall():
		apply_freeze(max(0.0, total_stun_duration - drag_duration))

func apply_freeze(duration: float) -> void:
	if is_dodging:
		return
	is_stunned = true
	is_frozen = true
	stun_timer = max(stun_timer, duration)
	velocity = Vector2.ZERO
	_update_status_tint()

# 2026-09-05, user explicit: shock now kills momentum too, not just input —
# previously identical to apply_stun() (is_stunned blocking direction/jump/
# attack naturally hard-stopped horizontal movement, but left vertical
# velocity untouched so a fall/jump arc kept playing out uninterrupted).
# Deliberately a ONE-TIME zero here, not apply_freeze()'s per-frame
# suspension — this only kills whatever momentum she had at the instant of
# the hit; gravity resumes normally the very next frame, so a mid-air shock
# still falls afterward, it just loses its prior speed first instead of
# smoothly carrying it through. Freeze remains the only status that
# suspends her in place for its whole duration.
func apply_shock(duration: float) -> void:
	if is_dodging:
		return
	if _is_immune_to_status_element("elec"):
		return
	velocity = Vector2.ZERO
	is_stunned = true
	is_shocked = true
	stun_timer = max(stun_timer, duration)

# Matching herb grants full immunity to its element's specific status effect
# (burn/frost-slow/shock) — damage itself is untouched by this, still
# reduced the same way it always was via GameData.get_elemental_resist_for()
# inside take_damage(); this only ever blocks the non-damage side effect.
# apply_slow() also carries plenty of non-frost callers (Danger Sense,
# Pollen Puffer, generic slow hazards) — those pass no element at all and
# are never affected by this.
func _is_immune_to_status_element(element: String) -> bool:
	if GameData.active_herb == null:
		return false
	match element:
		"fire":
			return GameData.active_herb.item_id == "herbElementalFire"
		"frost":
			return GameData.active_herb.item_id == "herbElementalFrost"
		"elec":
			return GameData.active_herb.item_id == "herbElementalElec"
	return false

# source: whatever's holding her (Ceiling Grabber, etc.) — her position gets
# pinned to source.global_position + offset every physics frame until
# release_trap() is called. Also sets is_stunned (blocks jump/dodge/normal
# movement input the same as any other stun) but attacking is untouched —
# escaping a trap by fighting back is the whole point, unlike a plain stun.
func apply_trap(source: Node, offset: Vector2 = Vector2.ZERO) -> void:
	if is_dodging:
		return
	is_stunned = true
	is_trapped = true
	_trap_anchor = source
	_trap_offset = offset

# Explicit release, not a timer — how long a trap lasts is entirely up to
# whatever's holding her (breaking free, or it dying), not a fixed duration
# like stun/freeze/shock.
func release_trap() -> void:
	is_trapped = false
	is_stunned = false
	_trap_anchor = null

func apply_slow(factor: float, duration: float, element: String = "") -> void:
	if is_dodging:
		return
	# element is only ever passed by genuinely frost-sourced callers (Frost
	# Beam, Ice Wisp, Ice Plant Spitter's frost_bolt, ice_trail_patch) — the
	# many non-elemental callers (Danger Sense, Pollen Puffer, generic slow
	# hazards) pass nothing, so they're never touched by frost immunity.
	if element != "" and _is_immune_to_status_element(element):
		return
	slow_factor = min(slow_factor, factor)
	slow_timer = max(slow_timer, duration)
	_update_status_tint()

# Same min-factor/max-duration merge as apply_slow — makes jumps weaker
# (multiplied into JUMP_VELOCITY alongside GameData.jump_mult at every jump
# site) instead of just horizontal movement, so a heavy-feeling effect like
# Pollen Puffer's cloud can drag down mobility in both axes.
func apply_jump_weight(factor: float, duration: float) -> void:
	if is_dodging:
		return
	jump_weight_factor = min(jump_weight_factor, factor)
	jump_weight_timer = max(jump_weight_timer, duration)

func apply_player_burn(damage_per_tick: int, ticks: int = 5) -> void:
	if is_dodging:
		return
	# Standing in water douses it before it ever catches — same "wet =
	# fireproof" logic Frost Beam's water-freeze interaction already relies
	# on WaterCheck for elsewhere.
	if _in_water:
		return
	if _is_immune_to_status_element("fire"):
		return
	burn_damage = max(burn_damage, damage_per_tick)
	burn_ticks_remaining = max(burn_ticks_remaining, ticks)
	# Only (re)start the tick countdown on a fresh application (nothing
	# already burning) — a source that reapplies every frame (e.g. an aura)
	# would otherwise reset this to 1.0 every single frame, and the
	# countdown could never actually reach 0 to deal damage.
	if burn_tick_timer <= 0.0:
		burn_tick_timer = 1.0

# Separate DOT track from burn (not merged) so an area effect like Pollen
# Puffer's cloud can reapply it every frame with a short tick count — it
# naturally decays out within ~1s of leaving the cloud instead of needing
# explicit removal code, same trick apply_slow already relies on.
func apply_player_poison(damage_per_tick: int, ticks: int = 5) -> void:
	if is_dodging:
		return
	poison_damage = max(poison_damage, damage_per_tick)
	poison_ticks_remaining = max(poison_ticks_remaining, ticks)
	# Same guard as apply_player_burn — only (re)start the countdown on a
	# fresh application, not every frame a continuously-reapplying source
	# (Pollen Puffer's cloud) calls this.
	if poison_tick_timer <= 0.0:
		poison_tick_timer = 1.0

func _update_status_tint() -> void:
	var color = Color.WHITE
	if _story_glow_active:
		color = Color(1.4, 1.2, 0.5)
	elif is_frozen:
		color = Color(0.4, 0.75, 1.0)
	# Shocked/burnt now tint too — previously had zero visual feedback at
	# all, unlike frozen/slow. Ordered above slow (control-affecting
	# statuses read as more urgent than a movement debuff) and burnt above
	# slow too (an active DoT is more urgent than a movement debuff), same
	# elif-chain "first match wins" pattern already established here.
	elif is_shocked:
		color = Color(1.0, 0.95, 0.3)
	elif burn_ticks_remaining > 0:
		color = Color(1.0, 0.55, 0.25)
	elif slow_timer > 0.0:
		color = Color(0.75, 0.88, 1.0)
	elif GameData.passive_shield_hp > 0.0:
		color = Color(0.82, 0.82, 0.88)
	if _sprite:
		_sprite.modulate = color

# Public — cutscenes (e.g. the Stone Being's power grant) trigger a gold glow
# on Elana's sprite that persists until explicitly stopped (e.g. right before
# a flash-of-light beat), without fighting the per-frame status tint.
func trigger_story_glow() -> void:
	_story_glow_active = true

func stop_story_glow() -> void:
	_story_glow_active = false
	_update_status_tint()
	if _sprite_effects_material != null:
		_sprite_effects_material.set_shader_parameter("glow_outline_alpha", 0.0)

# Standing still (on floor, near-zero horizontal velocity) while on_web_tile
# is what "standing still" means here — this one check naturally covers
# both stated ways to break free (walking moves velocity.x off zero,
# jumping leaves is_on_floor()), no separate input-polling needed.
# webBridge tiles bypass this "standing still" requirement entirely
# (2026-08-22, user request, see on_web_bridge_tile's own comment) -- wrap
# builds continuously the whole time she's in contact with one, walking
# across it doesn't pause or reset it, only leaving the tile does.
# Once fully engulfed (web_wrap >= 1.0), walking/jumping no longer breaks it
# at all (2026-08-22, user request) -- skips the reset-on-movement check
# entirely and just holds at 1.0 until heavy_attack() zeroes it instead.
func _tick_web_wrap(delta: float) -> void:
	if web_wrap < 1.0:
		if on_web_bridge_tile:
			_web_still_timer = 0.0
			web_wrap = min(1.0, web_wrap + delta / WEB_WRAP_RAMP_TIME)
		else:
			var standing_still: bool = on_web_tile and is_on_floor() and abs(velocity.x) < 1.0
			if standing_still:
				_web_still_timer += delta
				if _web_still_timer >= WEB_STILL_THRESHOLD:
					web_wrap = min(1.0, web_wrap + delta / WEB_WRAP_RAMP_TIME)
			else:
				_web_still_timer = 0.0
				web_wrap = 0.0
	# Rising white coating visual (2026-08-22, user request: "a rising white
	# transparent thing that would eventually cover elana") — see
	# elana_sprite_effects.gdshader's web_wrap_amount uniform.
	if _sprite_effects_material != null:
		_sprite_effects_material.set_shader_parameter("web_wrap_amount", web_wrap)

func _tick_status_effects(delta: float) -> void:
	_tick_web_wrap(delta)
	_update_status_tint()
	if _story_glow_active:
		# assets/intro_scene -- steady, not pulsing: story_power.gd already
		# carries its own rich glow/particle visuals during the power moment,
		# a flat sine pulse underneath would just fight it. The only caller
		# left (elana.gd's own run_intro_scene()) wants a plain steady glow.
		if _sprite_effects_material != null:
			_sprite_effects_material.set_shader_parameter("glow_outline_alpha", 1.0)
	if stun_timer > 0.0:
		stun_timer -= delta
		if stun_timer <= 0.0:
			is_stunned = false
			is_frozen = false
			is_shocked = false
			_update_status_tint()
	if slow_timer > 0.0:
		slow_timer -= delta
		if slow_timer <= 0.0:
			slow_factor = 1.0
			_update_status_tint()
	if jump_weight_timer > 0.0:
		jump_weight_timer -= delta
		if jump_weight_timer <= 0.0:
			jump_weight_factor = 1.0
	if burn_ticks_remaining > 0:
		burn_tick_timer -= delta
		if burn_tick_timer <= 0.0:
			burn_tick_timer = 1.0
			burn_ticks_remaining -= 1
			GameData.hp -= burn_damage
			GameData.spawn_float_text(str(burn_damage), global_position, Color(1.0, 0.45, 0.05))
			if _sprite:
				_sprite.modulate = Color(1.5, 0.5, 0.3)
				await get_tree().create_timer(0.15).timeout
				if is_instance_valid(self):
					_update_status_tint()
			if GameData.hp <= 0:
				burn_ticks_remaining = 0
				die()
	if poison_ticks_remaining > 0:
		poison_tick_timer -= delta
		if poison_tick_timer <= 0.0:
			poison_tick_timer = 1.0
			poison_ticks_remaining -= 1
			GameData.hp -= poison_damage
			GameData.spawn_float_text(str(poison_damage), global_position, Color(0.6, 0.9, 0.3))
			if _sprite:
				_sprite.modulate = Color(0.6, 1.2, 0.4)
				await get_tree().create_timer(0.15).timeout
				if is_instance_valid(self):
					_update_status_tint()
			if GameData.hp <= 0:
				poison_ticks_remaining = 0
				die()
	# Blood Fury's ×2 damage isn't free — it burns her own HP while active
	if _blood_fury_active:
		GameData.hp -= GameData.max_hp * 0.015 * delta
		if GameData.hp <= 0:
			die()

func _on_hitbox_area_entered(area):
	if area.name == "Hurtbox" and (is_attacking or is_plunge_attacking):
		var enemy = area.get_parent()
		if enemy in _hit_this_swing:
			return
		_hit_this_swing.append(enemy)
		# 2026-12-23, user explicit: "it should only unlock when hit
		# successful, air or ground. as long as successful" -- Chain Claw's
		# 4-Base-hits-before-variety gate now counts a landed hit here
		# (first hit of the swing, ground or air alike), not a swing
		# attempt at attack()'s own start like before. While still gated
		# (streak < 4), both _pick_ground_variety() and _pick_air_variety()
		# force Base, so any hit landed during this phase is guaranteed to
		# already be a Base hit -- no extra variety check needed here.
		if GameData.current_weapon == "chain_claw" and _chain_claw_base_streak < CHAIN_CLAW_HITS_BEFORE_VARIETY and _hit_this_swing.size() == 1:
			_chain_claw_base_streak += 1
		var dmg = _melee_base_damage()
		if is_heavy_attack:
			dmg = int(dmg * GameData.weapon_heavy_multiplier)
		if is_plunge_attacking:
			dmg = int(dmg * PLUNGE_DESCENT_MULT)
		# Attack-variety damage multiplier (light attacks only, folded in
		# before the heavy/plunge multipliers above would ever apply
		# alongside it -- those are mutually exclusive with variety anyway
		# since heavy/plunge aren't part of this rotation at all).
		var _is_light_variety_swing: bool = not is_heavy_attack and not is_plunge_attacking
		if _is_light_variety_swing:
			dmg = int(float(dmg) * _get_variety_damage_mult())
		if GameData.berserker_mult > 0.0 and GameData.hp <= GameData.max_hp * 0.40:
			dmg = int(float(dmg) * (1.0 + GameData.berserker_mult))
		dmg = _apply_glint_weapon_bonuses(dmg, enemy)
		enemy.on_hit(facing, dmg, false, self)
		# Attack-variety knockback override (light attacks only -- heavy
		# and plunge aren't part of this rotation). on_hit() above already
		# set the weapon's own default _pending_knockback synchronously
		# (hit_handler.gd's on_hit() writes it before its first await, so
		# it's already landed by the time this line runs) -- overwriting it
		# here replaces that default with the variety's own vector instead
		# of stacking on top of it, UNLESS the variety is delayed (sword/
		# hammer's literal-upward Swing Down), in which case the default
		# stays for now and the override lands KNOCKUP_DELAY later instead.
		# .set() instead of a direct write since not every on_hit() target
		# declares this field (voltangler_lantern.gd's own on_hit() doesn't,
		# for instance) -- same safety hit_handler.gd's own juggle-float
		# arming already relies on.
		if _is_light_variety_swing and is_instance_valid(enemy) and enemy.get("hp") != null and enemy.hp > 0:
			var variety_knockback: Vector2 = Vector2.INF
			var knockback_delay: float = 0.0
			# 2026-09-07, user explicit: "lets name this knockup_special_
			# float. applied to only[:] fist/sword/chain claw/spear/
			# warhammer swing up, sword heavy" -- base_enemy.gd otherwise
			# has no way to tell WHICH attack caused a given upward
			# knockback, only the vector itself, so every upward hit
			# (including a plain weapon's own base knockback_y) was
			# triggering the floaty arc. This tag opts specific attacks in
			# explicitly; always set (true or false) below so a stale
			# `true` from an earlier qualifying hit can never leak into a
			# later non-qualifying one.
			var is_special_float: bool = false
			if _current_swing_is_air:
				match _current_air_variety:
					AirAttackVariety.SLAM_DOWN:
						variety_knockback = SLAM_DOWN_KNOCKBACK
						# 2026-12-23, user explicit: "when air slam down in
						# chain claw, have elana dash down as well" + "does
						# the plunge attack at landing too" -- reuses the
						# existing plunge-attack mechanic wholesale instead
						# of building a parallel dash system: _start_plunge()
						# already does "fall fast at PLUNGE_SPEED_CHAIN,
						# land, trigger _on_plunge_land()'s AOE damage"
						# exactly. Deferred a frame since this fires from
						# inside the hit handler while attack()'s own
						# coroutine for THIS swing is still finishing up --
						# starting the plunge state immediately here would
						# have it fighting attack()'s own is_attacking/
						# _hit_this_swing bookkeeping for the same swing.
						if GameData.current_weapon == "chain_claw":
							call_deferred("_start_plunge")
					AirAttackVariety.AIR_THRUST:
						# 2026-12-23, user explicit: "remove the knockback on
						# the air thrust" -- it was fighting the attach-to-
						# front-edge snap right below (enemy gets teleported
						# in front of her, then immediately shoved away by
						# this same hit's own knockback). Explicit zero, not
						# left unset -- unset would fall back to the
						# weapon's own default knockback instead of truly
						# having none.
						variety_knockback = Vector2.ZERO
			else:
				match GameData.current_weapon:
					"fist":
						match _current_attack_variety:
							GroundAttackVariety.SWING_UP:
								variety_knockback = FIST_SWING_UP_KNOCKBACK
								is_special_float = true
							GroundAttackVariety.SWING_DOWN:
								variety_knockback = Vector2(facing * FIST_SWING_DOWN_KNOCKBACK, 0.0)
					"sword":
						match _current_attack_variety:
							GroundAttackVariety.SWING_UP:
								variety_knockback = Vector2(0.0, -SWORD_SWING_UP_KNOCKUP)
								is_special_float = true
							GroundAttackVariety.SWING_DOWN:
								variety_knockback = Vector2(0.0, -SWORD_SWING_DOWN_KNOCKUP)
								knockback_delay = KNOCKUP_DELAY
							GroundAttackVariety.SWEEP:
								var away_dir: float = sign(enemy.global_position.x - global_position.x)
								if away_dir == 0.0:
									away_dir = float(facing)
								variety_knockback = Vector2(away_dir * SWORD_SWEEP_KNOCKBACK, 0.0)
							GroundAttackVariety.GROUND_THRUST:
								variety_knockback = Vector2(facing * SWORD_GROUND_THRUST_KNOCKBACK, 0.0)
					"chain_claw":
						match _current_attack_variety:
							GroundAttackVariety.SWING_UP:
								variety_knockback = Vector2(facing * CHAIN_CLAW_SWING_UP_KNOCKBACK, -CHAIN_CLAW_SWING_UP_KNOCKUP)
								is_special_float = true
								# Elana rises with the hit too -- guarded so a
								# hitbox that somehow catches more than one
								# enemy this swing only launches her once.
								if not _self_rise_applied_this_swing:
									_self_rise_applied_this_swing = true
									# Normal gravity on the way up (a plain velocity
									# assignment arcs her like a jump) -- the peak
									# gets a flat hang instead, see
									# _physics_process()'s own comment and
									# CHAIN_CLAW_RISE_HANGTIME.
									velocity.y = -CHAIN_CLAW_SWING_UP_SELF_RISE
									_chain_claw_rise_watching = true
									# User explicit: "disable attack for 0.2
									# seconds after swing up" -- a plain lock
									# timer checked alongside the other
									# attack-input gates, doesn't touch
									# is_attacking itself (that's still owned
									# by the normal windup/cooldown pacing).
									_chain_claw_rise_lock_timer = CHAIN_CLAW_RISE_LOCK_DURATION
							GroundAttackVariety.SWEEP:
								var cc_away: float = sign(enemy.global_position.x - global_position.x)
								if cc_away == 0.0:
									cc_away = float(facing)
								var half_width: float = (GameData.weapon_hitbox_size.x * SWEEP_HITBOX_WIDTH_MULT) * 0.5
								var t: float = clamp(abs(enemy.global_position.x - global_position.x) / max(1.0, half_width), 0.0, 1.0)
								var mag: float = lerp(CHAIN_CLAW_SWEEP_KNOCKBACK_MAX, CHAIN_CLAW_SWEEP_KNOCKBACK_MIN, t)
								variety_knockback = Vector2(cc_away * mag, 0.0)
							# GROUND_THRUST intentionally has no override --
							# chain_claw's own base knockback is already
							# (0,0) ("Yank" utility weapon, no knockback by
							# design), so this variety just deals damage.
					"spear":
						match _current_attack_variety:
							GroundAttackVariety.SWING_UP:
								variety_knockback = Vector2(0.0, -SPEAR_SWING_UP_KNOCKUP)
								is_special_float = true
								knockback_delay = SPEAR_SWING_UP_DELAY
							GroundAttackVariety.SWEEP:
								var sp_away: float = sign(enemy.global_position.x - global_position.x)
								if sp_away == 0.0:
									sp_away = float(facing)
								variety_knockback = Vector2(sp_away * SPEAR_SWEEP_KNOCKBACK, 0.0)
							GroundAttackVariety.GROUND_THRUST:
								variety_knockback = Vector2(facing * SPEAR_GROUND_THRUST_KNOCKBACK, 0.0)
					"warhammer":
						match _current_attack_variety:
							GroundAttackVariety.SWING_UP:
								variety_knockback = Vector2(facing * HAMMER_SWING_UP_KNOCKBACK, -HAMMER_SWING_UP_KNOCKUP)
								is_special_float = true
							GroundAttackVariety.SWING_DOWN:
								variety_knockback = Vector2(facing * HAMMER_SWING_DOWN_KNOCKBACK, -HAMMER_SWING_DOWN_KNOCKUP)
								knockback_delay = KNOCKUP_DELAY
			if variety_knockback != Vector2.INF:
				# 2026-12-23, real bug found via the juggle-trigger log
				# (user: "spear did not trigger any juggle"): setting
				# _pending_knockup_special_float immediately here, even for
				# a DELAYED knockback, raced against hit_handler.gd's own
				# instant base-weapon knockback from on_hit() (called
				# earlier this same function) -- that instant hit got
				# processed first and cleared the flag before the real
				# delayed knockup ever arrived, so the floaty arc never saw
				# it as special_float by the time it actually landed. Now
				# only set immediately for the non-delayed case; the
				# delayed case passes it through to _apply_delayed_knockback
				# so both land together, atomically, when the delay ends.
				if knockback_delay > 0.0:
					_apply_delayed_knockback(enemy, variety_knockback, knockback_delay, is_special_float)
				else:
					enemy.set("_pending_knockup_special_float", is_special_float)
					enemy.set("_pending_knockback", variety_knockback)
			# 2026-12-23, user explicit: "also make swing down be an aoe
			# attack. 1.5 damage on the attackbox and .4 damage to 10%
			# attack range around the attackbox" -- the 1.5 is the existing
			# HAMMER_SWING_DOWN_DAMAGE_MULT (already applied to `enemy`,
			# the main target, via the normal dmg/on_hit() path above);
			# this adds a separate splash to anyone caught only in a 10%-
			# padded band around the hitbox (not already hit by the normal
			# overlap check, which already covers the box itself).
			if GameData.current_weapon == "warhammer" and not _current_swing_is_air and _current_attack_variety == GroundAttackVariety.SWING_DOWN:
				_warhammer_swing_down_aoe()
			# 2026-12-23, user explicit: "the enemies hit by dash will be
			# nudged to the front of the weapon attackbox" -- Air Thrust
			# dashes HER forward, which can leave the enemy behind/beside
			# her instead of in front, breaking the "keep attacking the same
			# target mid-air" flow. Snaps the hit enemy to the front edge of
			# her current (air-scaled) hitbox the instant the hit lands, so
			# she's lined up for an immediate follow-up regardless of where
			# the dash/knockback left either of them.
			if _current_swing_is_air and _current_air_variety == AirAttackVariety.AIR_THRUST:
				# 2026-12-23, user explicit: "just fucking attach the enemy
				# hit to the end of the weapon without any fucking juggle or
				# physics to hold it. just follow the fucking weapon position
				# until the thrust ends and return whatever it has!" --
				# abandoned the one-shot snap + juggle/knockup-override
				# approach entirely (kept fighting leftover gravity/physics
				# state from other systems). Just stores the hit enemy here;
				# _physics_process()'s own air_thrust tick block forcibly
				# overwrites its position every frame for as long as
				# _air_thrust_timer is running, completely bypassing
				# gravity/velocity/juggle/knockup -- none of that can fight a
				# position that's being reset every single frame regardless.
				# The moment the timer ends, the reference is just dropped
				# and whatever physics state the enemy is actually in takes
				# over normally -- no cleanup, no override, nothing special.
				# 2026-12-23, user explicit: Chain Claw stays single-target
				# (replaces its one slot each hit); Sword/Spear accumulate
				# so every enemy this swing connects with gets held.
				if GameData.current_weapon == "chain_claw":
					_air_thrust_held_enemies = [enemy]
				else:
					if not _air_thrust_held_enemies.has(enemy):
						_air_thrust_held_enemies.append(enemy)
		if is_heavy_attack and GameData.current_weapon == "warhammer":
			add_camera_trauma(0.5)
		GameData.glint_register_hit()
		GameData.glint_take_hit(GameData.get_weapon_hit_cost(is_heavy_attack))
		var has_weapon = GameData.current_weapon != "fist"
		var herb_id = GameData.active_herb.item_id if GameData.active_herb != null else ""
		var total_lifesteal = GameData.lifesteal
		if has_weapon and herb_id == "herbPower":
			total_lifesteal += GameData.glint_herb_lifesteal
		if total_lifesteal > 0.0:
			GameData.hp = min(GameData.max_hp, GameData.hp + int(float(dmg) * total_lifesteal))
		if has_weapon and herb_id == "herbElementalFire" and GameData.glint_burn_bonus > 0.0 and enemy.has_method("apply_burn"):
			var tick_dmg = max(1, int(float(dmg) * (GameData.GLINT_BURN_BASE + GameData.glint_burn_bonus)))
			enemy.apply_burn(tick_dmg, GameData.GLINT_BURN_TICKS)
		if has_weapon and herb_id == "herbElementalFrost" and GameData.glint_slow_pct > 0.0 and enemy.has_method("apply_slow"):
			enemy.apply_slow(1.0 - GameData.glint_slow_pct, GameData.GLINT_SLOW_DURATION)
		if has_weapon and herb_id == "herbHeal" and GameData.glint_toxic_bonus > 0.0 and enemy.has_method("apply_poison"):
			var poison_tick = max(1, int(float(dmg) * (GameData.GLINT_POISON_BASE + GameData.glint_toxic_bonus)))
			enemy.apply_poison(poison_tick, GameData.GLINT_POISON_TICKS)
		if has_weapon and herb_id == "herbAgility" and GameData.glint_phantom_pct > 0.0 and randf() < GameData.glint_phantom_pct:
			_phantom_strike(enemy, dmg)
		if has_weapon and herb_id == "herbElementalElec" and GameData.get_glint_skill_level("g_chain") > 0:
			_glint_chain_arc(enemy)
		if is_heavy_attack and enemy.is_in_group("enemies"):
			_apply_heavy_knockback(enemy)

# Agility Herb Phantom Strike: a ghost echo repeats the hit at half damage,
# rolling its own crit
func _phantom_strike(enemy: Node, base_dmg: int) -> void:
	await get_tree().create_timer(0.15).timeout
	if not is_instance_valid(enemy):
		return
	var dmg = max(1, int(float(base_dmg) * GameData.GLINT_PHANTOM_DMG))
	GameData.last_hit_is_crit = randf() < GameData.glint_crit_chance
	if GameData.last_hit_is_crit:
		dmg = int(float(dmg) * GameData.glint_crit_dmg_mult)
		CritHit.at(get_parent(), _enemy_center(enemy), Vector2(facing, 0))
	enemy.on_hit(facing, dmg, false, self)

# Elec Herb Chain: melee hits arc to nearby enemies. Arc count = node level,
# damage is magic-based (weapon-independent) with the chain-lightning falloff.
func _glint_chain_arc(source: Node) -> void:
	var arcs: int = GameData.get_glint_skill_level("g_chain")
	var arc_dmg: int = max(1, int(float(GameData.get_magic_damage()) * GameData.GLINT_CHAIN_DMG))
	var prev: Node = source
	for _i in arcs:
		var next: Node = _find_chain_target(prev, arcs)
		if next == null:
			break
		var chain_dir: int = 1 if next.global_position.x >= prev.global_position.x else -1
		next.on_elemental_hit("elec", chain_dir, arc_dmg, self)
		_draw_elec_bolt(_enemy_center(prev), _enemy_center(next))
		prev = next

# Single source for the melee damage formula — light/heavy/plunge/shockwave
# all derive from this with their own multiplier.
func _melee_base_damage(mult: float = 1.0) -> int:
	return int(float(GameData.get_attack_damage()) * GameData.get_weapon_power() * GameData.damage_multiplier * mult)

# Per-weapon-per-variety damage multiplier, applied only to light attacks
# (see the is_light_variety_swing guard at the call site). Attack Base
# always returns 1.0 -- no weapon's spec changed its own base damage.
func _get_variety_damage_mult() -> float:
	if _current_swing_is_air:
		return 1.0
	match GameData.current_weapon:
		"fist":
			match _current_attack_variety:
				GroundAttackVariety.SWING_UP: return FIST_SWING_UP_DAMAGE_MULT
				GroundAttackVariety.SWING_DOWN: return FIST_SWING_DOWN_DAMAGE_MULT
		"sword":
			match _current_attack_variety:
				GroundAttackVariety.SWEEP: return SWORD_SWEEP_DAMAGE_MULT
				GroundAttackVariety.SWING_UP: return SWORD_SWING_UP_DAMAGE_MULT
				GroundAttackVariety.SWING_DOWN: return SWORD_SWING_DOWN_DAMAGE_MULT
				GroundAttackVariety.GROUND_THRUST: return SWORD_GROUND_THRUST_DAMAGE_MULT
		"chain_claw":
			match _current_attack_variety:
				GroundAttackVariety.SWEEP: return CHAIN_CLAW_SWEEP_DAMAGE_MULT
				GroundAttackVariety.SWING_UP: return CHAIN_CLAW_SWING_UP_DAMAGE_MULT
				GroundAttackVariety.GROUND_THRUST: return CHAIN_CLAW_GROUND_THRUST_DAMAGE_MULT
		"spear":
			match _current_attack_variety:
				GroundAttackVariety.SWEEP: return SPEAR_SWEEP_DAMAGE_MULT
				GroundAttackVariety.SWING_UP: return SPEAR_SWING_UP_DAMAGE_MULT
				GroundAttackVariety.GROUND_THRUST: return SPEAR_GROUND_THRUST_DAMAGE_MULT
		"warhammer":
			match _current_attack_variety:
				GroundAttackVariety.SWING_UP: return HAMMER_SWING_UP_DAMAGE_MULT
				GroundAttackVariety.SWING_DOWN: return HAMMER_SWING_DOWN_DAMAGE_MULT
	return 1.0

# Sword/hammer's literal-upward Swing Down -- user explicit: "literally
# upward, but... add delay to knock up by 0.12 seconds." Fire-and-forget
# (same shape as _release_air_hangtime()) so it doesn't block the rest of
# the swing/hit-resolution loop while it waits.
func _apply_delayed_knockback(enemy: Node, kb: Vector2, delay: float, is_special_float: bool = false) -> void:
	await get_tree().create_timer(delay).timeout
	if is_instance_valid(enemy) and enemy.get("hp") != null and enemy.hp > 0:
		# 2026-12-23, real bug found -- see the call site's own comment.
		# Set together, right before the knockback itself, so nothing can
		# consume/clear the flag in between this and the instant base-
		# weapon knockback that already landed earlier.
		enemy.set("_pending_knockup_special_float", is_special_float)
		enemy.set("_pending_knockback", kb)

func _apply_glint_weapon_bonuses(dmg: int, enemy: Node) -> int:
	if GameData.current_weapon == "fist":
		# Every weapon bonus below (incl. the crit roll) is skipped for fist,
		# so explicitly clear rather than leaving whatever the last weapon
		# swing's roll happened to be — otherwise a fist hit right after a
		# crit could still render its damage number yellow.
		GameData.last_hit_is_crit = false
		return dmg
	if GameData.glint_weapon_dmg_bonus > 0.0:
		dmg = int(float(dmg) * (1.0 + GameData.glint_weapon_dmg_bonus))
	if GameData.glint_overcharge_stacks > 0:
		dmg = int(float(dmg) * (1.0 + 0.10 * GameData.glint_overcharge_stacks))
	if GameData.glint_combo_stacks > 0:
		dmg = int(float(dmg) * (1.0 + 0.04 * GameData.glint_combo_stacks))
	if GameData.glint_exec_stacks > 0:
		var per_stack = 0.05 * GameData.get_glint_skill_level("g_executioner")
		dmg = int(float(dmg) * (1.0 + per_stack * GameData.glint_exec_stacks))
	# Set explicitly either way (not just on a crit) so a later non-crit swing
	# can't inherit a stale true left over from an earlier crit — hit_handler.gd
	# reads this the instant it spawns the damage number below.
	GameData.last_hit_is_crit = randf() < GameData.glint_crit_chance
	if GameData.last_hit_is_crit:
		dmg = int(float(dmg) * GameData.glint_crit_dmg_mult)
		CritHit.at(get_parent(), _enemy_center(enemy), Vector2(facing, 0))
	if randf() < GameData.glint_armor_ignore_chance:
		# pre-compensate so the enemy's defense reduction cancels out exactly
		var enemy_defense = enemy.get("defense")
		if enemy_defense != null:
			dmg = int(float(dmg) * (float(enemy_defense) + 100.0) / 100.0)
	return dmg

func _physics_process(delta):
	# assets/elana_new -- tracked here, unconditionally, before any of the
	# early-return branches below (knockback, ladder, dodge, air dash, etc.
	# all return early further down) so land_dust()'s impact strength is
	# right regardless of which one was driving her on the way down. Read
	# and reset once she's actually landed, see _update_sprite().
	if not is_on_floor():
		_max_fall_speed = maxf(_max_fall_speed, velocity.y)
	# Safety net — a NaN global_position (e.g. from a degenerate collision
	# shape producing NaN velocity in move_and_slide()) never self-corrects
	# on its own; every frame after just stays NaN forever, which renders as
	# a totally blank screen (Camera2D tracking a NaN position shows
	# nothing, while UI on its own CanvasLayer keeps working — exactly the
	# reported symptom). Recovers to the last known-good position instead
	# of leaving the run permanently broken, whatever actually caused it.
	if is_nan(global_position.x) or is_nan(global_position.y):
		_recover_from_nan()
	else:
		_last_valid_position = global_position
		# Only clears the streak once she's actually moved clear of where she
		# last got corrupted — a single frame reading "valid" right at the
		# same spot isn't real recovery, it's the oscillation itself
		# (confirmed: reported streak resetting to 1 every time even while
		# repeatedly recovering to the exact same coordinates).
		if _last_recovery_position == Vector2.INF or global_position.distance_to(_last_recovery_position) > NAN_RECOVERY_SAFE_DISTANCE:
			_nan_recovery_streak = 0
	# Computed first thing, before the dodge/air-dash checks further down —
	# those need this fresh, not last frame's value. Surface = on a water
	# tile but the tile directly above (one grid step, 16px) isn't water —
	# i.e. she's at the top edge, not submerged.
	_in_water = WaterCheck.is_water(global_position, get_tree())
	_at_water_surface = _in_water and not WaterCheck.is_water(global_position + Vector2(0, -16), get_tree())
	_touching_water_wide = false
	for _wjw_o in WALL_JUMP_WATER_CHECK_OFFSETS:
		if WaterCheck.is_water(global_position + _wjw_o, get_tree()):
			_touching_water_wide = true
			break
	# One-time splash dampening right on entry — the gradual move_toward()
	# in the swim block below still needs a beat to bleed off a big fall
	# velocity, which read as plunging straight to the bottom before this.
	if _in_water and not _was_in_water:
		velocity.y *= WATER_ENTRY_DAMPING
	_was_in_water = _in_water
	_tick_oxygen(delta)
	# move_and_slide()'s own floor-snapping otherwise re-zeroes the swim
	# velocity set further down the instant she touches any real solid
	# collision underwater (e.g. a seabed) — this is what "sticking to the
	# water floor like it's ground" actually was. Disabling snap while in
	# water stops that; a genuine touch still collides/stops her, it just
	# doesn't get resolved as "standing on ground".
	floor_snap_length = 0.0 if _in_water else _default_floor_snap_length
	# Cleared by touching floor or a wall again, not on a timer, so the escape
	# velocity from a wall jump survives the flight to the opposite wall
	# (zig-zagging a gap) regardless of how long she's held a direction —
	# cleared by touching floor/wall again, or after WALL_JUMP_LOCK_DURATION
	# if she never touches anything, so open air always gives input back.
	if is_on_floor() or is_on_wall():
		_wall_jump_input_locked = false
	if _wall_jump_input_locked:
		_wall_jump_lock_timer -= delta
		if _wall_jump_lock_timer <= 0.0:
			_wall_jump_input_locked = false
	_auto_stick_timer = max(0.0, _auto_stick_timer - delta)
	dodge_cooldown = max(0.0, dodge_cooldown - delta)
	if _variety_window_open:
		_variety_window_timer -= delta
		if _variety_window_timer <= 0.0:
			_variety_window_open = false
			_chain_claw_base_streak = 0
			# 2026-12-23, fix: clear fist's no-repeat memory on timeout too,
			# so the forced-Base swing after a pause doesn't leave a stale
			# exclusion for the next real roll (see _last_fist_variety).
			_last_fist_variety = -1
	_chain_claw_rise_lock_timer = max(0.0, _chain_claw_rise_lock_timer - delta)
	if GameData.hollowscale_cooldown > 0.0:
		GameData.hollowscale_cooldown = max(0.0, GameData.hollowscale_cooldown - delta)
	if GameData.danger_sense_cooldown > 0.0:
		GameData.danger_sense_cooldown = max(0.0, GameData.danger_sense_cooldown - delta)
	if GameData.danger_sense_active_timer > 0.0:
		GameData.danger_sense_active_timer = max(0.0, GameData.danger_sense_active_timer - delta)
	if GameData.danger_sense_unlocked and Input.is_action_just_pressed("danger_sense"):
		_trigger_danger_sense()
	elemental_cooldown_timer = max(0.0, elemental_cooldown_timer - delta)
	jump_buffer_timer = max(0.0, jump_buffer_timer - delta)
	if GameData.dev_no_cooldowns:
		dodge_cooldown = 0.0
		GameData.hollowscale_cooldown = 0.0
		GameData.danger_sense_cooldown = 0.0
		elemental_cooldown_timer = 0.0

	if is_on_floor():
		can_double_jump = false
		can_air_dash = true
		_auto_stick_timer = 0.0

	# Frozen — fully locked, matches enemy is_frozen (zeroed velocity, no input)
	if is_frozen:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	# Externally-applied knockback (e.g. Charger's dash) — a dedicated
	# early-return block, same shape as dodge/air-dash below. A naive
	# `velocity = knockback` write from outside this function would just
	# get overwritten the same frame by the normal horizontal-movement line
	# further down (it sets velocity.x = direction * speed unconditionally
	# whenever not wall-locked/sliding, regardless of is_stunned), so
	# knockback needs its own state that fully bypasses that, same reason
	# enemies consume _pending_knockback specially instead of just writing
	# to velocity directly.
	if _knockback_timer > 0.0:
		_knockback_timer -= delta
		if not _knockback_ignores_gravity:
			velocity.y += gravity * delta
		move_and_slide()
		return

	# Glint is off scouting, or a cutscene/dialogue is playing — no input
	# reaches Elana, but she still falls naturally if left mid-air instead
	# of hanging frozen in place. cutscene_scripted_move lets a cutscene
	# drive velocity.x itself (a forced walk) without this zeroing it back.
	if GameData.glint_scouting or GameData.in_cutscene:
		if not GameData.cutscene_scripted_move:
			velocity.x = 0.0
		if _in_water:
			velocity.y = move_toward(velocity.y, SWIM_DRIFT_SPEED, SWIM_ACCEL * delta)
		elif not is_on_floor():
			velocity.y += gravity * delta
		else:
			velocity.y = 0.0
		move_and_slide()
		return

	# Ladder climbing (assets/mine_decor/ladder.gd). 2026-12-26, user explicit:
	# "no collision unless trying to climb using W for up S for down. slides
	# down if let go of the key. will auto align to the ladder when trying to
	# climb it." move_up/move_down (W/S) are also read by swimming and
	# Elemander's Pads wall-climb further down this function -- those states
	# are mutually exclusive with being on a ladder, so sharing the same keys
	# is safe; this block always runs first and returns, so it wins.
	if is_climbing:
		if is_stunned or _is_dead or not is_instance_valid(_ladder):
			_let_go_ladder()
		else:
			var climb := 0.0
			if Input.is_action_pressed("move_up"):
				climb = -1.0
			elif Input.is_action_pressed("move_down"):
				climb = 1.0
			global_position.x = _ladder.global_position.x
			velocity = Vector2(0.0, LADDER_SLIDE_SPEED if climb == 0.0 else climb * LADDER_CLIMB_SPEED)
			move_and_slide()
			var feet: float = global_position.y + LADDER_FEET_OFFSET
			if Input.is_action_just_pressed("ui_accept"):
				_let_go_ladder()
			elif climb < 0.0 and feet <= _ladder.top_y():
				global_position.y = _ladder.top_y() - LADDER_FEET_OFFSET
				_let_go_ladder()
			elif climb >= 0.0 and (is_on_floor() or feet >= _ladder.bottom_y()):
				_let_go_ladder()
		return
	elif not is_stunned and not _is_dead and not is_dodging and not is_attacking and not is_plunge_attacking:
		var near_ladder: MineLadder = null
		for l in get_tree().get_nodes_in_group("ladder"):
			if l.overlaps_body(self) or (absf(global_position.x - l.global_position.x) < 6.0 and absf((global_position.y + LADDER_FEET_OFFSET) - l.top_y()) < 3.0):
				near_ladder = l
				break
		if near_ladder:
			var climb := 0.0
			if Input.is_action_pressed("move_up"):
				climb = -1.0
			elif Input.is_action_pressed("move_down"):
				climb = 1.0
			var feet: float = global_position.y + LADDER_FEET_OFFSET
			if (climb < 0.0 and feet > near_ladder.top_y() + 2.0) or (climb > 0.0 and feet < near_ladder.bottom_y() - 2.0):
				is_climbing = true
				_ladder = near_ladder
				add_collision_exception_with(near_ladder.top_floor())
				global_position.x = near_ladder.global_position.x
				velocity = Vector2.ZERO
				move_and_slide()
				return

	# Active ground dodge — has i-frames
	if is_dodging:
		dodge_timer -= delta
		velocity.x = DODGE_SPEED * _dash_dir
		velocity.y += gravity * delta
		if dodge_timer <= 0:
			is_dodging = false
			dodge_cooldown = DODGE_COOLDOWN
		move_and_slide()
		return

	# Active air dash — no i-frames, gravity suppressed
	if is_air_dashing:
		air_dash_timer -= delta
		velocity.x = AIR_DASH_SPEED * _dash_dir
		velocity.y = 0.0
		move_and_slide()
		if air_dash_timer <= 0:
			is_air_dashing = false
		return

	# Ground dodge — Shift
	if is_on_floor() and not _in_water and GameData.dodge_enabled and dodge_cooldown <= 0 and web_wrap < WEB_WRAP_LOCK_THRESHOLD and Input.is_action_just_pressed("sprint"):
		var key_dir = Input.get_axis("move_left", "move_right")
		_dash_dir = int(sign(key_dir)) if key_dir != 0.0 else facing
		is_dodging = true
		dodge_timer = DODGE_DURATION
		velocity.x = DODGE_SPEED * _dash_dir
		velocity.y += gravity * delta
		move_and_slide()
		return

	# Air dash — Shift (one per airborne, resets on landing)
	if not is_on_floor() and not _in_water and GameData.air_dash_enabled and can_air_dash and Input.is_action_just_pressed("sprint"):
		var key_dir = Input.get_axis("move_left", "move_right")
		_dash_dir = int(sign(key_dir)) if key_dir != 0.0 else facing
		is_air_dashing = true
		can_air_dash = false
		air_dash_timer = AIR_DASH_DURATION
		velocity.x = AIR_DASH_SPEED * _dash_dir
		velocity.y = 0.0
		move_and_slide()
		HUD.hide_prompt("air_dash_tutorial")
		return

	# Spear heavy dash
	if _spear_dash_timer > 0:
		_spear_dash_timer -= delta
		velocity.x = _spear_dash_speed
		if not _suppress_gravity:
			velocity.y += gravity * delta
		if _spear_dash_timer <= 0:
			_spear_dash_speed = 0.0
		move_and_slide()
		return

	# Ground Thrust (chain_claw/spear light-attack variety) -- a short,
	# fixed-distance forward dash Elana does herself, same shape as the
	# spear heavy dash right above but deliberately separate fields (this
	# is a different weapon-agnostic mechanic, not spear's own heavy
	# lunge -- reusing that pair would let the two dashes fight over the
	# same state if a heavy dash and a Ground Thrust ever overlapped).
	if _ground_thrust_timer > 0:
		_ground_thrust_timer -= delta
		velocity.x = _ground_thrust_speed
		if not _suppress_gravity:
			velocity.y += gravity * delta
		if _ground_thrust_timer <= 0:
			_ground_thrust_speed = 0.0
		move_and_slide()
		return

	# 2026-12-23, Air Thrust's own dash -- user explicit: "make elana also
	# dash to the direction." Unlike Ground Thrust above, velocity.y is
	# held flat at 0 for the dash's whole duration (not left to gravity)
	# so it reads as a clean horizontal line in the air instead of an arc.
	if _air_thrust_timer > 0:
		_air_thrust_timer -= delta
		velocity.x = _air_thrust_speed
		velocity.y = 0.0
		# 2026-12-23, user explicit: "just follow the fucking weapon
		# position until the thrust ends and return whatever it has" --
		# forcibly overwrites the held enemy's position every physics frame
		# for as long as this dash lasts, completely bypassing its own
		# gravity/velocity/juggle/knockup state (none of that matters when
		# position gets reset every frame regardless). The instant the dash
		# ends, the reference is dropped with no further cleanup -- whatever
		# physics state it's actually in just takes over from here.
		if not _air_thrust_held_enemies.is_empty():
			var hold_dist: float = $Hitbox/CollisionShape2D.shape.size.x
			# 2026-12-23, user explicit per-weapon overrides to the
			# otherwise-shared attach formula below:
			# - Sword: "after dash, have the enemy positioned behind elana"
			#   -- same magnitude as the default forward distance, just
			#   negated.
			# - Spear: "will not be attached to the tip of weapon but to
			#   the front of elena" -- the default (full air-scaled hitbox
			#   width) puts it way out at the tip for a long weapon like
			#   Spear; a small fixed distance instead.
			var hold_x: float = facing * hold_dist
			# 2026-12-23, user explicit: "different offset for each weapon.
			# idk why they have different positions after air dash but
			# lets deal with it." Per-weapon Y offset (positive = below her,
			# negative = above her) alongside the existing per-weapon X
			# override. Weapons not listed (Fist, Warhammer) fall through
			# to the shared default.
			var hold_y: float = AIR_THRUST_HOLD_Y_OFFSET
			match GameData.current_weapon:
				"sword":
					hold_x = facing * -SWORD_AIR_THRUST_ATTACH_DISTANCE
					hold_y = SWORD_AIR_THRUST_HOLD_Y_OFFSET
				"spear":
					hold_x = facing * SPEAR_AIR_THRUST_ATTACH_DISTANCE
					hold_y = SPEAR_AIR_THRUST_HOLD_Y_OFFSET
				"chain_claw":
					hold_y = CHAIN_CLAW_AIR_THRUST_HOLD_Y_OFFSET
			# 2026-12-23, user explicit: "i want spear to hit multiple on
			# the air thrust. also on sword" -- every held enemy gets
			# pinned to the SAME attach point (no spacing between them if
			# more than one connected this swing; flag if that needs to
			# change once you see it in motion).
			for held in _air_thrust_held_enemies:
				if is_instance_valid(held):
					held.global_position = global_position + Vector2(hold_x, hold_y)
		if _air_thrust_timer <= 0:
			# 2026-12-23, user explicit: "for sword and spear, juggle float
			# upwards after the attachment. so the elevation of enemy would
			# stay almost the same when hit again with the air thrust" --
			# without this, gravity takes right back over on release and
			# each chained Air Thrust would catch the enemy a bit lower
			# than the last. A gentle upward nudge keeps height roughly
			# stable across a combo instead -- applied to every held enemy.
			if GameData.current_weapon == "sword" or GameData.current_weapon == "spear":
				for held in _air_thrust_held_enemies:
					if is_instance_valid(held) and "velocity" in held:
						held.velocity.y = AIR_THRUST_RELEASE_FLOAT_UP_SPEED
			_air_thrust_speed = 0.0
			_air_thrust_held_enemies.clear()
			move_and_slide()
			return
		move_and_slide()
		return

	# Held by something (e.g. Ceiling Grabber's tongue) — position pinned
	# directly to the source each frame, overriding normal physics entirely.
	# Deliberately does NOT block the attack input path (that's read in
	# _input(), a separate callback this early return never touches) — the
	# whole point is she can still fight back while trapped, unlike a plain
	# stun/freeze which happens to also block movement via the same flag
	# this reuses (is_stunned) but isn't itself an attack-blocking measure.
	if is_trapped:
		velocity = Vector2.ZERO
		if is_instance_valid(_trap_anchor):
			global_position = _trap_anchor.global_position + _trap_offset
		move_and_slide()
		return

	# Chain grapple pull — locked to the direction the chain was thrown, not
	# steered toward the hook point each frame, so it drags her all the way
	# through it instead of braking to a stop the moment she's merely close.
	if _grapple_timer > 0:
		_grapple_timer -= delta
		if _grapple_timer <= 0:
			_grapple_timer = 0.0
			can_double_jump = true
		else:
			velocity = _grapple_direction * GRAPPLE_PULL_SPEED
		move_and_slide()
		return

	# Plunge attack — fixed fast descent. Cancelled (not landed — no AOE
	# burst) the instant it crosses into water, instead of continuing to
	# fall at full PLUNGE_SPEED straight to the bottom; falls through to
	# the rest of _physics_process below, which picks up the swim handling.
	if is_plunge_attacking:
		if _in_water:
			is_plunge_attacking = false
			$Hitbox.monitoring = false
			$Hitbox.position = Vector2(0, 0)
		else:
			var plunge_speed = PLUNGE_SPEED_CHAIN if GameData.current_weapon == "chain_claw" else PLUNGE_SPEED
			velocity.y = plunge_speed
			velocity.x = Input.get_axis("move_left", "move_right") * MOVE_SPEED * 0.3
			move_and_slide()
			if is_on_floor():
				$Hitbox.monitoring = false
				$Hitbox.position = Vector2(0, 0)
				is_plunge_attacking = false
				_on_plunge_land()
			return

	if Input.is_action_just_released("ui_accept") and velocity.y < 0.0:
		velocity.y *= 0.4

	# Swimming — water tiles have no collision at all (removed at the
	# TileSet level, not toggled per-frame), so this is purely a movement-
	# mode switch: no gravity, W/S (move_up/move_down, the same actions
	# Elemander's Pads already reuses for wall-climbing) drive vertical
	# movement directly with a soft accel for a floaty, non-snappy feel.
	# Horizontal movement/attacks/etc. below are untouched — dodge/air-dash
	# are fully disabled while in water, and jump only works at the surface
	# (one jump, no double-jump chaining — see the jump-buffer block below).
	# Without these gates, diving into water left stray ground/air physics
	# fighting the swim controls (dashing used to fall through to air-dash's
	# zero-gravity straight-line burst underwater, for example).
	# 2026-12-23, user explicit: "give her some float time too so i can react
	# in time and not fall imediately like the enemy float when knocked up"
	# -- Chain Claw's self-rise used normal gravity the whole arc (by
	# original design, see its own comment), so she'd start falling again
	# the instant she stopped rising, same as a plain jump. Catches the
	# exact top of the arc (velocity.y crossing from still-rising to
	# falling) and freezes gravity there for a flat window instead of
	# building the enemy's full eased-curve system for her too -- simpler,
	# same "pause at the peak" feel.
	if _chain_claw_rise_watching and velocity.y >= 0.0:
		_chain_claw_rise_watching = false
		_suppress_gravity = true
		# Bumps the OTHER hangtime system's id too -- attack()'s own
		# end-of-swing check already unconditionally armed a generic
		# _release_air_hangtime() for this same swing (it only checks "is
		# she airborne with a landed hit," which this self-rise already
		# satisfies) using whatever hangtime_duration that formula came out
		# to -- without invalidating it, that unrelated release could fire
		# at some uncoordinated point and clear _suppress_gravity early,
		# cutting this peak-hang short. Same invalidation trick already
		# used when a new attack interrupts an old air-hangtime release.
		_air_hangtime_id += 1
		_chain_claw_rise_hangtime_id += 1
		_release_chain_claw_rise_hangtime(CHAIN_CLAW_RISE_HANGTIME, _chain_claw_rise_hangtime_id)
	if _in_water:
		var vertical_input := 0.0
		if Input.is_action_pressed("move_up"):
			vertical_input = -1.0
		elif Input.is_action_pressed("move_down"):
			vertical_input = 1.0
		var target_vy = vertical_input * SWIM_SPEED if vertical_input != 0.0 else SWIM_DRIFT_SPEED
		velocity.y = move_toward(velocity.y, target_vy, SWIM_ACCEL * delta)
	elif not is_on_floor() and not _suppress_gravity:
		velocity.y += gravity * delta

	if GameData.golden_cloak_unlocked and not is_on_floor() and velocity.y > 0.0 and Input.is_action_pressed("ui_accept"):
		velocity.y = min(velocity.y, FLOAT_FALL_SPEED)

	is_blocking = Input.is_action_pressed("block") and not is_stunned and not is_attacking \
			and not is_plunge_attacking and not is_charging and not (GameData.transform_delay_timer > 0.0)

	# 2026-09-06, user explicit: "can you not make elana move when air
	# attacking and in hangtime... like directional movement not allowed" --
	# is_attacking (the light attack) was never in this gate at all, unlike
	# is_heavy_attack right next to it -- she could always freely drift
	# during a swing, grounded or airborne. Scoped to airborne only (ground
	# light attacks keep their existing movement, untouched) via `and not
	# is_on_floor()`. is_attacking stays true for the ENTIRE attack()
	# function including the new post-swing hangtime wait (only clears at
	# the very end), so this one check locks movement through both the
	# swing itself and the hangtime that follows it, not just the swing.
	var direction = 0.0 if (is_stunned or is_blocking or _casting_herb_skill or is_heavy_attack or (is_attacking and not is_on_floor())) else Input.get_axis("move_left", "move_right")

	# not _touching_water_wide below (not the narrower _in_water) — otherwise
	# swimming up to any solid wall grants a full-strength wall-jump,
	# bypassing the shorter, terrain-gated surface jump entirely (that elif
	# comes after this block in the jump-buffer chain, so wall-sliding would
	# always win first). Confirmed via logged repro that _in_water's
	# single-point origin check let this slip through right at wall corners
	# where her collision box was already touching water but her exact
	# origin point wasn't — _touching_water_wide box-samples her actual
	# extents instead.
	if GameData.wall_jump_enabled and is_on_wall() and not is_on_floor() and not _has_stair_corner() and not _touching_water_wide:
		var wall_normal = get_wall_normal()
		if not is_wall_sliding:
			# Not yet stuck — the auto-stick window (right after a wall jump)
			# sticks outright; otherwise she has to actively hold into the
			# wall while falling, same as before.
			var held_into_wall = direction != 0 and sign(direction) != sign(wall_normal.x)
			if _auto_stick_timer > 0.0 or (held_into_wall and velocity.y > 0):
				is_wall_sliding = true
		else:
			# Already stuck — stays stuck no matter what's held (a stale key
			# from before she grabbed on doesn't auto-release her); only a
			# fresh tap of the away-from-wall direction lets go.
			var away_action = "move_right" if wall_normal.x > 0 else "move_left"
			if Input.is_action_just_pressed(away_action):
				is_wall_sliding = false
		if is_wall_sliding:
			var slide_cap = 0.0 if GameData.elemander_pads_unlocked else WALL_SLIDE_MAX_SPEED
			velocity.y = min(velocity.y, slide_cap)
			# Elemander's Pads — actively climb the wall instead of just clinging
			if GameData.elemander_pads_unlocked:
				if Input.is_action_pressed("move_up"):
					velocity.y = -WALL_CLIMB_SPEED
				elif Input.is_action_pressed("move_down"):
					velocity.y = WALL_CLIMB_SPEED
	else:
		is_wall_sliding = false

	if jump_buffer_timer > 0.0 and not is_stunned and web_wrap < WEB_WRAP_LOCK_THRESHOLD:
		if is_on_floor() and not is_dodging and not _in_water:
			velocity.y = JUMP_VELOCITY * GameData.get_jump_mult() * jump_weight_factor
			can_double_jump = true
			jump_buffer_timer = 0.0
			_just_jumped = true
		elif is_wall_sliding:
			velocity.y = JUMP_VELOCITY * GameData.get_jump_mult() * jump_weight_factor
			if not _has_stair_corner():
				velocity.x = get_wall_normal().x * WALL_JUMP_PUSH
				facing = int(sign(get_wall_normal().x))
				_wall_jump_input_locked = true
				_wall_jump_lock_timer = WALL_JUMP_LOCK_DURATION
				# assets/elana_and_glint -- she looks where she flies, wall
				# behind her; flip_h already follows facing every frame, so
				# setting facing above is all that's needed for the art.
				_wall_jump_anim_timer = WALL_JUMP_ANIM_DURATION
			_auto_stick_timer = AUTO_STICK_DURATION
			jump_buffer_timer = 0.0
			_just_jumped = true
		elif _at_water_surface and _near_solid_terrain():
			# One jump, no double-jump chaining on top of it — this doesn't
			# set can_double_jump, unlike the floor case above, so leaping
			# out of water can't be extended into a second airborne jump.
			# Shorter than a regular jump (SURFACE_JUMP_MULT), and requires
			# solid ground/wall within reach — treading water in open water
			# with nothing nearby doesn't let her hop out.
			velocity.y = JUMP_VELOCITY * SURFACE_JUMP_MULT * GameData.get_jump_mult() * jump_weight_factor
			jump_buffer_timer = 0.0
			_just_jumped = true
		elif not _in_water and GameData.double_jump_enabled and can_double_jump:
			velocity.y = JUMP_VELOCITY * GameData.get_jump_mult() * jump_weight_factor
			can_double_jump = false
			jump_buffer_timer = 0.0
			_just_jumped = true

	if not _wall_jump_input_locked and not is_wall_sliding:
		# web_wrap scales 0..1 into a speed multiplier of 1.0..(1.0 -
		# WEB_WRAP_MAX_SLOW) — caps at 50% slow even at full wrap, separate
		# from the generic slow_factor system (apply_slow()) since this has
		# its own reset/lock rules.
		var web_slow: float = 1.0 - web_wrap * WEB_WRAP_MAX_SLOW
		var speed = MOVE_SPEED * (1.0 + (GameData.move_speed_herb_bonus + GameData.agility_herb_speed_bonus) / 100.0) * slow_factor * web_slow
		if direction != 0 and sign(direction) != facing:
			speed *= 0.7
		if on_slippery_tile:
			velocity.x = move_toward(velocity.x, direction * speed, SLIPPERY_ACCEL * delta)
		else:
			# direction is already forced to 0 while is_stunned (which
			# apply_shock() sets), so this naturally hard-stops horizontal
			# movement the instant she's shocked — no special case needed.
			# Vertical velocity is untouched here either way, so gravity/
			# falling momentum keeps going uninterrupted; that's the real
			# distinction from apply_freeze(), which explicitly zeros the
			# whole velocity vector (both axes) instead.
			velocity.x = direction * speed

	move_and_slide()
	# Same-frame catch — the top-of-frame check (above, start of this
	# function) only catches this one frame late, which is the gap where a
	# NaN result from this specific move_and_slide() call could still
	# render once before recovering. Checking right here closes that gap
	# for the main/default movement path specifically (the one active
	# during ordinary standing-and-taking-a-hit situations, as opposed to
	# the dodge/knockback/water/grapple/plunge branches above, which each
	# already return before reaching this line).
	if is_nan(velocity.x) or is_nan(velocity.y):
		_recover_from_nan()

func _has_stair_corner() -> bool:
	var away_from_wall = sign(get_wall_normal().x)
	var space = get_world_2d().direct_space_state
	var from = global_position + Vector2(away_from_wall * 6, 12)
	var to = from + Vector2(0, 20)
	var query = PhysicsRayQueryParameters2D.create(from, to, 1)
	query.exclude = [self.get_rid()]
	return not space.intersect_ray(query).is_empty()

# Checked before letting a water-surface jump fire — a short raycast in
# each of a few directions against the terrain layer (1), same technique
# _has_stair_corner() already uses. Treading water with nothing solid
# nearby shouldn't let her hop out.
func _near_solid_terrain() -> bool:
	var space = get_world_2d().direct_space_state
	for dir in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN]:
		var query = PhysicsRayQueryParameters2D.create(
			global_position, global_position + dir * SURFACE_JUMP_TERRAIN_RANGE, 1)
		query.exclude = [self.get_rid()]
		if not space.intersect_ray(query).is_empty():
			return true
	return false

func _draw() -> void:
	# 2026-12-23, real bug found: _draw_hitbox_debug() used to be called
	# AFTER this function's own early return below (which only continues
	# past it while the Elec aim-cone is active) -- so the hitbox debug
	# draw never actually ran under normal (non-Elec) play. Moved above
	# the early return so it always gets a chance to run.
	_draw_hitbox_debug()
	if not (GameData.elemental_active and GameData.elemental_element == "elec"):
		return
	var RANGE: float = _elec_bolt_range()
	const HALF_RAD = PI / 180.0 * 35.0
	var aim = get_local_mouse_position().normalized()
	var base_angle = aim.angle()
	var line_col = Color(1.0, 1.0, 0.3, 0.4)
	var arc_col = Color(1.0, 1.0, 0.3, 0.8)
	draw_line(Vector2.ZERO, Vector2.from_angle(base_angle - HALF_RAD) * RANGE, line_col, 1.0)
	draw_line(Vector2.ZERO, Vector2.from_angle(base_angle + HALF_RAD) * RANGE, line_col, 1.0)
	draw_arc(Vector2.ZERO, RANGE, base_angle - HALF_RAD, base_angle + HALF_RAD, 32, arc_col, 2.0)

# 2026-12-23, user explicit: "add a toggle to show hitboxes on all weapon
# when attacking. have a dev toggle for it" -- Godot doesn't render
# CollisionShape2D at runtime on its own, so this draws a plain outline
# matching the Hitbox's actual current shape/position whenever it's
# monitoring (i.e. whenever a swing could actually land), for every
# weapon/variety -- including the stretched Ground Thrust override above,
# which is exactly what prompted this toggle.
func _draw_hitbox_debug() -> void:
	if not GameData.dev_show_hitboxes or not $Hitbox.monitoring:
		return
	var shape: RectangleShape2D = $Hitbox/CollisionShape2D.shape
	# 2026-12-23, real bug found (user: "the hitbox isnt correct") -- $Hitbox
	# itself (not just its CollisionShape2D child) gets repositioned for
	# facing by _update_facing_from_mouse() (0.0 facing right, -hb_width
	# facing left) and by several attack-specific overrides elsewhere (heavy
	# spin, etc.). This used to only read the child's own local offset,
	# silently ignoring $Hitbox's position -- so the drawn box never
	# reflected facing or those overrides at all. Both are children of
	# Elana (this script's own node), so summing their local positions gives
	# the correct offset in Elana's own _draw() space.
	var center: Vector2 = $Hitbox.position + $Hitbox/CollisionShape2D.position
	var rect := Rect2(center - shape.size / 2.0, shape.size)
	# 2026-12-23, user explicit: "show opacity for the hitbox a lil bit" --
	# a thin outline alone was too subtle to read at a glance; filled with
	# low alpha plus a solid-edge outline on top for definition.
	draw_rect(rect, Color(1.0, 0.1, 0.1, 0.25), true)
	draw_rect(rect, Color(1.0, 0.1, 0.1, 0.9), false, 2.0)

func _process(delta):
	_update_sprite(delta)
	_update_camera_zoom(delta)
	_update_camera_lock(delta)
	_update_camera_shake(delta)
	_update_elec_redraw()
	_count_nearby_enemies()  # temp diagnostic call -- logs on change, see its own comment
	if GameData.dev_show_hitboxes:
		queue_redraw()
	_tick_passives(delta)
	_tick_status_effects(delta)
	_tick_scout_weapon_drain(delta)
	# Glint's off scouting, or a cutscene/dialogue is playing — no attacking,
	# aiming, or herb-charging for Elana until it's over, on top of the
	# movement freeze in _physics_process. Also locked for the whole
	# prologue — she's canonically too weak to fight until Stone Being
	# actually grants her the power, not just during the cutscenes.
	if not GameData.glint_scouting and not GameData.in_cutscene and GameData.received_stone_being_power:
		_handle_attack_input(delta)
		_update_facing_from_mouse()
		_update_herb_state(delta)
	_update_herb_aura()

func _update_sprite(delta: float) -> void:
	if not _sprite:
		return
	# assets/elana_and_glint -- edge-tracking moved ahead of the flip_h/
	# position block below, so _attack_is_heavy_snapshot is already known
	# for this frame when the hammer-spin visual lock reads it (needs to
	# know NOW whether this swing is a warhammer heavy swing, not a frame
	# late).
	var attacking_now = is_attacking or is_plunge_attacking
	if attacking_now and not _was_attacking_anim:
		_fist_attack_anim = "attack_fist" if randi() % 2 == 0 else "attack_fist2"
		_attack_is_heavy_snapshot = is_heavy_attack
		_hitbox_was_live_this_swing = false
	_was_attacking_anim = attacking_now
	if $Hitbox.monitoring:
		_hitbox_was_live_this_swing = true
	if is_plunge_attacking and not _was_plunge_attacking_anim:
		_plunge_elapsed = 0.0
	_was_plunge_attacking_anim = is_plunge_attacking
	if is_plunge_attacking:
		_plunge_elapsed += delta
	if is_charging and not _was_charging_anim:
		_charge_elapsed = 0.0
	_was_charging_anim = is_charging
	if is_charging:
		_charge_elapsed += delta
	# assets/elana_and_glint -- true for the whole warhammer heavy swing
	# (windup through hammer_spin_end, including the post-swing cooldown
	# wait -- see _resolve_hammer_spin_phase()'s own "let the visual run
	# long" comment), not just while is_heavy_attack is still live. Used
	# both to keep the spin's own visual clock running (below) and to lock
	# flip_h/position against _heavy_warhammer()'s own alternating `facing`
	# (see that function's own comment) -- she'd otherwise visibly flip and
	# nudge sideways every other swing even though the art itself is locked
	# to _hammer_spin_visual_facing.
	var hammer_spin_visual_lock: bool = attacking_now and not is_plunge_attacking \
			and GameData.current_weapon == "warhammer" and _attack_is_heavy_snapshot
	if hammer_spin_visual_lock and not _was_hammer_spinning_anim:
		_hammer_spin_elapsed = 0.0
	_was_hammer_spinning_anim = hammer_spin_visual_lock
	if hammer_spin_visual_lock:
		_hammer_spin_elapsed += delta
	if is_wall_sliding and not _was_wall_sliding_anim:
		_wall_cling_elapsed = 0.0
	_was_wall_sliding_anim = is_wall_sliding
	if is_wall_sliding:
		_wall_cling_elapsed += delta
	if _wall_jump_anim_timer > 0.0:
		_wall_jump_anim_timer -= delta
	# assets/elana_new_moves_and_charges -- claw_arrive_cut fires the instant
	# the chain-grapple pull ends (falling edge of _grapple_timer > 0.0),
	# chain_claw only (nothing else ever sets _grapple_timer).
	var grappling_now: bool = _grapple_timer > 0.0
	if _was_grappling_anim and not grappling_now and GameData.current_weapon == "chain_claw":
		_chain_arrive_anim_timer = CHAIN_ARRIVE_ANIM_DURATION
	_was_grappling_anim = grappling_now
	if _chain_arrive_anim_timer > 0.0:
		_chain_arrive_anim_timer -= delta
	# assets/elana_new_moves_and_charges -- jump/fall_start/fall phase
	# tracking, see _air_fall_phase's own declaration comment. Computed here
	# (ahead of anim selection below) off last frame's is_playing() -- same
	# one-frame-lagged edge-detection shape as every other *_anim_timer in
	# this function.
	if is_on_floor() or velocity.y < 0.0:
		_air_fall_phase = 0
	elif _air_fall_phase == 0:
		_air_fall_phase = 1
	elif _air_fall_phase == 1 and not _sprite.is_playing():
		_air_fall_phase = 2

	var visual_facing: int = _hammer_spin_visual_facing if hammer_spin_visual_lock else facing
	_sprite.flip_h = visual_facing == -1
	# assets/elana_new_moves_and_charges -- "rotate Elana to the direction of
	# the pull" while the chain-grapple pull is live, so she visually tilts
	# toward wherever the anchor point actually is instead of staying level.
	# flip_h mirrors the art about its own vertical centerline rather than
	# negating the node's transform, so a flipped sprite's local "points
	# right" direction becomes local (-1,0); rotating that by the same
	# world angle as the unflipped case would land 180 degrees off, hence
	# the + PI only on the flipped side.
	if grappling_now and _grapple_direction != Vector2.ZERO:
		_sprite.flip_h = _grapple_direction.x < 0.0
		_sprite.rotation = _grapple_direction.angle() + (PI if _sprite.flip_h else 0.0)
	elif _sprite.rotation != 0.0:
		_sprite.rotation = 0.0
	# Sinks into webBridge tiles as wrap builds (2026-08-22, user request:
	# "elana should sink") -- webBridge only, not plain webFloor, matching
	# on_web_bridge_tile's own scope. Tracks web_wrap directly rather than
	# easing separately -- wrap itself already ramps smoothly and drops back
	# to 0 the instant she's no longer on a bridge, so this naturally follows
	# the same motion with no extra state needed.
	var web_sink: float = (web_wrap * WEB_BRIDGE_SINK_DEPTH) if on_web_bridge_tile else 0.0
	_sprite.position.y = _sprite_base_y + web_sink
	if is_wall_sliding:
		# assets/elana_and_glint -- wall_grab/wall_slide draw the wall itself
		# into the frame, its edge fixed at the frame's own middle, so the
		# sprite (not her actual collision body) has to shift sideways until
		# that middle lines up with the real wall surface instead of sitting
		# centered on her body like every other pose. flip_h here tracks
		# which side the wall is actually on (get_wall_normal), not her
		# mouse-aim facing -- those two can disagree while she's pinned to a
		# wall, but the art only knows "wall on my right" vs "wall on my left".
		var wall_normal_x: float = get_wall_normal().x
		_sprite.flip_h = wall_normal_x > 0.0
		_sprite.position.x = -signf(wall_normal_x) * ELANA_HALF_WIDTH
	else:
		_sprite.position.x = _sprite_base_x + (flip_offset_x if visual_facing == -1 else 0.0)

	# assets/elana_new -- jump/land dust. Checked here (every rendered frame)
	# rather than threaded through every _physics_process branch/return that
	# can move her, or every jump-buffer branch -- see _max_fall_speed's and
	# _just_jumped's own declaration comments for why those are set there.
	if is_on_floor() and not _was_on_floor:
		_elana_fx.land_dust(clampf(_max_fall_speed / absf(JUMP_VELOCITY), 0.5, 1.6))
		_max_fall_speed = 0.0
	_was_on_floor = is_on_floor()
	if _just_jumped:
		_elana_fx.jump_dust()
		_just_jumped = false

	# assets/elana_new -- dash ghost trail. Covers every dash AND dash attack
	# alike (plain air dash, Ground Thrust, Air Thrust, Spear's own heavy-
	# attack lunge), same "any dash or dash attack" scope the pack's own
	# README asks for. Replaced the old particle dot trail/streak line
	# entirely (user explicit, 2026-12-28: "replace with ghost only").
	var dashing_now: bool = is_air_dashing or _ground_thrust_timer > 0.0 or _air_thrust_timer > 0.0 or _spear_dash_timer > 0.0
	if dashing_now and not _was_dashing_fx:
		_elana_fx.start_dash()
	elif not dashing_now and _was_dashing_fx:
		_elana_fx.stop_dash()
	_was_dashing_fx = dashing_now

	var moving_now = abs(velocity.x) > 10.0
	# Bored idle — sticky once triggered. Moving/blocking only pauses the
	# countdown (or holds the already-triggered state) instead of resetting
	# it; only an actual attack, a hit taken, or leaving fist resets it.
	if GameData.current_weapon != "fist" or attacking_now:
		_idle_timer = 0.0
		_idle_normal_active = false
	elif not moving_now and not is_blocking:
		_idle_timer += delta
		if _idle_timer >= IDLE_NORMAL_THRESHOLD:
			_idle_normal_active = true
	# assets/elana_and_glint -- one idle_play_<weapon> fidget, played once
	# after standing fully still for 8-12s (re-rolled every time), then back
	# to the normal idle. Stops at once the moment she moves, attacks,
	# charges, gets hit, or does anything else below that isn't plain idle.
	var visual_weapon_for_idle_play: String = "fist" if _scout_visual_is_fist else GameData.current_weapon
	var idle_play_anim: String = "idle_play_" + _weapon_art_key(visual_weapon_for_idle_play)
	if _idle_play_active and _sprite.animation == idle_play_anim and not _sprite.is_playing():
		_idle_play_active = false
		_idle_play_timer = 0.0
		_idle_play_threshold = randf_range(8.0, 12.0)
	if moving_now or attacking_now or is_charging or is_stunned or is_dodging or is_air_dashing \
			or not is_on_floor() or is_wall_sliding or is_climbing or is_blocking:
		if _idle_play_timer != 0.0 or _idle_play_active:
			_idle_play_timer = 0.0
			_idle_play_active = false
	elif not _idle_play_active:
		_idle_play_timer += delta
		if _idle_play_timer >= _idle_play_threshold and _sprite.sprite_frames.has_animation(idle_play_anim):
			_idle_play_active = true
	# assets/intro_scene -- intro_scene.gd owns the sprite's animation
	# entirely while one of its scenes is running (story_* poses, idle_anim,
	# walk_anim) and would otherwise get fought every single frame by the
	# normal idle/walk/attack pick below. flip_h/position/dust/dash-trail
	# above still run as normal -- only animation selection is its own.
	if _intro_scene_driving_sprite:
		return
	var anim: String
	# Glint is the one who visually becomes the weapon, hovering at Elana's
	# side — she's detached and off scouting during this, so the weapon
	# shouldn't still show on Elana's own sprite even though
	# GameData.current_weapon stays the real, logically-equipped weapon
	# underneath (gameplay-wise, and for the scouting HP-drain cost — see
	# _tick_scout_weapon_drain()). Visual-only override, confined to anim
	# selection here. Keyed off _scout_visual_is_fist rather than
	# GameData.glint_scouting directly — see that var's own comment — so the
	# pose change happens inside the glow's swap callback, not the instant
	# scouting starts/ends.
	var visual_weapon: String = "fist" if _scout_visual_is_fist else GameData.current_weapon
	# Ladder climbing has no dedicated animation (assets/mine_decor/ladder.gd's
	# README: "If not, use her idle for now and tell me.") -- paused while she
	# holds still (no W/S held), playing while actively climbing/descending.
	if is_climbing:
		anim = "idle_" + visual_weapon
		if not _sprite.sprite_frames.has_animation(anim):
			anim = "idle"
		if _sprite.animation != anim:
			_sprite.play(anim)
		if Input.is_action_pressed("move_up") or Input.is_action_pressed("move_down"):
			if not _sprite.is_playing():
				_sprite.play(anim)
		else:
			_sprite.pause()
		return
	if attacking_now:
		anim = _resolve_attack_anim(visual_weapon)
	elif is_charging and _charge_anim_name(visual_weapon) != "":
		anim = _charge_anim_name(visual_weapon)
	elif is_dodging:
		anim = "dodge_roll" if _sprite.sprite_frames.has_animation("dodge_roll") else "walk"
	# assets/elana_new_moves_and_charges -- "she flies along the chain," then
	# "the claw is back on her hand and cuts" the instant the pull finishes.
	# Chain Claw's thrown-hook grapple only (nothing else sets _grapple_timer).
	elif grappling_now and _sprite.sprite_frames.has_animation("claw_pulled_by_chain"):
		anim = "claw_pulled_by_chain"
	elif _chain_arrive_anim_timer > 0.0 and _sprite.sprite_frames.has_animation("claw_arrive_cut"):
		anim = "claw_arrive_cut"
	elif _wall_jump_anim_timer > 0.0 and _sprite.sprite_frames.has_animation(_weapon_wall_anim("wall_jump", visual_weapon)):
		# She looks where she flies, wall behind her -- flip_h already tracks
		# facing (set to point away from the wall the instant she jumps), so
		# nothing extra is needed here beyond showing the pose itself.
		anim = _weapon_wall_anim("wall_jump", visual_weapon)
	elif is_wall_sliding:
		if _wall_cling_elapsed < WALL_GRAB_ANIM_DURATION and _sprite.sprite_frames.has_animation(_weapon_wall_anim("wall_grab", visual_weapon)):
			anim = _weapon_wall_anim("wall_grab", visual_weapon)
		elif _sprite.sprite_frames.has_animation(_weapon_wall_anim("wall_slide", visual_weapon)):
			anim = _weapon_wall_anim("wall_slide", visual_weapon)
		else:
			anim = "jump_" + visual_weapon
			if not _sprite.sprite_frames.has_animation(anim):
				anim = "jump"
	elif is_air_dashing:
		if visual_weapon == "fist":
			# assets/elana_new -- the one pose with no weapon in hand, so it's
			# only right while she's both dashing AND empty-handed; weapon air
			# dashes/dash-attacks fall through to their own air_dash_<weapon>
			# pose below (her hands are never empty in elana_dash's frames).
			anim = "dash"
		else:
			# assets/elana_new_moves_and_charges -- same frame-by-hand
			# playback as the weaponless "dash" pose (_update_dash_frame()
			# below), just a different sheet per weapon.
			anim = "air_dash_" + _weapon_art_key(visual_weapon)
			if not _sprite.sprite_frames.has_animation(anim):
				anim = "jump_" + visual_weapon
				if not _sprite.sprite_frames.has_animation(anim):
					anim = "jump"
	elif not is_on_floor():
		# assets/elana_new_moves_and_charges -- jump (rising) -> fall_start
		# (apex, once) -> fall (looping), each falling back to the weaponless
		# pose if this weapon has no dedicated one.
		match _air_fall_phase:
			1:
				# Art files use the abbreviated key ("hammer"/"claw"), not
				# GameData.current_weapon's own name ("warhammer"/"chain_claw")
				# -- without _weapon_art_key() those two always missed and
				# silently fell back to the weaponless fall_start/fall/jump.
				anim = "fall_" + _weapon_art_key(visual_weapon) + "_start"
				if not _sprite.sprite_frames.has_animation(anim):
					anim = "fall_start"
			2:
				anim = "fall_" + _weapon_art_key(visual_weapon)
				if not _sprite.sprite_frames.has_animation(anim):
					anim = "fall"
			_:
				anim = "jump_" + _weapon_art_key(visual_weapon)
				if not _sprite.sprite_frames.has_animation(anim):
					anim = "jump"
	elif moving_now:
		anim = "walk_" + visual_weapon
		if not _sprite.sprite_frames.has_animation(anim):
			anim = "walk"
	elif _idle_play_active:
		anim = idle_play_anim
	elif visual_weapon == "fist" and _idle_normal_active and _sprite.sprite_frames.has_animation("idle_normal"):
		anim = "idle_normal"
	else:
		anim = "idle_" + visual_weapon
		if not _sprite.sprite_frames.has_animation(anim):
			anim = "idle"
	# Only trigger play() when the animation actually changes — guarantees the
	# attack anim starts fresh exactly once and is left alone for the rest of
	# the swing, instead of depending on Godot's same-name replay behavior.
	if _sprite.animation != anim:
		# assets/elana_new -- the game's own attack speed/cooldown stay the
		# only source of truth for timing; this only stretches the sprite's
		# own playback to visually fill whatever duration attack() already
		# decided (see _attack_anim_duration's own declaration comment),
		# never the other way around.
		var target_duration: float = 0.0
		if attacking_now and _attack_anim_duration > 0.0:
			target_duration = _attack_anim_duration
		elif anim == "dodge_roll":
			target_duration = DODGE_DURATION
		elif anim == "hammer_spin" or anim == "hammer_spin_up":
			# assets/elana_and_glint -- user request: slow the spin's own art
			# playback by a lot. Purely visual (only stretches the sprite
			# further; never touches the real swing timing below) -- the
			# animation just lags behind the real alternating hits instead
			# of keeping pace with them.
			target_duration = HAMMER_SPIN_TURN_WINDOW * HAMMER_SPIN_VISUAL_SLOWDOWN
		elif anim == "hammer_spin_down":
			target_duration = HAMMER_SPIN_LAST_TURN_WINDOW * HAMMER_SPIN_VISUAL_SLOWDOWN
		if target_duration > 0.0:
			# assets/elana_and_glint -- generalized from a plain frame count to
			# a sum of each frame's own duration, so non-uniform per-frame
			# timing (the new per-move sheets' ms-proportion frames) still
			# stretches proportionally instead of being treated as if every
			# frame weighed the same. Identical result to before for every
			# existing animation, since those are all uniform (duration 1.0
			# per frame, so the sum equals the old frame_count exactly).
			var frame_count: int = _sprite.sprite_frames.get_frame_count(anim)
			var duration_units: float = 0.0
			for i in frame_count:
				duration_units += _sprite.sprite_frames.get_frame_duration(anim, i)
			var fps: float = _sprite.sprite_frames.get_animation_speed(anim)
			_sprite.play(anim, duration_units / (fps * target_duration))
		else:
			_sprite.play(anim)
		# assets/elana_new_moves_and_charges -- "after the charge start
		# elana_sword_heavy_up at its frame 2. The first two are the old
		# wind-up" -- now redundant since sword_charge/_more/_full already
		# show that windup during the hold. Only runs the instant the swing
		# itself starts (this whole block only fires once per anim change),
		# so the rest of the swing still advances normally from there.
		if anim == "sword_heavy_up" and is_heavy_attack:
			_sprite.frame = 2
	if anim == "dash" or anim.begins_with("air_dash_"):
		_update_dash_frame()

# assets/elana_dash -- 6 frames now instead of 4: 0 kicks off, 1/2 are the
# smears, 3/4 are the dash pose (loop at 12/s for as long as the dash
# lasts), 5 straightens up as it ends. Still driven by hand every frame off
# air_dash_timer rather than AnimatedSprite2D's own playback (same reason as
# before -- the real dash can end early from a wall/hit, and the loop has no
# fixed length to begin with). Intro (0/1/2) always plays out in full before
# anything else runs, even on a very short dash -- assets/elana_dash's own
# words: "do not skip the smears and do not make the dash longer."
func _update_dash_frame() -> void:
	_sprite.pause()
	var elapsed: float = AIR_DASH_DURATION - air_dash_timer
	if elapsed < DASH_INTRO_TICK * 3.0:
		_sprite.frame = mini(2, int(elapsed / DASH_INTRO_TICK))
	elif air_dash_timer <= DASH_OUTRO_TIME:
		_sprite.frame = 5
	else:
		var loop_elapsed: float = elapsed - DASH_INTRO_TICK * 3.0
		_sprite.frame = 3 + int(loop_elapsed / DASH_FRAME_TICK) % 2

# assets/elana_and_glint -- per-move attack art. Picks the exact animation
# for the swing in progress (which ground/air variety GameData.current_weapon
# is actually playing out, a heavy attack, or a plunge phase) instead of the
# one generic attack_<weapon> pose every swing used to share. Falls back to
# that old generic pose (or jump_<weapon> for an airborne one) wherever no
# pack has a dedicated sprite for a specific combination.
# assets/elana_new_moves_and_charges closed every gap the previous pack's own
# comment used to list here (Chain Claw's air Slam Down, Warhammer's air
# Base, and Fist's plunge all have real art now) -- fist is no longer
# excluded from the plunge branch below.
func _resolve_attack_anim(visual_weapon: String) -> String:
	if is_plunge_attacking or _plunge_landing:
		return _resolve_plunge_anim(visual_weapon)
	if visual_weapon == "fist" and not _attack_is_heavy_snapshot:
		return _resolve_fist_light_anim()
	if _attack_is_heavy_snapshot:
		return _resolve_heavy_anim(visual_weapon)
	return _resolve_variety_anim(visual_weapon)

func _resolve_fist_light_anim() -> String:
	if _current_swing_is_air:
		return "fist_air_slam"          # AirAttackVariety.SLAM_DOWN is fist's only air pick
	match _current_attack_variety:
		GroundAttackVariety.SWING_UP:
			return "fist_punch_up"
		GroundAttackVariety.SWING_DOWN:
			return "fist_punch_down"
	return _fist_attack_anim             # BASE -- unchanged alternating pose

func _resolve_variety_anim(visual_weapon: String) -> String:
	var fallback := "attack_" + visual_weapon
	if _current_swing_is_air:
		var air_name := ""
		match _current_air_variety:
			AirAttackVariety.BASE:
				# assets/elana_new_moves_and_charges -- "the same attack as on
				# the ground, same length and same hit. Only the legs are
				# different." New dedicated art, previously fell all the way
				# through to the jump_<weapon> fallback below. Art files use
				# the abbreviated key ("hammer_air_attack"/"claw_air_attack"),
				# so warhammer/chain_claw need _weapon_art_key() same as
				# every other per-weapon lookup -- without it those two
				# always missed.
				air_name = _weapon_art_key(visual_weapon) + "_air_attack"
			AirAttackVariety.SLAM_DOWN:
				# assets/elana_new_moves_and_charges -- Chain Claw's air Slam
				# Down is delivered as 3 separate phase sheets (start/fall/
				# land), same shape as the ground Swing Up's claw_up_* split
				# just below in _resolve_claw_swing_up() -- everyone else
				# still gets one flat "<weapon>_air_down" strip.
				if visual_weapon == "chain_claw":
					return _resolve_claw_air_down()
				air_name = visual_weapon + "_air_down"
			AirAttackVariety.AIR_THRUST:
				air_name = visual_weapon + "_air_dash"
		if air_name != "" and _sprite.sprite_frames.has_animation(air_name):
			return air_name
		# Chain Claw's air Slam Down / Warhammer's air Base -- no dedicated
		# sprite in this pack, agreed fallback to the airborne pose instead
		# of a grounded one.
		var jump_name := "jump_" + visual_weapon
		return jump_name if _sprite.sprite_frames.has_animation(jump_name) else "jump"
	match _current_attack_variety:
		GroundAttackVariety.SWING_UP:
			if visual_weapon == "chain_claw":
				return _resolve_claw_swing_up()
			var up_name: String = {"sword": "sword_up", "spear": "spear_up", "warhammer": "hammer_up"}.get(visual_weapon, "")
			return up_name if up_name != "" and _sprite.sprite_frames.has_animation(up_name) else fallback
		GroundAttackVariety.SWING_DOWN:
			var down_name: String = {"sword": "sword_slam", "warhammer": "hammer_down"}.get(visual_weapon, "")
			return down_name if down_name != "" and _sprite.sprite_frames.has_animation(down_name) else fallback
		GroundAttackVariety.SWEEP:
			var sweep_name := "claw_sweep" if visual_weapon == "chain_claw" else visual_weapon + "_sweep"
			return sweep_name if _sprite.sprite_frames.has_animation(sweep_name) else fallback
		GroundAttackVariety.GROUND_THRUST:
			var dash_name := "claw_dash" if visual_weapon == "chain_claw" else visual_weapon + "_dash"
			return dash_name if _sprite.sprite_frames.has_animation(dash_name) else fallback
	# BASE -- Warhammer's new "hammer_side" replaces the old baked attack_warhammer
	if visual_weapon == "warhammer" and _sprite.sprite_frames.has_animation("hammer_side"):
		return "hammer_side"
	return fallback

# Chain Claw's Swing Up is delivered as 3 separate sheets (start/rise/end)
# instead of one -- phased off the same $Hitbox.monitoring on/off the game's
# own swing already drives (see attack()'s shared branch), not a new timer,
# so it always matches the real swing exactly: not yet swung (start), mid-
# swing (rise), already swung and recovering (end).
func _resolve_claw_swing_up() -> String:
	if not _hitbox_was_live_this_swing and not $Hitbox.monitoring:
		return "claw_up_start"
	if $Hitbox.monitoring:
		return "claw_up_rise"
	return "claw_up_end"

# assets/elana_new_moves_and_charges -- same live-state phase split as
# _resolve_claw_swing_up() just above, for the air Slam Down's 3-sheet art
# (start/fall/land) instead of the one flat "<weapon>_air_down" strip every
# other weapon uses.
func _resolve_claw_air_down() -> String:
	if not _hitbox_was_live_this_swing and not $Hitbox.monitoring:
		return "claw_air_down_start"
	if $Hitbox.monitoring:
		return "claw_air_down_fall"
	return "claw_air_down_land"

# Heavy attacks play at natural speed already (_attack_anim_duration stays
# 0.0 for all of these -- see attack()/heavy_attack()'s own comments), so no
# stretching is needed here, only picking which phase to show. Fist and
# Warhammer are the only two with a real sub-phase split; both key off live
# state the existing heavy-attack code already drives ($Hitbox.monitoring,
# is_heavy_attack itself) rather than a guessed timer.
func _resolve_heavy_anim(visual_weapon: String) -> String:
	match visual_weapon:
		"fist":
			if is_heavy_attack:
				return "fist_uppercut_rise" if $Hitbox.monitoring else "fist_uppercut_start"
			return "fist_uppercut_end"
		"sword":
			return "sword_heavy_up"
		"spear":
			return "spear_charged_dash"
		"warhammer":
			return _resolve_hammer_spin_phase()
		"chain_claw":
			# assets/elana_new_moves_and_charges -- the throw itself, then holds
			# the last frame (her hand still out, chain still attached) for the
			# rest of the swing. The grapple PULL that can follow (if the chain
			# lands on a wall/blocked target) isn't part of this attack's own
			# is_attacking window by the time it actually starts (the throw's
			# cooldown is long done) -- handled as its own top-level branch
			# below instead, off _grapple_timer directly.
			return "claw_shoot"
	return "attack_" + visual_weapon

# _heavy_warhammer()'s 5-swing sequence is fixed, never player-held: each
# swing is HAMMER_SPIN_TURN_ACTIVE hitbox-on + HAMMER_SPIN_TURN_GAP gap,
# except the last swing (no trailing gap) -- see _heavy_warhammer()'s own
# timings. Swing 1 gets a slow ramp-up, swings 2-4 play flat, swing 5 gets a
# mirrored ramp-down.
const HAMMER_SPIN_TURN_ACTIVE: float = 0.12
const HAMMER_SPIN_TURN_GAP: float = 0.05
const HAMMER_SPIN_TURN_WINDOW: float = HAMMER_SPIN_TURN_ACTIVE + HAMMER_SPIN_TURN_GAP  # swings 1-4
const HAMMER_SPIN_LAST_TURN_WINDOW: float = HAMMER_SPIN_TURN_ACTIVE                    # swing 5, no gap after
# User request, 2027-01-01: "slow the animation by a lot" -- art-only, the
# swing's own real timing above is untouched. The visual's own phase
# boundaries below are scaled by the same factor and run on their own
# clock (_hammer_spin_elapsed keeps counting through the post-swing
# cooldown too -- see hammer_spin_visual_lock's own comment), so the slowed
# ramp-up/ramp-down actually get to finish playing instead of being cut
# short by the real 800ms swing -- user-approved tradeoff: on a very fast
# attack-speed build the tail could still occasionally get cut by whatever
# she does next, since nothing holds her there waiting for it.
const HAMMER_SPIN_VISUAL_SLOWDOWN: float = 2.0
const HAMMER_SPIN_VISUAL_UP_END: float = HAMMER_SPIN_TURN_WINDOW * HAMMER_SPIN_VISUAL_SLOWDOWN
const HAMMER_SPIN_VISUAL_DOWN_START: float = 4.0 * HAMMER_SPIN_TURN_WINDOW * HAMMER_SPIN_VISUAL_SLOWDOWN
const HAMMER_SPIN_VISUAL_TOTAL: float = HAMMER_SPIN_VISUAL_DOWN_START + HAMMER_SPIN_LAST_TURN_WINDOW * HAMMER_SPIN_VISUAL_SLOWDOWN

func _resolve_hammer_spin_phase() -> String:
	if _hammer_spin_elapsed >= HAMMER_SPIN_VISUAL_TOTAL:
		return "hammer_spin_end"
	if _hammer_spin_elapsed < HAMMER_SPIN_VISUAL_UP_END:
		return "hammer_spin_up"
	if _hammer_spin_elapsed < HAMMER_SPIN_VISUAL_DOWN_START:
		return "hammer_spin"
	return "hammer_spin_down"

# Fist has no plunge art at all in this pack (an agreed, confirmed gap) --
# callers skip this entirely for fist, falling back to the normal attack/
# charge/idle resolution instead, same as before this pack existed.
# User report, 2027-01-01: "i dont see the hammer fall. only hammer start on
# the plunge" -- plunge has no minimum height (she can trigger one barely
# airborne) and always falls at a fixed PLUNGE_SPEED (325px/s), so hammer's
# windup threshold needed real fall distance just to ever reach "fall" at
# all. User's follow-up: "remove the start frames instead. just use the
# fall frames" -- hammer skips the windup entirely now (see
# _resolve_plunge_anim below), plunge_hammer_start is unused. Sword/spear/
# claw are untouched.
const PLUNGE_START_MS := {"sword": 90.0, "spear": 90.0, "claw": 145.0}

# Shared weapon-id -> art-file-prefix mapping -- GameData.current_weapon
# uses "warhammer"/"chain_claw", but the art pack's own file names (and this
# function's callers) all shorten those to "hammer"/"claw".
func _weapon_art_key(visual_weapon: String) -> String:
	return "hammer" if visual_weapon == "warhammer" else ("claw" if visual_weapon == "chain_claw" else visual_weapon)

# assets/elana_new_moves_and_charges -- "these replace wall_grab, wall_slide
# and wall_jump while she has that weapon. Without a weapon the old ones
# stay." Fist keeps the original weaponless pose (no per-weapon art for it).
func _weapon_wall_anim(base: String, visual_weapon: String) -> String:
	if visual_weapon == "fist":
		return base
	var per_weapon := base + "_" + _weapon_art_key(visual_weapon)
	return per_weapon if _sprite.sprite_frames.has_animation(per_weapon) else base

func _resolve_plunge_anim(visual_weapon: String) -> String:
	var key := _weapon_art_key(visual_weapon)
	if _plunge_landing:
		return "plunge_" + key + "_land"
	if key == "hammer":
		return "plunge_hammer_fall"
	if _plunge_elapsed < PLUNGE_START_MS.get(key, 90.0) / 1000.0:
		return "plunge_" + key + "_start"
	return "plunge_" + key + "_fall"

# Fist, Spear, Sword, Warhammer and Chain Claw all have charge-hold art now
# (assets/elana_new_moves_and_charges added the last 3 -- Sword/Chain Claw
# used to fall straight through to the normal idle/walk resolution below).
# Every 3-stage weapon reuses Spear's original 0.4/0.8 pacing (confirmed
# cosmetic-only with the user there already -- the real CHARGE_THRESHOLD/
# heavy_attack() timing is untouched, this just picks which picture shows).
func _charge_anim_name(visual_weapon: String) -> String:
	match visual_weapon:
		"fist":
			return "fist_uppercut_charge"
		"warhammer":
			return _charge_tier_anim_name("hammer_spin_charge")
		"spear":
			return _charge_tier_anim_name("spear_charge")
		"sword":
			return _charge_tier_anim_name("sword_charge")
		"chain_claw":
			return _charge_tier_anim_name("claw_charge_spin", "_slow", "_fast", "_full")
	return ""

func _charge_tier_anim_name(base: String, weak_suffix := "", more_suffix := "_more", full_suffix := "_full") -> String:
	if _charge_elapsed < 0.4:
		return base + weak_suffix
	elif _charge_elapsed < 0.8:
		return base + more_suffix
	return base + full_suffix

func _update_camera_zoom(delta: float) -> void:
	# Checked first (2026-08-22) -- the two dev fixed-zoom toggles are mutually
	# exclusive (hud.gd's toggle handlers turn the other off), but ordering
	# it ahead of dev_fixed_zoom_1x below costs nothing and avoids relying on
	# that alone if that ever changes.
	if GameData.dev_fixed_zoom_0_1x:
		$Camera.zoom = $Camera.zoom.lerp(Vector2(0.1, 0.1), 5.0 * delta)
		return
	if GameData.dev_fixed_zoom_1x:
		$Camera.zoom = $Camera.zoom.lerp(Vector2(1.5, 1.5), 5.0 * delta)
		return
	# Boss arena reveal — overrides the normal context-based zoom entirely and
	# stays wide indefinitely once set (nothing clears it automatically; a
	# future "boss defeated" trigger would be the one to turn it back off).
	# boss_zoom_active and camera_locked now flip on together in one step
	# (dialog_marker.gd's BossCameraLock()) — no separate intermediate
	# cutscene zoom stage anymore; the pan/roar/knockup reveal beat before it
	# (Boss1NormalEntrance()) deliberately leaves zoom untouched. Slower
	# than the 5.0 rate every combat zoom pop above uses (those are meant to
	# be quick, punchy reactions) — this is a one-shot cinematic zoom, so a
	# gentler ease reads as smooth rather than snappy. GameData.boss_zoom_level
	# (2026-08-22, was a hardcoded BOSS_ZOOM const here) -- per-boss
	# overridable, see its own declaration comment.
	if GameData.boss_zoom_active:
		$Camera.zoom = $Camera.zoom.lerp(GameData.boss_zoom_level, 1.5 * delta)
		return
	var zoom_active := false
	if is_plunge_attacking:
		_zoom_target = Vector2(2.6, 2.6)
		_zoom_lerp_speed = 5.0
		zoom_active = true
	elif _grapple_timer > 0.0:
		_zoom_target = Vector2(2.8, 2.8)
		_zoom_lerp_speed = 5.0
		zoom_active = true
	elif is_air_dashing:
		_zoom_target = Vector2(3.3, 3.3)
		_zoom_lerp_speed = 5.0
		zoom_active = true
	elif is_heavy_attack and GameData.current_weapon == "spear":
		_zoom_target = Vector2(3.3, 3.3)
		_zoom_lerp_speed = 5.0
		zoom_active = true
	elif not is_on_floor() and not can_double_jump and GameData.double_jump_enabled:
		_zoom_target = Vector2(3.0, 3.0)
		_zoom_lerp_speed = 5.0
		zoom_active = true
	elif not is_on_floor():
		_zoom_target = Vector2(3.3, 3.3)
		_zoom_lerp_speed = 5.0
		zoom_active = true
	elif abs(velocity.x) > 0.0 and not is_dodging:
		_zoom_target = Vector2(3.7, 3.7)
		_zoom_lerp_speed = 5.0
		zoom_active = true
	if zoom_active:
		_zoom_return_timer = 0.4
	else:
		_zoom_return_timer = max(0.0, _zoom_return_timer - delta)
		if _zoom_return_timer <= 0.0:
			_zoom_target = Vector2(4.0, 4.0)
			_zoom_lerp_speed = 5.0
	$Camera.zoom = $Camera.zoom.lerp(_zoom_target, _zoom_lerp_speed * delta)

# Public — call from anywhere a heavy impact happens (warhammer heavy hits,
# Fire Blast, plunge landing, taking a big hit). Additive and clamped, so
# several triggers landing close together don't overshoot past full shake.
func add_camera_trauma(amount: float) -> void:
	_shake_trauma = min(1.0, _shake_trauma + amount)

# Shared by both NaN-position check points. Always recovers to
# _last_valid_position (never teleports to the checkpoint — that was more
# disruptive than the bug itself, per user feedback).
func _recover_from_nan() -> void:
	_nan_recovery_streak += 1
	global_position = _last_valid_position
	_last_recovery_position = global_position
	velocity = Vector2.ZERO

# While GameData.camera_locked is true (boss-arena reveal cutscene — see
# dialog_marker.gd), keeps $Camera's own native limit_left/top/right/
# bottom synced to GameData.camera_bounds — NOT manual per-frame offset math
# like this used to do. The engine clamps its own rendered camera position
# directly against those limits, so there's no "assumed position vs. actual
# position" to fall out of sync (that's what caused the jump-triggered
# wonkiness with the old camera_offset_base-based approach — it worked from
# Elana's exact global_position each frame, an assumption a fast jump could
# outrun before the lerp caught up). Limits apply correctly regardless of
# drag/smoothing settings, so nothing else needs touching for this. Once
# cleared (reset_boss_camera(), on boss death or her own respawn), limits
# are restored to their captured "unlimited" defaults from _ready().
func _update_camera_lock(delta: float) -> void:
	# A scripted pan-tween (dialog_marker.gd's CAMERA_PAN cutscene) owns
	# camera_offset_base directly right now — touching it here too would
	# fight the tween's own animation every frame instead of leaving it in
	# sole control.
	if GameData.camera_pan_active:
		return
	if GameData.camera_locked:
		# An empty bounds rect means no boss-provided bounds (e.g. a future
		# boss without get_camera_bounds()) — leave whatever limits are
		# already applied rather than clamping to a single point at (0,0).
		if GameData.camera_bounds.size != Vector2.ZERO:
			$Camera.limit_left = int(GameData.camera_bounds.position.x)
			$Camera.limit_right = int(GameData.camera_bounds.end.x)
			$Camera.limit_top = int(GameData.camera_bounds.position.y)
			$Camera.limit_bottom = int(GameData.camera_bounds.end.y)
	else:
		$Camera.limit_left = _default_camera_limit_left
		$Camera.limit_top = _default_camera_limit_top
		$Camera.limit_right = _default_camera_limit_right
		$Camera.limit_bottom = _default_camera_limit_bottom
	# No lock-driven offset anymore — bounding is entirely the native
	# limits' job now, so this just decays back to zero same as always.
	camera_offset_base = camera_offset_base.lerp(Vector2.ZERO, 5.0 * delta)

func _update_camera_shake(delta: float) -> void:
	if _shake_trauma > 0.0:
		_shake_trauma = max(0.0, _shake_trauma - SHAKE_DECAY * delta)
	if not GameData.screen_shake_enabled or _shake_trauma <= 0.0:
		$Camera.offset = camera_offset_base
		return
	var amount = _shake_trauma * _shake_trauma
	var shake_offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * SHAKE_MAX_OFFSET * amount
	$Camera.offset = camera_offset_base + shake_offset

func _update_elec_redraw() -> void:
	var elec_active = GameData.elemental_active and GameData.elemental_element == "elec"
	if elec_active or _elec_was_active != elec_active:
		queue_redraw()
	_elec_was_active = elec_active

func _handle_attack_input(delta: float) -> void:
	var transforming = GameData.transform_delay_timer > 0.0
	# 2026-09-05, real bug found (user: "why does somtimes i cant attack
	# whn capturd?"): apply_trap() always sets is_stunned=true alongside
	# is_trapped=true (that's how it locks movement), but this gate never
	# carved out an exception for is_trapped -- it silently blocked
	# starting any NEW attack for the entire time she was trapped,
	# directly contradicting apply_trap()'s own documented intent
	# ("attacking is untouched... escaping a trap by fighting back is the
	# whole point"). Affects every is_trapped-based enemy (Ceiling Grabber,
	# Mantrap), not just one.
	if (is_stunned and not is_trapped) or is_blocking:
		return
	# User explicit: "disable attack for 0.2 seconds after swing up" (chain
	# claw's self-rise) -- a plain post-rise lockout, separate from the
	# normal is_attacking/cooldown gate below.
	if _chain_claw_rise_lock_timer > 0.0:
		return
	# Wall-jumping (the same commitment window _update_facing_from_mouse()
	# already locks facing during) locks out attacking entirely, except
	# she can still charge into Chain Claw's heavy attack (the hook) —
	# light attacks of any weapon, and heavy attacks of every OTHER
	# weapon, stay blocked for the whole window.
	if _wall_jump_input_locked and GameData.current_weapon != "chain_claw":
		return
	# In water: no plunge (falls through to a normal light attack instead)
	# and no charging into a heavy attack — light attacks only. Also no
	# light attack at all while wall-jump-locked (see above) — even with
	# chain_claw exempted from the early return, only charging through to
	# the heavy release is allowed during that window, not a light tap.
	# Fully web-wrapped (2026-08-22, user request: "when elana is web
	# wrapped 100%, disable light attack. only allow heavy attack") also
	# blocks this branch specifically -- NOT the whole function, since the
	# charge-accumulation block right below (and heavy_attack() itself,
	# triggered on "attack" release elsewhere) must keep working: a charged
	# attack is her only escape from full wrap (see heavy_attack()).
	if web_wrap < 1.0 and not _wall_jump_input_locked and Input.is_action_just_pressed("attack") and not is_attacking and not is_plunge_attacking and not is_charging and not transforming:
		if not is_on_floor() and not _in_water and Input.is_action_pressed("move_down"):
			_start_plunge()
		else:
			attack()
	if not _in_water and not is_attacking and not is_plunge_attacking and not is_charging and not transforming:
		if Input.is_action_pressed("attack"):
			# 2026-12-23, user explicit: "down + plunge + airborne" -- the
			# just_pressed check above only catches a plunge if move_down
			# was ALREADY held on the exact frame attack was first pressed;
			# if the down press landed a moment later (or the first press
			# happened to fire on a frame where is_on_floor() was still
			# momentarily true, e.g. right as a knockup launch starts),
			# holding attack afterward just silently built toward a heavy-
			# attack charge instead -- not what you want when you're
			# clearly going for a plunge. Now checked continuously every
			# frame the attack button is held: airborne + holding down
			# always diverts into a plunge instead of accumulating charge,
			# regardless of what the single just_pressed frame saw.
			if not is_on_floor() and not _in_water and Input.is_action_pressed("move_down"):
				charge_timer = 0.0
				_start_plunge()
			else:
				charge_timer += delta
				if charge_timer >= CHARGE_THRESHOLD:
					is_charging = true
		else:
			charge_timer = 0.0

func _update_facing_from_mouse() -> void:
	# Fully web-wrapped also locks facing (2026-08-22, user request: "hold
	# directional movement too. so she cant face left or right") -- same
	# guard style as the other lock windows here, just one more condition.
	# 2026-12-23, user explicit: "flip the sprite for the thrust" -- Ground
	# Thrust had no lock here at all, so facing (and the sprite with it)
	# could flip mid-dash off live mouse position even though her actual
	# dash velocity (locked in at swing start) never changes direction --
	# same lock shape as the other special-movement states below.
	if web_wrap < 1.0 and not is_plunge_attacking and not _is_spinning and not _wall_jump_input_locked and _ground_thrust_timer <= 0.0:
		var mouse_pos = get_global_mouse_position()
		var hb_width = _override_hitbox_size.x if _override_hitbox_size.x > 0 else GameData.weapon_hitbox_size.x
		if mouse_pos.x > global_position.x:
			$Hitbox.position.x = 0.0
			facing = 1
		else:
			$Hitbox.position.x = -hb_width
			facing = -1

# Passive defenses upkeep: Last Stand cooldown, Iron Body barrier,
# HP regen with overheal→shield conversion, shield aura visual
func _tick_passives(delta: float) -> void:
	if GameData.last_stand_cd > 0.0:
		GameData.last_stand_cd = max(0.0, GameData.last_stand_cd - delta)
	if GameData.dev_no_cooldowns:
		GameData.last_stand_cd = 0.0
	# Iron Body — accumulate no-damage timer; grant barrier when 20s reached
	if GameData.iron_body_pct > 0.0 and GameData.hp > 0:
		_iron_body_timer += delta
		if _iron_body_timer >= 20.0:
			_iron_body_timer = 0.0
			var ib_cap = GameData.max_hp * GameData.iron_body_pct
			if _iron_body_shield_hp < ib_cap:
				_iron_body_shield_hp = ib_cap
				GameData.passive_shield_hp = min(float(GameData.max_hp), _overheal_shield_hp + _iron_body_shield_hp)
	var total_regen = GameData.hp_regen + GameData.hp_regen_herb_bonus * (1.0 + GameData.herb_heal_bonus)
	if total_regen > 0.0 and GameData.hp > 0:
		var new_hp = GameData.hp + total_regen * delta
		if new_hp > GameData.max_hp and GameData.overheal_conv > 0.0:
			var overflow = new_hp - GameData.max_hp
			var oh_cap = GameData.max_hp * 0.50
			var can_add = max(0.0, oh_cap - _overheal_shield_hp)
			if can_add > 0.0:
				var gain = min(overflow * GameData.overheal_conv, can_add)
				_overheal_shield_hp += gain
				GameData.passive_shield_hp = min(float(GameData.max_hp), _overheal_shield_hp + _iron_body_shield_hp)
			new_hp = GameData.max_hp
		GameData.hp = min(GameData.max_hp, new_hp)
	# Voltangler mini-boss reward (2026-08-23) -- 1% max_hp/sec while
	# touching water, permanent once he's been defeated. Plain additive
	# heal capped at max_hp, no overheal spillover -- simpler than the
	# regen block above on purpose, matches the user's own flat framing
	# ("elana can heal 1% per second max hp when touching water").
	if GameData.voltangler_defeated and _in_water and GameData.hp > 0:
		GameData.hp = min(GameData.max_hp, GameData.hp + GameData.max_hp * GameData.VOLTANGLER_WATER_HEAL_PCT_PER_SEC * delta)
	# Hollowscale shell (assets/hollowscale) -- edge-triggered, not a
	# continuous per-frame sync like herb_aura above, because show_shell()/
	# hide_shell() aren't idempotent no-ops the way herb_aura's setters are:
	# calling hide_shell() every frame while the shell just broke would stomp
	# break_shell()'s own flash/piece-burst animation before it finishes. The
	# hit-block itself calls break_shell() directly in take_damage(); this
	# only handles "cooldown just finished" (show it) and "buff unequipped
	# mid-game, e.g. a respec" (hide it).
	if _hollowscale:
		var hs_ready = GameData.hollowscale_unlocked and GameData.hollowscale_cooldown <= 0.0
		if hs_ready and not _hollowscale_was_ready:
			_hollowscale.show_shell()
		_hollowscale_was_ready = hs_ready
		if not GameData.hollowscale_unlocked and _hollowscale_was_unlocked:
			_hollowscale.hide_shell()
		_hollowscale_was_unlocked = GameData.hollowscale_unlocked

const SCOUT_HP_DRAIN_PER_SEC: float = 2.0

# Cost of keeping the current weapon equipped while Glint's off scouting —
# she no longer force-reverts to fist the instant scouting starts (see the
# scout_glint input handler), so this is what actually makes leaving a
# weapon transformed active while detached cost something. Fist has no
# Glint HP pool to drain (same guard glint_take_hit() itself uses), so
# there's nothing to lose while unarmed. If this drains her to 0 mid-scout,
# she doesn't revert immediately/mid-flight — that's check_weapon_depletion(),
# called once scouting fully ends (glint.gd's _process_scouting()), same as
# every other Glint-HP-cost path in this file already defers to.
func _tick_scout_weapon_drain(delta: float) -> void:
	if not GameData.glint_scouting or GameData.current_weapon == "fist":
		return
	GameData.glint_hp = max(0.0, GameData.glint_hp - SCOUT_HP_DRAIN_PER_SEC * delta)

# Blessing #3 — slows every active enemy and enemy projectile in the room;
# Elana is unaffected. No new slow mechanic: reuses the existing apply_slow()
# built for hazards.
func _trigger_danger_sense() -> void:
	if _is_dead or GameData.danger_sense_cooldown > 0.0:
		return
	GameData.danger_sense_cooldown = GameData.DANGER_SENSE_COOLDOWN
	GameData.danger_sense_active_timer = GameData.DANGER_SENSE_DURATION
	GameData.spawn_float_text("DANGER SENSE", global_position, Color(0.85, 0.35, 0.85))
	HUD.flash_danger_sense_overlay(GameData.DANGER_SENSE_DURATION)
	var targets = get_tree().get_nodes_in_group("enemies") + get_tree().get_nodes_in_group("enemy_projectiles")
	for target in targets:
		if target.has_method("apply_slow"):
			target.apply_slow(GameData.DANGER_SENSE_SLOW_FACTOR, GameData.DANGER_SENSE_DURATION)

# Herb right-click charge tracking + cleanup when the herb expires
func _update_herb_state(delta: float) -> void:
	if GameData.active_herb != null and not (HUD.inventory_open or HUD.char_screen_open or HUD.skill_tree_open or HUD._options_open):
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			herb_charge_timer += delta
			if herb_charge_timer >= HERB_CHARGE_THRESHOLD and not is_herb_charging:
				is_herb_charging = true
				if GameData.active_herb.item_id == "herbElementalElec":
					_herb_storm()
				elif GameData.active_herb.item_id == "herbHeal":
					_start_life_barrier()
		elif not is_herb_charging:
			herb_charge_timer = 0.0
	# Herb expiry cleanup
	if GameData.active_herb == null:
		if _storm_active:
			_storm_active = false
		if _blood_fury_active:
			_blood_fury_active = false
			GameData.damage_multiplier = 1.0
			if GameData.herb_drain_multiplier == 1.5:
				GameData.herb_drain_multiplier = 1.0
			_blood_fury_visual.stop()
		if _life_barrier_active:
			_stop_life_barrier()
		if is_herb_charging:
			is_herb_charging = false
			herb_charge_timer = 0.0
		_herb_skill_pending = false
	# Fire an airborne-released charged skill the instant she lands
	if _herb_skill_pending and is_on_floor():
		_herb_skill_pending = false
		is_herb_charging = false
		_trigger_herb_skill()
		_start_herb_cast_lock()
	if _casting_herb_skill:
		_cast_lock_timer -= delta
		if _cast_lock_timer <= 0.0:
			_casting_herb_skill = false

func _start_herb_cast_lock() -> void:
	_casting_herb_skill = true
	_cast_lock_timer = HERB_CAST_LOCK_DURATION

# herb_aura.gd AND hollowscale.gd each do their own get_parent().add_child.
# call_deferred(...) in _ready() to attach a sibling overlay node under US
# (herb_aura's "front" layer, hollowscale's flying "pieces"). Right after a
# real room change (change_scene_to_file), Elana herself is still
# mid-instantiation when a *static* child's _ready() would fire, so that
# deferred call lands while we're still "busy adding children" and silently
# fails forever (Godot doesn't retry a deferred call that errors). Building
# both here instead, one frame after our own _ready(), guarantees we've
# fully settled into the tree first, so their own deferred attach always
# lands clean. Do not move either back into elana.tscn as a static child.
func _setup_body_effects() -> void:
	await get_tree().process_frame
	if not is_instance_valid(self) or not _sprite:
		return
	var aura := HerbAura.new()
	aura.name = "HerbAura"
	aura.body = _sprite
	aura.swings = [_scarf, _ponytail]
	add_child(aura)
	move_child(aura, _sprite.get_index())
	_herb_aura = aura
	# assets/glint_light -- Glint's own herb-colored light/sprite tint. It
	# replaced the old HerbGlow light (used to be HerbAura's "glow on the
	# walls" slot above) and the modulate-lerp herb tint glint.gd used to do
	# in _update_color(), so there's only ever one system doing this now.
	_glint_light = get_node_or_null("Glint/Sprite2D/GlintLight")
	# assets/hollowscale -- drawn in front of HerbAura, behind the sprite (per
	# both packs' own README stack order: HerbAura, Hollowscale, sprite).
	var shell := HollowscaleShell.new()
	shell.name = "Hollowscale"
	shell.body = _sprite
	shell.swings = [_scarf, _ponytail]
	add_child(shell)
	move_child(shell, _sprite.get_index())
	_hollowscale = shell
	if GameData.hollowscale_unlocked and GameData.hollowscale_cooldown <= 0.0:
		_hollowscale.show_shell(true)
	else:
		_hollowscale.hide_shell()

# Keeps the herb_aura glow (assets/herb_aura) in sync with GameData's own
# herb state. Runs every frame unconditionally (not just while herb input is
# allowed) so the aura doesn't vanish mid-cutscene, and re-derives everything
# from live GameData each time, so a save load / respawn / room change just
# falls out of the normal frame update with no extra resync hook needed.
# Elana's weapon art has no separate sprite layer (it's baked into her own
# body frames per weapon), so the aura only ever wraps her body -- "weapon"
# is left unset and set_integrated() currently has no extra visual effect.
func _update_herb_aura() -> void:
	if not _herb_aura:
		return
	var herb_id: String = HUD.HERB_GAUGE_IDS.get(GameData.active_herb.item_id, "") if GameData.active_herb != null else ""
	if herb_id != _herb_aura_last_herb:
		_herb_aura.set_herb(herb_id)
		if _glint_light:
			_glint_light.set_herb(herb_id)
		_herb_aura_last_herb = herb_id
	var integrated: bool = GameData.get_glint_skill_level("g_herb_integration") >= 1
	if integrated != _herb_aura_last_integrated:
		_herb_aura.set_integrated(integrated)
		_herb_aura_last_integrated = integrated
	if GameData.active_herb != null and GameData.herb_max_timer > 0.0:
		_herb_aura.set_level(clampf(GameData.herb_timer / GameData.herb_max_timer, 0.0, 1.0))

# Flat penalty applied whenever slow_factor < 1.0 (ANY active slow source —
# Ice Wisp, Slow Node, Pollen Puffer, Frost Beam, Elemental Golem's Winter
# Slumber, etc.), not scaled to how strong that particular slow is. One
# consistent rule for every slow in the game, applied in the single place
# every attack path (light/heavy, every weapon) already funnels through for
# its cooldown, instead of each slow source needing its own attack-speed
# handling.
const SLOWED_ATTACK_SPEED_PENALTY: float = 1.25  # -25% attack speed

func get_attack_cooldown() -> float:
	var as_clamped = clamp(float(GameData.attack_speed_stat + GameData.weapon_attack_speed + GameData.attack_speed_herb_bonus), 0.0, 100.0)
	var reduction = ATTACK_SPEED_R_MAX * pow(as_clamped / 100.0, ATTACK_SPEED_P)
	var cooldown = max(0.01, GameData.weapon_base_cooldown - reduction)
	if slow_factor < 1.0:
		cooldown *= SLOWED_ATTACK_SPEED_PENALTY
	return cooldown

func _spawn_shockwave() -> void:
	var sw = preload("res://shockwave.gd").new()
	var tip_x = facing * GameData.weapon_hitbox_size.x
	sw.global_position = global_position + Vector2(tip_x, 0.0)
	sw.direction = facing
	sw.damage = max(1, _melee_base_damage(GameData.shockwave_pct))
	sw.source = self
	get_parent().add_child(sw)

# 2026-09-06, per-weapon rosters/rules given by the user (user explicit:
# "bring back variety to fist" -- the fist exclusion from the previous
# pass is gone). Random roll within whatever pool applies -- see this
# file's own header comment above GroundAttackVariety for the full
# per-weapon breakdown and why hammer/chain_claw are special-cased here.
# 2026-12-23, user explicit: full weighted-pool rework for Sword/Chain
# Claw/Spear/Warhammer -- each now has its own enemy-count-based (and, for
# Sword/Chain Claw/Spear, low-HP-based) weight table instead of a flat
# random pick. Fist and the chain_claw pre-unlock gate are untouched.
const NEARBY_ENEMY_RADIUS: float = 65.0  # user explicit: "make enemy detection counter radius be 65"
const LOW_HP_THRESHOLD: float = 0.20
var _last_nearby_enemy_count_logged: int = -1  # temp diagnostic, see _count_nearby_enemies()

# 2026-12-23, user explicit: "lets not do varieties if no enemies within
# the attackbox." Real bug found via direct comparison against an actual
# landed hit (user: "its the hangtime from the base air attack" despite
# this check saying nothing was in range): treating each enemy as a bare
# point at its global_position ignores that its real hittable body is its
# Hurtbox child's own collision shape, which can be considerably larger
# than and offset from that root point (training_dummy.gd's own Hurtbox is
# 20x40, centered 20px above its root) -- a real overlap was landing well
# outside what a point-check could ever see. Does a real rect-vs-rect
# check against each enemy's actual Hurtbox shape now, same as the genuine
# collision system, instead of approximating with a bare point. Falls back
# to a small generic box for anything without a recognizable Hurtbox setup.
# 2026-12-23, see the hangtime check's own comment -- true if at least one
# enemy hit this swing is currently airborne (duck-typed is_on_floor()
# check, same safety pattern used elsewhere for optional methods/fields).
func _any_hit_enemy_airborne() -> bool:
	for e in _hit_this_swing:
		if is_instance_valid(e) and e.has_method("is_on_floor") and not e.is_on_floor():
			return true
	return false

func _enemy_in_attack_range(in_air: bool) -> bool:
	return _attack_range_enemy_states(in_air)["any_enemy"]

# 2026-12-23, user explicit: "if elana is airborne no enemy is airborne
# (all is on floor) it does not do the air attack instead... and instead
# do ground attacks" -- shared by _enemy_in_attack_range() (just the
# any_enemy fact) and attack()'s own ground-vs-air override (needs
# any_airborne too), same box/overlap logic either way.
func _attack_range_enemy_states(in_air: bool) -> Dictionary:
	var size: Vector2 = _get_air_hitbox_size() if in_air else GameData.weapon_hitbox_size
	var half: Vector2 = size * 0.5
	var center: Vector2 = global_position + Vector2(facing * half.x, 0.0)
	var my_rect := Rect2(center - half, size)
	var any_enemy := false
	var any_airborne := false
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not (e is Node2D):
			continue
		if my_rect.intersects(_enemy_hurtbox_rect(e)):
			any_enemy = true
			if e.has_method("is_on_floor") and not e.is_on_floor():
				any_airborne = true
	return {"any_enemy": any_enemy, "any_airborne": any_airborne}

# Real Hurtbox-shape rect for an enemy, falling back to a small generic
# box around its origin if it doesn't have the expected Hurtbox/
# CollisionShape2D/RectangleShape2D setup.
func _enemy_hurtbox_rect(e: Node2D) -> Rect2:
	var hurtbox: Node = e.get_node_or_null("Hurtbox")
	if hurtbox != null:
		for child in hurtbox.get_children():
			if child is CollisionShape2D and child.shape is RectangleShape2D:
				var hb_size: Vector2 = child.shape.size
				var hb_center: Vector2 = e.global_position + hurtbox.position + child.position
				return Rect2(hb_center - hb_size * 0.5, hb_size)
	var fallback_size := Vector2(20.0, 20.0)
	return Rect2(e.global_position - fallback_size * 0.5, fallback_size)

func _count_nearby_enemies() -> int:
	var count := 0
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and enemy is Node2D and global_position.distance_to(enemy.global_position) <= NEARBY_ENEMY_RADIUS:
			count += 1
	# 2026-12-23, temp diagnostic -- user: "idk if the detection works. can
	# you log enemies in radius whenever number is updated?" Only logs when
	# the count actually CHANGES (not every call) so it doesn't spam every
	# swing. Remove once confirmed.
	if count != _last_nearby_enemy_count_logged:
		_last_nearby_enemy_count_logged = count
		var _line: String = "[NearbyEnemies] count=%d (radius=%.0f)" % [count, NEARBY_ENEMY_RADIUS]
		print(_line)
		GameData.dev_log(_line)
	return count

# Generic weighted roll. `exclude`, when given, removes that key from the
# pool before rolling (anti-repeat) -- the remaining weights are used as-is
# for the roll (equivalent to renormalizing, since a weighted roll only
# cares about relative proportions, not the absolute sum).
func _weighted_pick(weights: Dictionary, exclude: int = -1) -> int:
	var pool: Dictionary = weights.duplicate()
	if exclude != -1 and pool.has(exclude) and pool.size() > 1:
		pool.erase(exclude)
	var total: float = 0.0
	for w in pool.values():
		total += w
	var roll: float = randf() * total
	var cumulative: float = 0.0
	for key in pool.keys():
		cumulative += pool[key]
		if roll < cumulative:
			return key
	return pool.keys()[pool.size() - 1]

func _sword_ground_weights() -> Dictionary:
	if GameData.hp < GameData.max_hp * LOW_HP_THRESHOLD:
		return {
			GroundAttackVariety.BASE: 15.0, GroundAttackVariety.SWING_UP: 15.0,
			GroundAttackVariety.SWING_DOWN: 15.0, GroundAttackVariety.GROUND_THRUST: 40.0,
			GroundAttackVariety.SWEEP: 15.0,
		}
	var n := _count_nearby_enemies()
	if n < 3:
		return {
			GroundAttackVariety.BASE: 25.0, GroundAttackVariety.SWING_UP: 25.0,
			GroundAttackVariety.SWING_DOWN: 25.0, GroundAttackVariety.GROUND_THRUST: 15.0,
			GroundAttackVariety.SWEEP: 10.0,
		}
	elif n > 6:
		return {
			GroundAttackVariety.BASE: 13.75, GroundAttackVariety.SWING_UP: 13.75,
			GroundAttackVariety.SWING_DOWN: 13.75, GroundAttackVariety.GROUND_THRUST: 13.75,
			GroundAttackVariety.SWEEP: 45.0,
		}
	return {
		GroundAttackVariety.BASE: 20.0, GroundAttackVariety.SWING_UP: 20.0,
		GroundAttackVariety.SWING_DOWN: 20.0, GroundAttackVariety.GROUND_THRUST: 20.0,
		GroundAttackVariety.SWEEP: 20.0,
	}

# Shared by Chain Claw and Spear -- confirmed identical by the user
# ("mirrored Chain Claw's numbers exactly").
func _chain_claw_or_spear_ground_weights() -> Dictionary:
	if GameData.hp < GameData.max_hp * LOW_HP_THRESHOLD:
		return {
			GroundAttackVariety.BASE: 15.0, GroundAttackVariety.SWING_UP: 15.0,
			GroundAttackVariety.GROUND_THRUST: 55.0, GroundAttackVariety.SWEEP: 15.0,
		}
	var n := _count_nearby_enemies()
	if n < 3:
		return {
			GroundAttackVariety.BASE: 20.0, GroundAttackVariety.SWING_UP: 40.0,
			GroundAttackVariety.GROUND_THRUST: 20.0, GroundAttackVariety.SWEEP: 20.0,
		}
	elif n > 6:
		return {
			GroundAttackVariety.BASE: 20.0, GroundAttackVariety.SWING_UP: 20.0,
			GroundAttackVariety.GROUND_THRUST: 20.0, GroundAttackVariety.SWEEP: 40.0,
		}
	return {
		GroundAttackVariety.BASE: 25.0, GroundAttackVariety.SWING_UP: 25.0,
		GroundAttackVariety.GROUND_THRUST: 25.0, GroundAttackVariety.SWEEP: 25.0,
	}

# No low-HP override -- that request was specifically "increase the ground
# thrust of CC and spear," and Warhammer has no Ground Thrust at all.
func _warhammer_ground_weights() -> Dictionary:
	var n := _count_nearby_enemies()
	if n < 3:
		return {GroundAttackVariety.BASE: 20.0, GroundAttackVariety.SWING_UP: 60.0, GroundAttackVariety.SWING_DOWN: 20.0}
	elif n > 6:
		return {GroundAttackVariety.BASE: 20.0, GroundAttackVariety.SWING_UP: 20.0, GroundAttackVariety.SWING_DOWN: 60.0}
	return {GroundAttackVariety.BASE: 33.0, GroundAttackVariety.SWING_UP: 33.0, GroundAttackVariety.SWING_DOWN: 34.0}

func _pick_ground_variety() -> int:
	if GameData.current_weapon == "warhammer":
		var picked = _weighted_pick(_warhammer_ground_weights(), _last_hammer_variety)
		_last_hammer_variety = picked
		return picked
	if GameData.current_weapon == "chain_claw":
		# Needs CHAIN_CLAW_HITS_BEFORE_VARIETY (4) Base swings before the
		# window opens at all -- counted in attack() itself (_chain_claw_
		# base_streak), not here; this just checks whether that's satisfied.
		if _chain_claw_base_streak < CHAIN_CLAW_HITS_BEFORE_VARIETY:
			return GroundAttackVariety.BASE
		return _weighted_pick(_chain_claw_or_spear_ground_weights())
	if GameData.current_weapon == "spear":
		return _weighted_pick(_chain_claw_or_spear_ground_weights())
	if GameData.current_weapon == "sword":
		return _weighted_pick(_sword_ground_weights())
	if not _variety_window_open:
		return GroundAttackVariety.BASE
	# 2026-12-23, split off from sword (used to be one shared pool for both)
	# -- fist's Sweep removed entirely, user: "i dont even know how that
	# would look. doesnt make sense." Fist is now Base/Swing Up/Swing Down,
	# with Base always in the pool (never excluded, can repeat freely) and
	# only Up/Down barred from firing twice in a row -- see
	# _last_fist_variety's own comment for why this differs from hammer's
	# version, which excludes whatever fired last including Base itself.
	var pool = [GroundAttackVariety.BASE, GroundAttackVariety.SWING_UP, GroundAttackVariety.SWING_DOWN]
	if _last_fist_variety != -1:
		pool.erase(_last_fist_variety)
	var picked = pool[randi() % pool.size()]
	_last_fist_variety = picked if picked != GroundAttackVariety.BASE else -1
	return picked

func _pick_air_variety() -> int:
	# 2026-12-23, real bug found: Chain Claw's 4-hit gate was only ever
	# checked in _pick_ground_variety() -- this function had no awareness
	# of it at all, so an airborne Chain Claw swing could roll Slam Down/
	# Air Thrust after a single hit while grounded swings stayed locked to
	# Base for 4. Same gate now applies here too (user explicit: "it should
	# only unlock when hit successful, air or ground").
	if GameData.current_weapon == "chain_claw" and _chain_claw_base_streak < CHAIN_CLAW_HITS_BEFORE_VARIETY:
		return AirAttackVariety.BASE
	# 2026-12-23, user explicit: "i only want for air variety is base and
	# slam down" (no Air Thrust for Warhammer) -- also fixes a real bug
	# found along the way: Warhammer's full swing cycle (0.5s windup + 0.2s
	# swing + ~1.0s cooldown, no attack-speed reduction since its stat is
	# negative) outlasts the 1-second variety window, so by the time the
	# next swing was even possible the window had already timed out --
	# every air swing fell back to Base forever. Ground already has this
	# same exception (hammer's own branch in _pick_ground_variety() never
	# checks _variety_window_open either); air just never got it.
	if GameData.current_weapon == "warhammer":
		var hammer_air_pool = [AirAttackVariety.BASE, AirAttackVariety.SLAM_DOWN]
		return hammer_air_pool[randi() % hammer_air_pool.size()]
	# 2026-12-23, user explicit per-weapon pool changes:
	# - Fist: "remove base... i want to remove air thrust" -- only Slam
	#   Down is left, so no roll needed at all, always the same result.
	# - Sword / Spear: "remove base" -- never falls back to Base even if
	#   the variety window times out, always rolling the remaining two.
	# - Chain Claw: "remove base if variety is unlocked" -- Base is still
	#   forced while still building the 4-hit gate (handled above, before
	#   this point), but once unlocked it never falls back to Base again
	#   either, same as Sword/Spear.
	if GameData.current_weapon == "fist":
		return AirAttackVariety.SLAM_DOWN
	if GameData.current_weapon == "sword" or GameData.current_weapon == "spear" or GameData.current_weapon == "chain_claw":
		# 2026-12-23, user explicit: "make slam down 35% and air thrust 65%"
		# -- weighted roll replacing the old flat 50/50.
		return AirAttackVariety.SLAM_DOWN if randf() < AIR_SLAM_DOWN_CHANCE else AirAttackVariety.AIR_THRUST
	if not _variety_window_open:
		return AirAttackVariety.BASE
	var pool = [AirAttackVariety.SLAM_DOWN, AirAttackVariety.AIR_THRUST]
	return pool[randi() % pool.size()]

func attack():
	is_attacking = true
	# assets/elana_new -- reset here, unconditionally, before any of the
	# branches below (Ground Thrust/Air Thrust/Slam Down, or the shared
	# windup+cooldown path further down) run their own first await. Only the
	# shared path overwrites it with a real duration; everything else keeps
	# this 0.0 and just plays its attack sprite at its own natural speed.
	_attack_anim_duration = 0.0
	_hit_this_swing.clear()
	_self_rise_applied_this_swing = false
	# 2026-09-06, real bug found (user: "it doesnt reset the hangtime after
	# the 2nd hit. it falls on the second hit") -- _air_hangtime_id used to
	# only bump at the END of a swing, when arming that swing's OWN
	# release. That left a real window open: the entire windup+swing of a
	# follow-up air attack, during which the PREVIOUS attack's still-
	# pending _release_air_hangtime() timer could fire with the id
	# unchanged (it hadn't been bumped yet) and wrongly clear
	# _suppress_gravity mid-swing, before the new hit even landed to arm
	# its own fresh release. Bumped here instead, unconditionally, the
	# instant ANY new attack starts -- invalidates the previous release
	# immediately regardless of whether this new swing goes on to land a
	# hit and arm its own.
	_air_hangtime_id += 1
	# Attack-variety rotation (backlog: "weapon variety on light attack hit
	# + air-juggle system") -- picked once here, before the windup, so the
	# rest of this swing (hitbox sizing, on-hit knockback override) can
	# just read _current_attack_variety/_current_air_variety. Separate
	# ground/air rosters, same shared _variety_window_open/_variety_window_timer
	# since she's never both at once.
	var _in_air_this_swing := not is_on_floor()
	# 2026-12-23, user explicit: "if elana is airborne no enemy is airborne
	# (all is on floor) it does not do the air attack instead and no
	# hangtime of course as we discussed and instead do ground attacks" --
	# she's still physically in the air (falling/floating), but if every
	# enemy actually in range is grounded, this swing is mechanically
	# treated as a ground attack instead: ground variety pool, ground
	# hitbox sizing, no air-hover windup suppression, no hangtime (since
	# hangtime already requires _current_swing_is_air-style airborne logic
	# further down to even consider it). Only flips to true-ground if
	# there's actually an enemy there AND none of them are airborne --
	# an empty-range whiff still goes through the normal air path (which
	# already forces Base via the eligibility check below).
	if _in_air_this_swing:
		var _air_range_state: Dictionary = _attack_range_enemy_states(true)
		if _air_range_state["any_enemy"] and not _air_range_state["any_airborne"]:
			_in_air_this_swing = false
	_current_swing_is_air = _in_air_this_swing
	# 2026-12-23, user explicit: "lets not do varieties if no enemies
	# within the attackbox. meaning no hang time too" -- if nothing's
	# actually in range to hit, the swing is forced to plain Base
	# regardless of weapon/gate/weighted tables. Hangtime already only
	# ever triggers on a landed hit (see the hangtime check further down),
	# so forcing Base on a guaranteed whiff already satisfies "no hangtime"
	# too, with no extra gating needed there.
	var _variety_eligible: bool = _enemy_in_attack_range(_in_air_this_swing)
	if _in_air_this_swing:
		_current_air_variety = _pick_air_variety() if _variety_eligible else AirAttackVariety.BASE
		# 2026-12-23, user explicit: "make elana also dash to the direction"
		# -- same shape as Ground Thrust (fired here at swing start, not
		# gated on landing a hit), just airborne. Gravity suppressed for the
		# dash's own duration so it reads as a clean horizontal dash instead
		# of an arc; _air_thrust_timer's own tick block (physics_process)
		# restores normal gravity handling once it ends.
		if _current_air_variety == AirAttackVariety.AIR_THRUST:
			_air_thrust_speed = (AIR_THRUST_DASH_DISTANCE / GROUND_THRUST_DURATION) * facing
			_air_thrust_timer = GROUND_THRUST_DURATION
	else:
		_current_attack_variety = _pick_ground_variety() if _variety_eligible else GroundAttackVariety.BASE
		# 2026-12-23, user explicit: "it should only unlock when hit
		# successful, air or ground. as long as successful" -- the streak
		# counter itself is now only incremented in _on_hitbox_area_entered()
		# (a confirmed landed hit), not here at swing-start. See that
		# function's own comment, and _pick_air_variety()'s matching gate
		# (air used to bypass this requirement entirely).
		# Ground Thrust (chain_claw/spear's "Swing Down" replacement) is a
		# dash Elana does herself -- fired here, at swing start, not gated
		# on landing a hit (the dash IS the attack motion, same as a real
		# dash-attack; whiffing is possible).
		if _current_attack_variety == GroundAttackVariety.GROUND_THRUST:
			var thrust_distance: float = CHAIN_CLAW_GROUND_THRUST_DISTANCE if GameData.current_weapon == "chain_claw" else (SWORD_GROUND_THRUST_DISTANCE if GameData.current_weapon == "sword" else SPEAR_GROUND_THRUST_DISTANCE)
			_ground_thrust_speed = (thrust_distance / GROUND_THRUST_DURATION) * facing
			_ground_thrust_timer = GROUND_THRUST_DURATION
	# 2026-09-06, user requested dev-testing indicator: "show an indicator
	# of what variety is being done. show it as logs." Enum key name via
	# .keys() (GDScript exposes an enum's names in declaration order)
	# rather than the raw int, so this reads directly instead of needing a
	# lookup.
	if _in_air_this_swing:
		var _air_log_line: String = "[AttackVariety] AIR " + AirAttackVariety.keys()[_current_air_variety]
		print(_air_log_line)
		GameData.dev_log(_air_log_line)
	else:
		var _ground_log_line: String = "[AttackVariety] GROUND " + GroundAttackVariety.keys()[_current_attack_variety]
		print(_ground_log_line)
		GameData.dev_log(_ground_log_line)
	_variety_window_open = true
	_variety_window_timer = VARIETY_WINDOW_DURATION
	if _in_air_this_swing:
		velocity.y = 0.0
		_suppress_gravity = true
	# 100% slower (double every timing) while in water — captured once at
	# the start of the swing, not re-checked mid-await, so surfacing
	# mid-swing doesn't yank the timing out from under an in-progress hit.
	var water_mult = 2.0 if _in_water else 1.0
	# 2026-12-23, user explicit: "enable the hitbox while dashing on the
	# thrust. not after the thrust" -- Spear's Ground Thrust used to wait
	# through the normal windup (0.2s) before the hitbox ever turned on,
	# by which point the 0.15s dash had already fully finished (windup >
	# dash duration, confirmed no overlap). This skips that shared windup
	# entirely for this one variety: hitbox goes live immediately at swing
	# start (same instant the dash begins) and stays on for the dash's own
	# duration instead. Also covers Sword now ("id like to add a ground
	# thrust too to sword") -- Sword's normal windup (0.15s) sits right at
	# the dash's own 0.15s duration, same risk of missing entirely.
	if not _in_air_this_swing and (GameData.current_weapon == "spear" or GameData.current_weapon == "sword") and _current_attack_variety == GroundAttackVariety.GROUND_THRUST:
		# 2026-12-23, real bug found (user: "is it relative to where elana is
		# facing? if not you are stupid as fuck") -- a flat constant here is
		# NOT facing-safe. $Hitbox's own position (set every frame by
		# _update_facing_from_mouse()) is 0.0 facing right, -hb_width facing
		# left -- that only mirrors correctly for the ONE value the system
		# was built around (width/2, the generic forward offset), where
		# width/2 == hb_width - width/2. Any other constant, like a flat
		# -20, gives a totally different (and wrong) result for the other
		# facing direction. Computed properly here instead: facing * D is
		# the desired offset in world space, then subtracting
		# $Hitbox.position.x cancels out whatever that parent offset
		# already contributes, so the final total is exactly facing * D
		# regardless of which way she's facing.
		if GameData.current_weapon == "sword":
			$Hitbox/CollisionShape2D.shape.size = SWORD_GROUND_THRUST_HITBOX_SIZE
			$Hitbox/CollisionShape2D.position.x = facing * SWORD_GROUND_THRUST_OFFSET - $Hitbox.position.x
		else:
			$Hitbox/CollisionShape2D.shape.size = GameData.weapon_hitbox_size
			$Hitbox/CollisionShape2D.position.x = facing * SPEAR_GROUND_THRUST_OFFSET - $Hitbox.position.x
		$Hitbox.monitoring = true
		if GameData.shockwave_pct > 0.0:
			_spawn_shockwave()
		await get_tree().create_timer(GROUND_THRUST_DURATION * water_mult).timeout
		$Hitbox.monitoring = false
	# 2026-12-23, real bug found (user: attach-to-front-edge log never fired
	# at all, meaning the hit itself never registered) -- same root cause as
	# Spear's Ground Thrust above: Air Thrust's hitbox used to wait through
	# the normal per-weapon windup before turning on, but the dash runs from
	# swing-start and only lasts 0.15s -- for any weapon with a windup ≥0.15s
	# (Spear 0.2s, Warhammer 0.5s, Sword right at the edge), she'd already
	# finish dashing (and fly past wherever the enemy was) before the
	# hitbox ever went live. Same fix: skip the windup, hitbox live for the
	# dash's own duration instead.
	elif _in_air_this_swing and _current_air_variety == AirAttackVariety.AIR_THRUST:
		$Hitbox/CollisionShape2D.shape.size = _get_air_hitbox_size()
		$Hitbox/CollisionShape2D.position.x = facing * ($Hitbox/CollisionShape2D.shape.size.x / 2.0) - $Hitbox.position.x
		$Hitbox.monitoring = true
		if GameData.shockwave_pct > 0.0:
			_spawn_shockwave()
		await get_tree().create_timer(GROUND_THRUST_DURATION * water_mult).timeout
		$Hitbox.monitoring = false
	# 2026-12-23, user explicit: "i want the swing down [air slam down] to
	# be faster. like .75 seconds in total" -- Warhammer's normal pacing
	# (0.5s windup + 1.0s cooldown, ~1.5s total) is miles too slow for this
	# one variety. Self-contained and returns early instead of falling
	# through to the shared tail below, since that tail's final cooldown
	# wait always uses get_attack_cooldown() (Warhammer's full 1.0s,
	# unaffected by anything done here) regardless of which variety ran.
	elif _in_air_this_swing and GameData.current_weapon == "warhammer" and _current_air_variety == AirAttackVariety.SLAM_DOWN:
		await get_tree().create_timer(WARHAMMER_SLAM_DOWN_WINDUP * water_mult).timeout
		$Hitbox/CollisionShape2D.shape.size = _get_air_hitbox_size()
		$Hitbox/CollisionShape2D.position.x = facing * ($Hitbox/CollisionShape2D.shape.size.x / 2.0) - $Hitbox.position.x
		$Hitbox.monitoring = true
		if GameData.shockwave_pct > 0.0:
			_spawn_shockwave()
		await get_tree().create_timer(WARHAMMER_SLAM_DOWN_SWING_WINDOW * water_mult).timeout
		$Hitbox.monitoring = false
		_suppress_gravity = false
		await get_tree().create_timer(WARHAMMER_SLAM_DOWN_COOLDOWN * water_mult).timeout
		if GameData.check_weapon_depletion():
			_play_weapon_depleted_glint()
		is_attacking = false
		return
	else:
		# assets/elana_new -- windup captured into its own var (instead of
		# each branch just awaiting a literal) so _attack_anim_duration can
		# be set to the total time this swing actually takes (windup +
		# get_attack_cooldown() -- weapon_swing_window cancels out between
		# the two, see the final await near the bottom of this function),
		# for _update_sprite() to stretch the attack sprite's playback to
		# match. Timing itself is unchanged, just also captured.
		var windup: float
		match GameData.current_weapon:
			"warhammer":
				windup = 0.5
			"spear":
				windup = 0.2
			"sword":
				windup = 0.15
			_:
				windup = ATTACK_WINDUP
		_attack_anim_duration = windup + get_attack_cooldown()
		await get_tree().create_timer(windup * water_mult).timeout
		# 2026-12-23, user explicit: "can we like have the check on the
		# time of attack instead so its a AND?" -- the swing-start check
		# above is unavoidable for Ground Thrust/Air Thrust (their dash
		# commits immediately), but every variety that reaches this shared
		# branch (Swing Up/Down, Sweep, Slam Down, Chain Claw's Ground
		# Thrust) doesn't actually turn its hitbox on until right here,
		# after the windup -- so it gets re-checked at the real moment of
		# attack instead of trusting the earlier guess. Catches an enemy
		# that left range during the windup (swing-start said yes, now no)
		# just as much as one that entered it (swing-start said no, now
		# yes) -- either way, re-affirms Base if nothing's actually there
		# right now.
		if not _enemy_in_attack_range(_in_air_this_swing):
			if _in_air_this_swing:
				_current_air_variety = AirAttackVariety.BASE
			else:
				_current_attack_variety = GroundAttackVariety.BASE
		$Hitbox/CollisionShape2D.shape.size = GameData.weapon_hitbox_size
		# 2026-12-23, user explicit: "increase the range a.k.a. the attack
		# box when in air" -- applies to every air variety (Base/Slam Down/
		# Air Thrust alike), same shared-air-pool scope as everything else
		# in this system. Scaled before _hitbox_forward_offset is computed
		# below so the default forward-offset formula (which reads the
		# shape's own current size, not GameData's unscaled base value)
		# stays correctly centered on the now-larger box.
		if _in_air_this_swing:
			$Hitbox/CollisionShape2D.shape.size = _get_air_hitbox_size()
		# 2026-12-23, real bug found (user: "is it relative to where elana is
		# facing? if not you are stupid as fuck") -- every branch below used
		# to set a flat position.x constant. $Hitbox's own position (set
		# every frame by _update_facing_from_mouse(), 0.0 facing right,
		# -hb_width facing left) only mirrors a flat constant correctly for
		# the ONE value this system happened to be built around
		# (width/2 == hb_width - width/2) -- any other constant broke
		# facing-mirroring, and Sweep's "0.0 = centered" was ALSO silently
		# wrong whenever hb_width (computed from the un-widened base size)
		# didn't match Sweep's actual widened shape. Fixed everywhere here
		# with one robust formula: desired_world_offset = facing * D (so D
		# itself is always "forward-positive," independent of facing), then
		# child.position.x = facing*D - $Hitbox.position.x cancels out
		# whatever $Hitbox's own position already contributes -- the result
		# is exactly facing*D regardless of which way she's facing, and
		# regardless of whether hb_width matches the real shape size.
		var _hitbox_forward_offset: float = $Hitbox/CollisionShape2D.shape.size.x / 2.0
		# Sweep widens AND centers the hitbox on Elana herself instead of just
		# widening it forward (user explicit, sword/chain_claw/spear's own
		# Sweep specs: "attacks front and back") -- a plain forward-offset
		# widen would only ever reach further in the direction she's already
		# facing, never actually behind her. Damage/knockback direction for
		# whoever it lands on is resolved per-enemy in _on_hitbox_area_entered()
		# (away from her center), not fixed to facing here.
		if not _in_air_this_swing and _current_attack_variety == GroundAttackVariety.SWEEP:
			$Hitbox/CollisionShape2D.shape.size.x *= SWEEP_HITBOX_WIDTH_MULT
			_hitbox_forward_offset = 0.0
		# 2026-12-23, user explicit: Chain Claw's Ground Thrust hitbox was the
		# weapon's tiny generic box (12x18) offset forward -- "have the hitbox
		# move closer to elana... make it more horizontal. so stretch it." A
		# dedicated override, same shape as Sweep's own override above: wider
		# and shorter than the generic box, pulled in closer than the default
		# forward-projection offset would place it.
		elif not _in_air_this_swing and GameData.current_weapon == "chain_claw" and _current_attack_variety == GroundAttackVariety.GROUND_THRUST:
			$Hitbox/CollisionShape2D.shape.size = CHAIN_CLAW_GROUND_THRUST_HITBOX_SIZE
			_hitbox_forward_offset = CHAIN_CLAW_GROUND_THRUST_HITBOX_OFFSET_X
		$Hitbox/CollisionShape2D.position.x = facing * _hitbox_forward_offset - $Hitbox.position.x
		$Hitbox.monitoring = true
		if GameData.shockwave_pct > 0.0:
			_spawn_shockwave()
		await get_tree().create_timer(GameData.weapon_swing_window * water_mult).timeout
		$Hitbox.monitoring = false
	# 2026-09-06, user explicit: "make the float of elana hangtime gated, to
	# only apply additional hangtime when enemy is hit, also increase
	# hangtime to cooldown+.25 seconds" -- gated on _hit_this_swing actually
	# landing something (whiffing in air no longer floats her).
	# Real bug found same day (user: "can i attack when its still hangtime
	# or waits hangtime to finish before i can attack again?"): this used
	# to fold the hangtime INTO the same await that also gated is_attacking
	# (and therefore _handle_attack_input()'s "not is_attacking" check) --
	# so the float, meant to give a window to CHAIN a follow-up air attack,
	# instead blocked starting one until the whole float finished. Restored
	# is_attacking/cooldown pacing to exactly what it was before hangtime
	# ever existed (below, unconditional), and moved the hangtime release
	# into a separate fire-and-forget coroutine that doesn't gate attacking
	# at all -- a new attack fired mid-float just takes over (it sets
	# _suppress_gravity=true itself the instant it starts, and bumps
	# _air_hangtime_id at its own top, invalidating this release before it
	# can fire and stomp the new attack's own suppression).
	# 2026-12-23, user explicit: "if attacking using any airborne attack but
	# if no enemy hit is airborne, remove the hangtime" -- hangtime used to
	# only check HER OWN airborne state + whether anything landed, with no
	# regard for whether the enemies she actually hit were airborne
	# themselves. A swing can land on multiple enemies at once (e.g. Sweep),
	# so this grants hangtime if AT LEAST ONE of them is airborne -- it only
	# gets denied if every single enemy hit that swing was grounded.
	if not is_on_floor() and not _hit_this_swing.is_empty() and _any_hit_enemy_airborne():
		# 2026-09-06, user explicit ("do you think decreasing hangtime is
		# good? or just have it consistent?" -> "yes, make it flat again"):
		# AIR_ATTACK_HANGTIME reverted to a flat, unscaled buffer -- only
		# the cooldown portion below still scales with attack speed. The
		# buffer's job is reaction-time cushion (time to actually see the
		# hit and press the next input), which doesn't get faster just
		# because the weapon does; scaling it down was chasing a bug report
		# that turned out to be a false alarm (no herb equipped during that
		# test), not a real problem, and it was quietly punishing attack-
		# speed investment with a tighter combo window instead of a better one.
		var hangtime_duration: float = max(0.0, get_attack_cooldown() + AIR_ATTACK_HANGTIME - GameData.weapon_swing_window)
		# Uses the id already bumped at the top of this same attack() call --
		# no second bump here, that value already correctly identifies THIS
		# swing's generation (and already invalidated the previous one).
		_release_air_hangtime(hangtime_duration * water_mult, _air_hangtime_id)
	else:
		_suppress_gravity = false
	await get_tree().create_timer(max(0.0, get_attack_cooldown() - GameData.weapon_swing_window) * water_mult).timeout
	if GameData.check_weapon_depletion():
		_play_weapon_depleted_glint()
	is_attacking = false

# Fire-and-forget on purpose -- NOT awaited by attack() (see its own comment
# above), so is_attacking clears on its normal cooldown-only schedule and a
# new attack can interrupt the float instead of waiting for it. Guarded by
# a generation id, not just "not is_attacking" -- a fast enough 3+ hit air
# combo can have an OLDER hangtime timer fire after a NEWER attack's own
# is_attacking has already cleared too (hangtime always outlasts its own
# attack's is_attacking window by design, so it's not hard to have two
# stack up), which would wrongly cut the newer float short. Only the most
# recently-armed hangtime release is allowed to actually touch gravity.
func _release_air_hangtime(duration: float, id: int) -> void:
	await get_tree().create_timer(duration).timeout
	if is_instance_valid(self) and _air_hangtime_id == id:
		_suppress_gravity = false

# Same fire-and-forget/generation-id shape as _release_air_hangtime() above,
# just gated on its own separate id so the two systems can't stomp each
# other (see where this is armed in _physics_process() for why both ids
# get bumped there).
func _release_chain_claw_rise_hangtime(duration: float, id: int) -> void:
	await get_tree().create_timer(duration).timeout
	if is_instance_valid(self) and _chain_claw_rise_hangtime_id == id:
		_suppress_gravity = false

func heavy_attack() -> void:
	is_attacking = true
	is_heavy_attack = true
	# assets/elana_new -- heavy attacks have their own fixed, per-weapon
	# timings (none of them use get_attack_cooldown() the same way the light-
	# attack path does), so this just plays the attack sprite at its own
	# natural speed instead of forcing that formula onto a different shape.
	_attack_anim_duration = 0.0
	_hit_this_swing.clear()
	# Broodspawner's web wrap — a charged attack of any weapon breaks free
	# instantly, on top of the normal walk/jump escape (useful once wrap
	# has already locked out jump/dodge, since attacking is still allowed).
	web_wrap = 0.0
	_web_still_timer = 0.0
	match GameData.current_weapon:
		"fist":       await _heavy_fist()
		"sword":      await _heavy_sword()
		"spear":      await _heavy_spear()
		"warhammer":  await _heavy_warhammer()
		"chain_claw": await _heavy_chain()
		_:
			$Hitbox/CollisionShape2D.shape.size = GameData.weapon_hitbox_size
			$Hitbox/CollisionShape2D.position.x = GameData.weapon_hitbox_size.x / 2.0
			$Hitbox.monitoring = true
			await get_tree().create_timer(GameData.weapon_swing_window * 2.0).timeout
			$Hitbox.monitoring = false
	is_heavy_attack = false
	await get_tree().create_timer(get_attack_cooldown()).timeout
	if GameData.check_weapon_depletion():
		_play_weapon_depleted_glint()
	is_attacking = false

func _heavy_fist() -> void:
	if not is_on_floor():
		velocity.y = 0.0
		_suppress_gravity = true
	else:
		# assets/elana_new_moves_and_charges -- "lift off the ground a bit,
		# about 18 art pixels in 0.2 seconds, then come down with the normal
		# fall." A real velocity impulse, not scripted/suppressed -- she
		# genuinely arcs up under the same gravity that brings her back down.
		# v0 = sqrt(2*g*h) puts the peak at h=18px, t=v0/g=0.2s simultaneously
		# for the project's real gravity value, so one impulse matches both
		# numbers from the README.
		velocity.y = -sqrt(2.0 * gravity * 18.0)
	await get_tree().create_timer(ATTACK_WINDUP).timeout
	$Hitbox/CollisionShape2D.shape.size = GameData.weapon_hitbox_size
	$Hitbox/CollisionShape2D.position.x = GameData.weapon_hitbox_size.x / 2.0
	$Hitbox.monitoring = true
	await get_tree().create_timer(GameData.weapon_swing_window * 2.0).timeout
	$Hitbox.monitoring = false
	_suppress_gravity = false

func _heavy_sword() -> void:
	var heavy_size = Vector2(56.0, 30.0)
	_override_hitbox_size = heavy_size
	if not is_on_floor():
		velocity.y = 0.0
		_suppress_gravity = true
	await get_tree().create_timer(ATTACK_WINDUP).timeout
	$Hitbox/CollisionShape2D.shape.size = heavy_size
	$Hitbox/CollisionShape2D.position.x = heavy_size.x / 2.0
	$Hitbox.monitoring = true
	await get_tree().create_timer(GameData.weapon_swing_window * 2.0).timeout
	$Hitbox.monitoring = false
	_suppress_gravity = false
	_override_hitbox_size = Vector2.ZERO

func _heavy_spear() -> void:
	if not is_on_floor():
		velocity.y = 0.0
		_suppress_gravity = true
	await get_tree().create_timer(ATTACK_WINDUP).timeout
	$Hitbox/CollisionShape2D.shape.size = GameData.weapon_hitbox_size
	$Hitbox/CollisionShape2D.position.x = GameData.weapon_hitbox_size.x / 2.0
	_spear_dash_speed = 550.0 * facing
	_spear_dash_timer = 0.25
	$Hitbox.monitoring = true
	await get_tree().create_timer(0.25).timeout
	$Hitbox.monitoring = false
	_suppress_gravity = false

func _heavy_warhammer() -> void:
	var initial_facing = facing
	# assets/elana_and_glint -- the loop below alternates `facing` itself
	# every swing (the hitbox needs that, to strike from alternating sides);
	# the sprite's own visual direction during the spin reads this snapshot
	# instead (see _update_sprite()'s hammer_spin_* flip_h override), so she
	# doesn't visibly flip to face backward every other swing.
	_hammer_spin_visual_facing = initial_facing
	_is_spinning = true
	$Hitbox/CollisionShape2D.shape.size = GameData.weapon_hitbox_size
	for i in 5:
		var spin_facing = initial_facing if i % 2 == 0 else -initial_facing
		facing = spin_facing
		$Hitbox.position.x = 0.0 if spin_facing == 1 else -GameData.weapon_hitbox_size.x
		$Hitbox/CollisionShape2D.position.x = GameData.weapon_hitbox_size.x / 2.0
		_hit_this_swing.clear()
		if not is_on_floor():
			velocity.y = 0.0
			_suppress_gravity = true
		$Hitbox.monitoring = true
		await get_tree().create_timer(0.12).timeout
		$Hitbox.monitoring = false
		_suppress_gravity = false
		if i < 4:
			await get_tree().create_timer(0.05).timeout
	_is_spinning = false

func _heavy_chain() -> void:
	var proj = preload("res://chain_projectile.gd").new()
	proj.direction = (get_global_mouse_position() - global_position).normalized()
	# Intentional: the thrown chain gets fresh-weapon power but not the on-hit
	# Glint bonuses (crit/stacks/weapon dmg) — those are melee-only.
	proj.damage = _melee_base_damage(GameData.weapon_heavy_multiplier)
	proj.source = self
	# add_child() first: global_position on an unparented node is just its
	# local position (no parent transform to resolve against yet), so setting
	# it before parenting double-counts the level root's own offset once the
	# node is added. Parent first, then set the real world position.
	get_parent().add_child(proj)
	# assets/elana_new_moves_and_charges -- claw_shoot's hand point (x3, y2
	# from the middle of her frame, looking right) instead of her body
	# center, so the chain visually leaves from her hand. Mirrors with facing
	# (x only -- the art's own vertical hand offset doesn't flip).
	proj.global_position = global_position + Vector2(3.0 * facing, 2.0)

func _apply_heavy_knockback(enemy: Node) -> void:
	# _pending_knockback is a base_enemy.gd field — not every "enemies"-group
	# member declares it (e.g. hollowfang.gd extends CharacterBody2D
	# directly), so an undeclared-property write here would throw a runtime
	# script error instead of silently doing nothing.
	if not ("_pending_knockback" in enemy):
		return
	match GameData.current_weapon:
		"fist":
			# 2026-12-23, user explicit: "the fist heavy attack doesnt have
			# the juggle float effect" -- tagged into knockup_special_float
			# same as Sword's heavy below, so it gets the eased-gravity
			# floaty arc too instead of falling under plain gravity.
			enemy._pending_knockback = Vector2(0.0, -450.0)
			if "_pending_knockup_special_float" in enemy:
				enemy._pending_knockup_special_float = true
		"sword":
			# 2026-09-07, user explicit: "modify sword heavy, to only do
			# knock up and no knockback" -- this is the REAL source of
			# sword heavy's knockback (an earlier attempt to fix this by
			# adding a separate override up in _on_hitbox_area_entered()
			# didn't work because THIS function runs after it and
			# unconditionally overwrote it right back -- removed that
			# redundant override, fixed it here instead where it actually
			# takes effect). X zeroed, Y (the existing -320 heavy bonus,
			# not the plain weapon's own -45 default) kept as-is. Also
			# tagged into knockup_special_float -- see base_enemy.gd's own
			# comment on that field for why it's gated to specific attacks.
			# 2026-12-23, user explicit: bumped -320 -> -420 alongside
			# dropping light Swing Up to -150, so heavy is unambiguously
			# the strongest launcher again (was weaker than light Swing Up
			# before this).
			enemy._pending_knockback = Vector2(0.0, -420.0)
			if "_pending_knockup_special_float" in enemy:
				enemy._pending_knockup_special_float = true
		"spear":
			enemy._pending_knockback = Vector2(facing * 120.0, -220.0)
		"warhammer":
			enemy._pending_knockback = Vector2(facing * 550.0, -260.0)

# GameData.check_weapon_depletion() already reverted her to fist by the time
# this is called — nothing left to defer, this just plays the "turns back
# into Glint" glow over top of the already-complete state change. Attached
# (not scouting) callers only — glint.gd's own scouting-return depletion
# check deliberately skips this (README: "nothing is shown. He just stays
# Glint" while scouting).
func _play_weapon_depleted_glint() -> void:
	_glint_transform.color = $Glint.current_glow_color()
	_glint_transform.to_glint(self, $Glint, func(): pass)

func pick_up(item: String) -> void:
	GameData.add_item(item)
	HUD.refresh_slots()
	if GameData.ORE_REGISTRY.has(item) and not GameData.first_ore_tutorial_done:
		GameData.first_ore_tutorial_done = true
		HUD.start_first_ore_tutorial(item)

func _input(event) -> void:
	if event.is_action_pressed("scout_glint"):
		var menu_open = HUD.inventory_open or HUD.char_screen_open or HUD.skill_tree_open or HUD._options_open
		if not GameData.glint_scouting:
			if not menu_open and not _is_dead and not is_attacking and not is_plunge_attacking \
					and not is_dodging and not is_air_dashing and GameData.received_stone_being_power \
					and GameData.glint_scout_tutorial_done:
				GameData.glint_scouting = true
				# No longer cancel_ore() here — scouting keeps whatever weapon
				# is currently equipped instead of force-reverting to fist.
				# Costs 2 Glint HP/sec while scouting instead (see elana.gd's
				# _process()); if that drains her weapon's HP to 0 she reverts
				# the normal way (check_weapon_depletion(), called once
				# scouting fully ends — see glint.gd's _process_scouting()).
				#
				# assets/glint — if she actually has a weapon, it turns to
				# light and becomes Glint (her sprite doesn't flip to fist
				# until the glow's swap callback, not instantly). He can
				# still be moved right away regardless (glint_scouting is
				# already true above) — the light just flies to wherever
				# he's since gone.
				if GameData.current_weapon != "fist":
					_glint_transform.color = $Glint.current_glow_color()
					# While he's a weapon his (hidden) node sits glued to her,
					# not at his usual free-floating spot -- snap him there
					# first so the glow flies to that familiar spot instead of
					# materializing right on top of her.
					$Glint.global_position = $Glint.natural_hover_global(self)
					_glint_transform.to_glint(self, $Glint, func(): _scout_visual_is_fist = true)
				if not GameData.glint_scout_return_hint_shown:
					GameData.glint_scout_return_hint_shown = true
					HUD.show_prompt("Press {scout_glint} again to return to Elana", "scout_return_hint")
		elif not GameData.glint_scout_returning:
			# Read his position before the game moves him back (glint.gd's
			# own beeline-home logic, driven off glint_scout_returning below).
			var from: Vector2 = $Glint.global_position
			var weapon_time_left: bool = GameData.current_weapon != "fist" and GameData.glint_hp > 0.0
			if weapon_time_left:
				_glint_transform.color = $Glint.current_glow_color()
				_glint_transform.to_weapon(self, from, func(): _scout_visual_is_fist = false)
			else:
				# No time left — comes back as before, no animation.
				_scout_visual_is_fist = false
			GameData.glint_scout_returning = true
			HUD.hide_prompt("scout_return_hint")
	if event.is_action_pressed("ui_accept"):
		jump_buffer_timer = JUMP_BUFFER_WINDOW
	if event.is_action_released("attack"):
		if is_charging:
			is_charging = false
			charge_timer = 0.0
			# Covers a narrow edge case _handle_attack_input()'s own guard
			# can't: charging a non-chain_claw weapon, THEN wall-jumping
			# mid-charge — is_charging was already true before the lock
			# started, so releasing here would otherwise still fire that
			# weapon's heavy attack during a window that's supposed to
			# lock out everything except Chain Claw's hook.
			var wall_jump_blocks_release: bool = _wall_jump_input_locked and GameData.current_weapon != "chain_claw"
			if GameData.transform_delay_timer <= 0.0 and not wall_jump_blocks_release:
				heavy_attack()
		else:
			charge_timer = 0.0
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if not event.pressed:
			if _storm_active:
				_storm_active = false
				is_herb_charging = false
				herb_charge_timer = 0.0
			elif _life_barrier_active:
				_stop_life_barrier()
				is_herb_charging = false
				herb_charge_timer = 0.0
			elif is_herb_charging:
				herb_charge_timer = 0.0
				# Only Fire Blast / Ice Wall need to land first — Flash Stun
				# and Blood Fury still fire instantly on release regardless.
				var needs_ground = GameData.active_herb != null and \
						GameData.active_herb.item_id in ["herbElementalFire", "herbElementalFrost"]
				if needs_ground and not is_on_floor():
					# Released mid-air — hold the charge until she lands,
					# then fire automatically instead of casting airborne.
					_herb_skill_pending = true
				else:
					is_herb_charging = false
					_trigger_herb_skill()
					if needs_ground:
						_start_herb_cast_lock()
			else:
				herb_charge_timer = 0.0
				if GameData.elemental_active and elemental_cooldown_timer <= 0.0:
					if not (HUD.inventory_open or HUD.char_screen_open or HUD.skill_tree_open or HUD._options_open):
						_cast_elemental()

func _cast_elemental() -> void:
	if GameData.elemental_element == "elec":
		_cast_elec_bolt(false)
		return
	elemental_cooldown_timer = ELEMENTAL_COOLDOWN * (1.0 - GameData.casting_speed_bonus)
	var elem: String = GameData.elemental_element
	var dmg: int = GameData.get_magic_damage()
	var dir: Vector2 = (get_global_mouse_position() - global_position).normalized()
	_spawn_elemental_proj(elem, dmg, dir)
	if GameData.double_cast_mult > 0.0:
		var dc_dmg: int = int(float(dmg) * GameData.double_cast_mult)
		_delay_second_proj(elem, dc_dmg, dir)

func _spawn_elemental_proj(elem: String, dmg: int, dir: Vector2) -> void:
	var proj = preload("res://elemental_projectile.gd").new()
	proj.element = elem
	proj.damage = dmg
	proj.aim_direction = dir
	proj.source = self
	proj.global_position = global_position + Vector2(facing * 8.0, -4)
	get_parent().add_child(proj)

func _delay_second_proj(elem: String, dmg: int, dir: Vector2) -> void:
	await get_tree().create_timer(0.2).timeout
	if not is_instance_valid(self) or not GameData.elemental_active or GameData.elemental_element != elem:
		return
	_spawn_elemental_proj(elem, dmg, dir)

func _start_plunge() -> void:
	is_plunge_attacking = true
	# assets/elana_new -- plunge has its own fixed timing too, not
	# get_attack_cooldown()-based; natural sprite speed, same as heavy_attack().
	_attack_anim_duration = 0.0
	_hit_this_swing.clear()
	var speed = PLUNGE_SPEED_CHAIN if GameData.current_weapon == "chain_claw" else PLUNGE_SPEED
	velocity.y = speed
	print("[plunge] start | weapon: %s | speed: %.0f" % [GameData.current_weapon, speed])
	match GameData.current_weapon:
		"sword":
			$Hitbox.monitoring = true
		"spear":
			# 2026-12-23, user explicit: "for spear, when plunging, have
			# the attackbox width of elana and centered on elana" -- width
			# matches her own collision body (13, confirmed from
			# elana.tscn), centered at x=0 instead of sharing Fist's -8
			# offset below.
			$Hitbox.position = Vector2(0, 14)
			$Hitbox/CollisionShape2D.position.x = 0.0
			$Hitbox/CollisionShape2D.shape.size.x = 13.0
			$Hitbox.monitoring = true
		"fist":
			$Hitbox.position = Vector2(-8, 14)
			$Hitbox.monitoring = true
		_:
			$Hitbox.monitoring = false

func _on_plunge_land() -> void:
	is_attacking = true
	_plunge_landing = true
	add_camera_trauma(0.9)
	var dmg = _melee_base_damage(PLUNGE_LAND_MULT)
	print("[plunge] land | weapon: %s | dmg: %d" % [GameData.current_weapon, dmg])
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if _in_plunge_aoe(enemy):
			var hit_dir = 1 if enemy.global_position.x >= global_position.x else -1
			# Generic hook — lets a target (Burrower) fully replace the
			# normal plunge-damage path with its own custom reaction.
			# Returns true if it handled the hit itself (skip normal damage).
			if enemy.has_method("on_plunge_hit") and enemy.on_plunge_hit(self, hit_dir, dmg):
				continue
			_plunge_hit(enemy, hit_dir, dmg)
			GameData.glint_take_hit(GameData.get_weapon_hit_cost(false))
	await get_tree().create_timer(0.35).timeout
	if GameData.check_weapon_depletion():
		_play_weapon_depleted_glint()
	is_attacking = false
	_plunge_landing = false

func _in_plunge_aoe(enemy: Node) -> bool:
	var center = global_position + Vector2(0, 11)
	var e = enemy.global_position - center
	match GameData.current_weapon:
		"warhammer":  return e.length() <= 60.0
		"fist":       return e.length() <= 20.0
		"spear":      return e.length() <= 35.0
		"sword":
			var fwd = e.x * facing
			return fwd >= 0.0 and fwd <= 70.0 and abs(e.y) <= 20.0
		"chain_claw": return abs(e.x) <= 40.0 and abs(e.y) <= 8.0
		_:            return e.length() <= 55.0

# 2026-12-23, user explicit: "for the sword air thrust, add a line from
# original position to the end position. like a streak from the dash."
# Same spawn/fade/free shape as _show_plunge_aoe() below -- a plain Line2D
# in world space (global_position = start point, the single segment is a
# LOCAL offset to the end point, same convention _show_plunge_aoe()'s own
# polygon points already use).
# Warhammer's Swing Down AOE -- anyone caught in a 10%-padded band around
# the attackbox (but not inside the box itself, which the normal hitbox
# overlap already covers) takes a separate 0.4x splash hit. Uses the raw
# base damage formula directly (not layered on top of the main target's
# own 1.5x), per user explicit: "1.5 damage on the attackbox and .4 damage
# to 10% attack range around the attackbox" -- two independent multipliers.
func _warhammer_swing_down_aoe() -> void:
	var shape_size: Vector2 = $Hitbox/CollisionShape2D.shape.size
	var center: Vector2 = global_position + $Hitbox.position + $Hitbox/CollisionShape2D.position
	var pad: Vector2 = shape_size * WARHAMMER_SWING_DOWN_AOE_PAD_PCT
	var outer_half: Vector2 = (shape_size * 0.5) + pad
	var inner_half: Vector2 = shape_size * 0.5
	var splash_dmg: int = max(1, _melee_base_damage(WARHAMMER_SWING_DOWN_AOE_MULT))
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e in _hit_this_swing or not (e is Node2D):
			continue
		var local: Vector2 = e.global_position - center
		var in_outer: bool = abs(local.x) <= outer_half.x and abs(local.y) <= outer_half.y
		var in_inner: bool = abs(local.x) <= inner_half.x and abs(local.y) <= inner_half.y
		if in_outer and not in_inner and e.has_method("on_hit"):
			e.on_hit(facing, splash_dmg, false, self)
			# 2026-12-23, real bug found (user: "the dummies fly up when
			# they are knocked back") -- on_hit() always re-applies the
			# weapon's own base knockback (Warhammer's is (250,-220), a big
			# upward launch) unless a variety override replaces it. The
			# splash was only meant to deal reduced damage, not also launch
			# secondary targets as hard as a direct hit. Zeroed right after
			# the call -- on_hit() sets _pending_knockback synchronously
			# before its own first await, so this lands after that write
			# and before anything consumes it.
			if "_pending_knockback" in e:
				e._pending_knockback = Vector2.ZERO
			_hit_this_swing.append(e)

func _get_air_hitbox_size() -> Vector2:
	var size: Vector2 = GameData.weapon_hitbox_size * AIR_HITBOX_SIZE_MULT
	match GameData.current_weapon:
		"sword":
			size.x += SWORD_AIR_WIDTH_BOOST
		"spear":
			size.y += SPEAR_AIR_HEIGHT_BOOST
	return size

func _plunge_hit(enemy: Node, hit_dir: int, dmg: int) -> void:
	if enemy.get("hp") == null or enemy.hp <= 0:
		return
	var defense = enemy.get("defense") or 0
	var final_dmg = GameData.calc_damage(float(dmg), float(defense))
	# Executioner — instakill at ≤15% HP
	if GameData.executioner_chance > 0.0:
		var emax: float = float(enemy.get("max_hp") if enemy.get("max_hp") != null else 100)
		if emax > 0 and enemy.hp <= emax * 0.15 and randf() < GameData.executioner_chance:
			final_dmg = int(enemy.hp)
	if enemy.get("regen_delay_timer") != null:
		enemy.regen_delay_timer = 3.0
	enemy.hp -= final_dmg
	if enemy.get("immortal"):
		enemy.hp = max(1.0, enemy.hp)
	GameData.spawn_damage_number(final_dmg, enemy.global_position)
	if GameData.lifesteal > 0.0:
		GameData.hp = min(GameData.max_hp, GameData.hp + int(float(final_dmg) * GameData.lifesteal))
	# Anger Strikes — bonus % of enemy max HP when Power Herb active
	if GameData.anger_strikes_pct > 0.0 and GameData.active_herb != null and GameData.active_herb.item_id == "herbPower":
		var emax: float = float(enemy.get("max_hp") if enemy.get("max_hp") != null else 100)
		var bonus: int = max(1, int(emax * GameData.anger_strikes_pct))
		enemy.hp -= bonus
		GameData.spawn_damage_number(bonus, enemy.global_position + Vector2(0, -14), Color(0.7, 0.2, 1.0))
	var color_rect = enemy.get_node_or_null("ColorRect")
	var orig: Color = enemy.get("original_color") if enemy.get("original_color") != null else Color.WHITE
	if color_rect:
		color_rect.color = Color.RED
	if enemy.hp <= 0 and not enemy.get("immortal"):
		GameData.mark_removed(get_tree().current_scene.scene_file_path, enemy.name)
		GameData.glint_register_kill()
		GameData.gain_xp(enemy.get("xp_reward") or 0)
		await get_tree().create_timer(0.5).timeout
		if is_instance_valid(enemy):
			enemy.queue_free()
		return
	_plunge_effect(enemy, hit_dir, color_rect, orig)

func _plunge_effect(enemy: Node, hit_dir: int, color_rect: ColorRect, orig: Color) -> void:
	# is_stunned/_pending_knockback are base_enemy.gd fields — not every
	# "enemies"-group member declares them (e.g. hollowfang.gd extends
	# CharacterBody2D directly), so skip the whole stun/knockback sequence
	# for anything that doesn't support it rather than crashing on the
	# undeclared-property write. (color_rect is already null for those
	# targets too, since it's looked up by a node name only base_enemy.gd
	# enemies have, so nothing else here needs guarding.)
	if not ("is_stunned" in enemy):
		return
	enemy.is_stunned = true
	match GameData.current_weapon:
		"warhammer":
			enemy._pending_knockback = Vector2(hit_dir * 450.0, -200.0)
			GameData.show_stun_stars(enemy, 1.2)
			await get_tree().create_timer(0.2).timeout
			if is_instance_valid(color_rect): color_rect.color = orig
			if is_instance_valid(enemy): enemy.velocity.x = 0
			await get_tree().create_timer(1.0).timeout
			if is_instance_valid(enemy): enemy.is_stunned = false
		"sword":
			enemy._pending_knockback = Vector2(facing * 38.0, -105.0)
			await get_tree().create_timer(0.2).timeout
			if is_instance_valid(color_rect): color_rect.color = orig
			await get_tree().create_timer(0.35).timeout
			if is_instance_valid(enemy): enemy.is_stunned = false
		"fist":
			enemy._pending_knockback = Vector2(0.0, -188.0)
			await get_tree().create_timer(0.2).timeout
			if is_instance_valid(color_rect): color_rect.color = orig
			await get_tree().create_timer(0.3).timeout
			if is_instance_valid(enemy): enemy.is_stunned = false
		"spear":
			enemy._pending_knockback = Vector2(0.0, -150.0)
			await get_tree().create_timer(0.2).timeout
			if is_instance_valid(color_rect): color_rect.color = orig
			await get_tree().create_timer(0.3).timeout
			if is_instance_valid(enemy): enemy.is_stunned = false
		"chain_claw":
			enemy._pending_knockback = Vector2(hit_dir * 100.0, -50.0)
			await get_tree().create_timer(0.2).timeout
			if is_instance_valid(color_rect): color_rect.color = orig
			await get_tree().create_timer(0.1).timeout
			if is_instance_valid(enemy): enemy.is_stunned = false


# enemy.global_position sits at each enemy's own collision origin — fine for
# normal-sized enemies (effectively their body center), but wildly off for a
# huge boss like Hollowfang. get_targeting_points() (opt-in hook) lets an
# enemy expose several candidate points (e.g. head/body/tail markers placed
# by hand in the editor) instead of one fixed spot — picks whichever is
# actually closest to Elana, so short-range effects can connect near any
# part of a large boss. get_targeting_center() is a single-point version of
# the same hook for enemies that only need one. Falls back to plain
# global_position for anything implementing neither.
func _enemy_target_pos(enemy: Node) -> Vector2:
	if enemy.has_method("get_targeting_points"):
		var points: Array = enemy.get_targeting_points()
		if not points.is_empty():
			var best: Vector2 = points[0]
			var best_dist: float = global_position.distance_to(best)
			for i in range(1, points.size()):
				var d: float = global_position.distance_to(points[i])
				if d < best_dist:
					best_dist = d
					best = points[i]
			return best
	if enemy.has_method("get_targeting_center"):
		return enemy.get_targeting_center()
	return enemy.global_position

# 2026-08-25, user explicit: "BASE IS X2 ON MAX LEVEL" -- the base Elec Bolt
# cast range/cone (previously a flat 125px, untouched by any skill) now
# scales with Chain Lightning's level, exactly doubling at max level 3
# (125 + (125/3)*3 = 250). Shared by _find_elec_target() (real hit
# detection) AND _draw()'s aim-cone visual below -- pulled into one helper
# after a real bug: _draw() had its own separate hardcoded 125 that never
# got touched when the detection range above was first made to scale,
# leaving the on-screen cone stuck at the old size while the actual
# functional range had already grown (user report: "why dont we update the
# visual for the range").
func _elec_bolt_range() -> float:
	const BASE_RANGE: float = 125.0
	return BASE_RANGE + (BASE_RANGE / 3.0) * float(GameData.chain_lightning_count)

func _find_elec_target() -> Node:
	var max_range: float = _elec_bolt_range()
	const HALF_ANGLE_DEG = 35.0
	var aim = (get_global_mouse_position() - global_position).normalized()
	var closest: Node = null
	var closest_dist = INF
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var to_enemy: Vector2 = _enemy_target_pos(enemy) - global_position
		var dist = to_enemy.length()
		if dist > max_range:
			continue
		if abs(rad_to_deg(aim.angle_to(to_enemy.normalized()))) > HALF_ANGLE_DEG:
			continue
		if dist < closest_dist:
			closest_dist = dist
			closest = enemy
	return closest

func _cast_elec_bolt(from_storm: bool = false) -> void:
	var closest: Node = _find_elec_target()
	if closest == null:
		return
	elemental_cooldown_timer = ELEMENTAL_COOLDOWN * (1.0 - GameData.casting_speed_bonus)
	var bolt_dmg: int = GameData.get_magic_damage()
	var hit_dir: int = 1 if closest.global_position.x >= global_position.x else -1
	closest.on_elemental_hit("elec", hit_dir, bolt_dmg, self)
	_draw_elec_bolt(global_position, _enemy_center(closest))
	if GameData.chain_lightning_count > 0:
		var prev: Node = closest
		var chain_dmg: int = int(bolt_dmg * 0.7)
		for _i in GameData.chain_lightning_count:
			var next: Node = _find_chain_target(prev, GameData.chain_lightning_count)
			if next == null:
				break
			var chain_dir: int = 1 if next.global_position.x >= prev.global_position.x else -1
			next.on_elemental_hit("elec", chain_dir, chain_dmg, self)
			_draw_elec_bolt(_enemy_center(prev), _enemy_center(next))
			chain_dmg = int(chain_dmg * 0.7)
			prev = next
	if not from_storm and GameData.double_cast_mult > 0.0:
		var dc_dmg: int = int(float(bolt_dmg) * GameData.double_cast_mult)
		_delay_second_elec(dc_dmg)

func _delay_second_elec(dmg: int) -> void:
	await get_tree().create_timer(0.2).timeout
	if not is_instance_valid(self) or not GameData.elemental_active or GameData.elemental_element != "elec":
		return
	var closest: Node = _find_elec_target()
	if closest == null:
		return
	var hit_dir: int = 1 if closest.global_position.x >= global_position.x else -1
	closest.on_elemental_hit("elec", hit_dir, dmg, self)
	_draw_elec_bolt(global_position, _enemy_center(closest))

# Enemies' global_position sits at their feet (collision origin) — offset
# upward so elec effects visually connect to the middle of their body
# instead of the ground beneath them.
func _enemy_center(enemy: Node) -> Vector2:
	return _enemy_target_pos(enemy) + Vector2(0, -10)

const ELEC_BOLT_NATIVE_WIDTH: float = 24.0
const ELEC_BOLT_NATIVE_HEIGHT: float = 16.0
const ELEC_BOLT_FRAME_COUNT: int = 4
const ELEC_BOLT_FRAME_INTERVAL: float = 0.05
const ELEC_BOLT_VISIBLE_DURATION: float = 0.25

# Elec is an instant hitscan zap (no travel time like fire/frost) — the bolt
# sprite is repeated end-to-end at native scale along the strike path
# (never squashed/stretched). If the distance isn't an exact multiple of the
# sprite's width, the leftover space gets one cropped partial segment instead
# of compressing every segment's spacing to fit evenly.
func _draw_elec_bolt(from: Vector2, to: Vector2) -> void:
	var diff = to - from
	var dist = diff.length()
	var angle = diff.angle()
	var dir = diff.normalized() if dist > 0.0 else Vector2.RIGHT
	var full_segments = int(dist / ELEC_BOLT_NATIVE_WIDTH)
	var leftover = dist - float(full_segments) * ELEC_BOLT_NATIVE_WIDTH

	var segments: Array[AnimatedSprite2D] = []
	for i in full_segments:
		var pos = from + dir * (ELEC_BOLT_NATIVE_WIDTH * (float(i) + 0.5))
		segments.append(_spawn_elec_bolt_segment(pos, angle))

	if leftover > 1.0:
		var pos = from + dir * (ELEC_BOLT_NATIVE_WIDTH * float(full_segments) + leftover / 2.0)
		segments.append(_spawn_elec_bolt_segment(pos, angle, leftover))

	# Traveling-spark look (assets/elemental_attacks/README.md step 5): piece
	# j shows frame (n + j*3) % 4, n rising by 1 every 50ms — fire-and-forget,
	# not awaited, so _draw_elec_bolt() itself stays synchronous for its
	# chain-lightning/Storm/Glint's Chain callers.
	_animate_elec_bolt_segments(segments)
	_spawn_elec_bolt_glow(from + diff * 0.5, angle, dist)
	_spawn_elec_impact_glow(to)

func _spawn_elec_bolt_segment(pos: Vector2, angle: float, crop_width: float = -1.0) -> AnimatedSprite2D:
	var sprite = AnimatedSprite2D.new()
	if crop_width > 0.0:
		# Every piece starts and ends in the middle of its side, so cropping
		# from each frame's own leading edge keeps that join intact — only
		# the piece's trailing/far end is the one actually cut short.
		var cropped_frames = SpriteFrames.new()
		cropped_frames.set_animation_loop("default", true)
		var tex = load("res://assets/elemental_attacks/elec_bolt.png")
		for i in ELEC_BOLT_FRAME_COUNT:
			var atlas = AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = Rect2(float(i) * ELEC_BOLT_NATIVE_WIDTH, 0, crop_width, ELEC_BOLT_NATIVE_HEIGHT)
			atlas.filter_clip = true
			cropped_frames.add_frame("default", atlas)
		sprite.sprite_frames = cropped_frames
	else:
		sprite.sprite_frames = ElementArt.frames("elec_bolt")
	sprite.animation = "default"
	sprite.centered = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.global_position = pos
	sprite.rotation = angle
	sprite.z_index = 10
	get_tree().current_scene.add_child(sprite)
	var tween := sprite.create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, ELEC_BOLT_VISIBLE_DURATION)
	tween.tween_callback(sprite.queue_free)
	return sprite

func _animate_elec_bolt_segments(segments: Array[AnimatedSprite2D]) -> void:
	var n := 0
	var elapsed := 0.0
	while elapsed < ELEC_BOLT_VISIBLE_DURATION:
		for j in segments.size():
			if is_instance_valid(segments[j]):
				segments[j].frame = (n + j * 3) % ELEC_BOLT_FRAME_COUNT
		await get_tree().create_timer(ELEC_BOLT_FRAME_INTERVAL).timeout
		elapsed += ELEC_BOLT_FRAME_INTERVAL
		n += 1

# Linear fill instead of radial — fades only across the bolt's thickness
# (top-to-bottom of the texture) and stays uniformly bright along its full
# length, so it reads as a straight bar of light instead of an ellipse.
# Two layers: a normal one that fades slowly, and a thinner/hotter one on
# top that fades out quick.
func _spawn_elec_bolt_glow(pos: Vector2, angle: float, length: float) -> void:
	_spawn_elec_line_light(pos, angle, length, 4, 6.0, 0.8)
	_spawn_elec_line_light(pos, angle, length, 8, 10.0, 0.15)

func _spawn_elec_line_light(pos: Vector2, angle: float, length: float, thickness: int, energy: float, fade_duration: float) -> void:
	var gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0, 0.5, 1])
	gradient.colors = PackedColorArray([
		Color(1.0, 0.9, 0.2, 0),
		Color(3.0, 3.0, 1.8, 1),
		Color(1.0, 0.9, 0.2, 0),
	])
	var tex = GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_LINEAR
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	# Width baked directly to the bolt's actual length, height fixed (and
	# thin) — texture_scale stays at 1.0 so thickness never couples to
	# length, and width never overshoots past the bolt's visible ends.
	tex.width = max(8, int(length))
	tex.height = thickness

	var light = PointLight2D.new()
	light.texture = tex
	light.color = Color.WHITE
	light.energy = energy
	light.texture_scale = 1.0
	light.rotation = angle
	light.global_position = pos
	light.z_index = 10
	get_tree().current_scene.add_child(light)
	var tween := light.create_tween()
	# Sharp flash instead of a slow fade — hits hard then cuts out fast.
	tween.tween_property(light, "energy", 0.0, fade_duration)
	tween.tween_callback(light.queue_free)

# Two radial bursts stacked at the same spot (the bolt's landing point) — a
# big one that fades slowly (matching the normal line's speed), and a
# smaller, more intense one on top that fades out quick (matching the
# intense line's speed).
func _spawn_elec_impact_glow(pos: Vector2) -> void:
	_spawn_elec_radial_light(pos, 0.18, 0.3, 5.0, 0.8)
	_spawn_elec_radial_light(pos, 0.4, 0.65, 10.0, 0.15)

func _spawn_elec_radial_light(pos: Vector2, start_scale: float, end_scale: float, energy: float, fade_duration: float) -> void:
	var gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0, 0.35, 1])
	gradient.colors = PackedColorArray([
		Color(3.0, 3.0, 1.8, 1),
		Color(1.0, 0.9, 0.2, 0.6),
		Color(1.0, 0.9, 0.2, 0),
	])
	var tex = GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1, 0.5)
	tex.width = 96
	tex.height = 96

	var light = PointLight2D.new()
	light.texture = tex
	light.color = Color.WHITE
	light.energy = energy
	light.texture_scale = start_scale
	light.global_position = pos
	light.z_index = 10
	get_tree().current_scene.add_child(light)
	var tween := light.create_tween()
	tween.set_parallel(true)
	tween.tween_property(light, "energy", 0.0, fade_duration)
	tween.tween_property(light, "texture_scale", end_scale, fade_duration)
	tween.set_parallel(false)
	tween.tween_callback(light.queue_free)

# range_level drives how far each hop can reach -- shared by TWO unrelated
# chain-lightning systems that both call this (Glint's melee-triggered
# "Chain" passive AND the elemental tree's own "Chain Lightning" stat on
# the Elec Bolt cast), so each caller passes its OWN relevant skill level
# rather than this function assuming one particular skill. 2026-08-25, real
# bug found: this used to hardcode g_chain's level even when called from
# the elemental Elec Bolt path, so leveling "Chain Lightning" (path 3) grew
# arc count correctly but never actually moved the range at all (user
# report: "same range... are you changing the jump range instead" -- they
# were leveling chain_lightning_count, not g_chain).
func _find_chain_target(prev: Node, range_level: int) -> Node:
	var chain_range: float = GameData.CHAIN_LIGHTNING_RANGE_BASE + GameData.CHAIN_LIGHTNING_RANGE_PER_LEVEL * float(range_level)
	var best: Node = null
	var best_dist: float = chain_range
	var prev_pos: Vector2 = _enemy_target_pos(prev)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy == prev:
			continue
		var dist: float = _enemy_target_pos(enemy).distance_to(prev_pos)
		if dist < best_dist:
			best_dist = dist
			best = enemy
	return best

# ── Herb charged skill dispatcher ──────────────────────────────────────────────

func _trigger_herb_skill() -> void:
	if GameData.active_herb == null:
		return
	match GameData.active_herb.item_id:
		"herbElementalFire":  _herb_fire_blast()
		"herbElementalFrost": _herb_ice_wall()
		"herbAgility":      _herb_flash_stun()
		"herbPower":      _herb_blood_fury()
		# herbHeal (Life Barrier) is a hold-channel like herbElementalElec
		# (Storm) — started at charge-threshold, stopped on release.

# ── 1. Fire Blast — herbElementalFire ──────────────────────────────────────────────────

func _herb_fire_blast() -> void:
	if not GameData.is_skill_unlocked("fire_blast_skill"):
		return
	add_camera_trauma(0.6)
	const RADIUS := 40.0
	var dmg = GameData.get_magic_damage()
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.global_position.distance_to(global_position) <= RADIUS:
			var dir: int = int(sign(enemy.global_position.x - global_position.x))
			if dir == 0: dir = facing
			enemy.on_elemental_hit("fire", dir, dmg, self)
			# _pending_knockback is a base_enemy.gd field — not every
			# "enemies"-group member declares it (e.g. hollowfang.gd).
			if "_pending_knockback" in enemy:
				enemy._pending_knockback = (enemy.global_position - global_position).normalized() * 75.0 + Vector2(0.0, -30.0)
	# z=2: drawn in front of Elana/her aura/enemies (all default to 0) — she's
	# covered at first, then the blast opens from the middle and reveals her
	# again (assets/elemental_attacks/README.md step 2). ART's own offset
	# (-40, half the picture's height) already assumes it's anchored at her
	# feet, not her mid-body origin — LADDER_FEET_OFFSET below is that same
	# feet point used elsewhere in this file.
	ElementArt.once(get_parent(), global_position + Vector2(0, LADDER_FEET_OFFSET), "fire_blast", 2)

# ── 2. Ice Wall — herbElementalFrost ───────────────────────────────────────────────────

func _herb_ice_wall() -> void:
	if not GameData.is_skill_unlocked("shield_wall_skill"):
		return
	var wall = preload("res://ice_wall.gd").new()
	wall.hp = float(GameData.get_magic_damage()) * 2.0
	# ART's "ice_wall"/"ice_wall_form" offset (-24, half the picture's
	# height) assumes it grows from her feet, not her mid-body origin.
	wall.global_position = global_position + Vector2(facing * 16.0, LADDER_FEET_OFFSET)
	get_parent().add_child(wall)

# ── 3. Storm — herbElementalElec ──────────────────────────────────────────────────────

func _herb_storm() -> void:
	if not GameData.is_skill_unlocked("storm_skill"):
		return
	if _storm_active:
		return
	_storm_active = true
	GameData.herb_drain_multiplier = 3.0
	_run_storm()

func _run_storm() -> void:
	while _storm_active and GameData.active_herb != null:
		_cast_elec_bolt(true)
		await get_tree().create_timer(0.2).timeout
	_storm_active = false
	if GameData.active_herb != null and GameData.herb_drain_multiplier == 3.0:
		GameData.herb_drain_multiplier = 1.0

# ── 4. Flash Stun — Agility Herb ─────────────────────────────────────────────────────

func _herb_flash_stun() -> void:
	if not GameData.is_skill_unlocked("flash_stun_skill"):
		return
	var cost: float = GameData.herb_max_timer * 0.25
	if GameData.herb_timer < cost:
		return
	GameData.herb_timer -= cost
	for enemy in get_tree().get_nodes_in_group("enemies"):
		# stun_timer/is_stunned are base_enemy.gd fields — not every
		# "enemies"-group member declares them (e.g. hollowfang.gd extends
		# CharacterBody2D directly and has no stun state at all).
		if not ("is_stunned" in enemy):
			continue
		enemy.stun_timer = 3.0
		enemy.is_stunned = true
		enemy.velocity = Vector2.ZERO
		# Cancel a mid-windup attack outright. attack_cooldown gets a brief
		# grace period too — without it, _tick_attack()'s own restart branch
		# fires the instant is_stunned clears (windup==0, in zone, no
		# cooldown), skipping idle entirely. With it, unstun shows idle first
		# and a fresh windup only starts once the grace period runs out.
		# Not every "enemies" member has this (training_dummy doesn't attack).
		var windup = enemy.get("attack_windup_timer")
		var anim_timer = enemy.get("attack_anim_timer")
		var mid_attack = (windup != null and windup > 0.0) or (anim_timer != null and anim_timer > 0.0)
		if mid_attack:
			enemy.attack_windup_timer = 0.0
			enemy.attack_anim_timer = 0.0
			enemy.attack_cooldown = max(enemy.attack_cooldown, 0.4)
		var cr = enemy.get_node_or_null("ColorRect")
		if cr:
			cr.color = Color(1.0, 1.0, 0.3)
			get_tree().create_timer(3.0).timeout.connect(func():
				if is_instance_valid(enemy): cr.color = enemy.original_color)
		GameData.show_stun_stars(enemy, 3.0)
	_show_circle_flash(global_position, 200.0, Color(1.0, 1.0, 0.5, 0.35))

# ── 5. Life Barrier — Heal Herb ───────────────────────────────────────────────────

func _start_life_barrier() -> void:
	if not GameData.is_skill_unlocked("life_barrier_skill") or _life_barrier_active:
		return
	_life_barrier_active = true
	GameData.herb_drain_multiplier = 2.0
	_life_barrier_visual.aura = _herb_aura
	_life_barrier_visual.start()

func _stop_life_barrier() -> void:
	_life_barrier_active = false
	if GameData.herb_drain_multiplier == 2.0:
		GameData.herb_drain_multiplier = 1.0
	_life_barrier_visual.stop()

# ── 6. Blood Fury — Power Herb ─────────────────────────────────────────────────────

func _herb_blood_fury() -> void:
	if not GameData.is_skill_unlocked("blood_fury_skill"):
		return
	if _blood_fury_active:
		_blood_fury_active = false
		GameData.damage_multiplier /= 2.0
		if GameData.herb_drain_multiplier == 1.5:
			GameData.herb_drain_multiplier = 1.0
		_blood_fury_visual.stop()
	else:
		_blood_fury_active = true
		GameData.damage_multiplier *= 2.0
		GameData.herb_drain_multiplier = 1.5
		_blood_fury_visual.aura = _herb_aura
		_blood_fury_visual.start()

# ── Shared visual helper ───────────────────────────────────────────────────────

func _show_circle_flash(pos: Vector2, radius: float, color: Color) -> void:
	var poly := Polygon2D.new()
	poly.color = color
	poly.global_position = pos
	poly.z_index = 3
	var pts := PackedVector2Array()
	for i in 24:
		var a := (float(i) / 24.0) * TAU
		pts.append(Vector2(cos(a), sin(a)) * radius)
	poly.polygon = pts
	get_parent().add_child(poly)
	var tween := get_tree().create_tween()
	tween.tween_property(poly, "modulate:a", 0.0, 0.35)
	tween.tween_callback(poly.queue_free)
