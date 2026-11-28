extends Node2D

const Roster := preload("res://scripts/roster.gd")

const AbilityMachine := preload("res://scripts/abilities/ability_machine.gd")
const AttackData := preload("res://scripts/combat/attack_data.gd")
const CombatMachine := preload("res://scripts/combat/combat_machine.gd")
const Moveset := preload("res://scripts/combat/moveset.gd")
const COMBAT_SCENE := preload("res://scenes/characters/combat.tscn")
const DEFAULT_MOVESET := preload("res://assets/combat/default_moveset.tres")

const MAX_HEALTH := 100
const GRAVITY := 1500.0
const COMBO_DISPLAY_TIME := 1.1

@export var fighter_name := ""
@export var accent := Color.WHITE
@export var original_accent := Color.TRANSPARENT
@export_range(1.0, 1000.0, 1.0, "or_greater") var walk_speed := 233.0
@export_range(1.0, 1000.0, 1.0, "or_greater") var jump_speed := 525.0
@export var face := 1.0
@export var moveset: Moveset = DEFAULT_MOVESET

@onready var visual: Node2D = $Visual
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var ability: AbilityMachine = get_node_or_null("Ability")
@onready var combat: CombatMachine = get_node_or_null("Combat")

var health := MAX_HEALTH
var elevation := 0.0
var vertical_speed := 0.0
var movement := 0.0
var grounded := true
var stun_left := 0.0
var knockback := 0.0
var block_reaction_scale := 1.0
var hits_taken := 0
var combo_hits := 0
var combo_display_left := 0.0

func _ready() -> void:
	if original_accent.a > 0.0:
		$Visual/Sprite2D.material = Roster.palette(original_accent, accent)
	if combat == null:
		combat = COMBAT_SCENE.instantiate()
		add_child(combat)
	combat.configure(self, moveset if moveset != null else DEFAULT_MOVESET)
	if ability != null:
		ability.initialize(self)
		ability.set_active(true)
	_update_visual(0.0)

func reset_at(x: float, floor_y: float, direction: float) -> void:
	if ability != null:
		ability.reset()
	position = Vector2(x, floor_y)
	face = direction
	health = MAX_HEALTH
	elevation = 0.0
	vertical_speed = 0.0
	movement = 0.0
	grounded = true
	combat.reset()
	stun_left = 0.0
	knockback = 0.0
	block_reaction_scale = 1.0
	hits_taken = 0
	combo_hits = 0
	combo_display_left = 0.0
	animation_player.stop()
	animation_player.play(&"idle")
	_update_visual(0.0)

func step(delta: float, axis: float, jump: bool, guard: bool, strike: StringName, rival_x: float, special := false) -> void:
	movement = 0.0
	if ability != null:
		if special and ability.is_available() and grounded and stun_left <= 0.0 and not combat.is_attacking():
			face_rival(rival_x)
			combat.set_guarding(false)
			ability.dispatch(AbilityMachine.ACTIVATE)
		if ability.advance_ability(delta):
			_update_visual(delta)
			return
	combat.tick(delta, axis, jump, guard, strike, rival_x)

	if not grounded:
		elevation += vertical_speed * delta
		vertical_speed -= GRAVITY * delta
		if elevation <= 0.0:
			elevation = 0.0
			vertical_speed = 0.0
			grounded = true
	_update_visual(delta)

func face_rival(rival_x: float) -> void:
	if absf(rival_x - position.x) > 1.0:
		face = signf(rival_x - position.x)

func move_with_input(delta: float, axis: float, jump: bool) -> void:
	movement = axis
	position.x += axis * walk_speed * delta
	if grounded and jump:
		vertical_speed = jump_speed
		grounded = false

func step_stun(delta: float) -> void:
	stun_left = maxf(0.0, stun_left - delta)
	position.x += knockback * delta
	knockback = move_toward(knockback, 0.0, delta * 900.0)

func contact_with(rival) -> Dictionary:
	var move := combat.attack_state.contact_move()
	if move == null:
		return {}
	var ahead: float = (rival.position.x - position.x) * face
	var height_difference: float = elevation + move.height - rival.elevation
	if ahead < 0.0 or ahead > move.reach or height_difference < 13.0 or height_difference > 105.0:
		return {}
	var blocked: bool = rival.combat.is_guarding() and (position.x - rival.position.x) * rival.face > 0.0
	combat.attack_state.confirm_contact(not blocked and grounded and rival.grounded)
	return {"move": move, "blocked": blocked, "direction": face}

func receive(contact: Dictionary) -> int:
	var move: AttackData = contact["move"]
	var blocked: bool = contact["blocked"]
	if blocked:
		hits_taken = 0
	else:
		# A hit starts a new count once the defender has recovered.
		var continuing := combat.is_hurt() and stun_left > 0.0
		hits_taken = hits_taken + 1 if continuing else 1
		health = maxi(0, health - move.damage)
		if ability != null:
			ability.interrupt()
	stun_left = 0.15 * block_reaction_scale if blocked else move.hitstun
	knockback = float(contact["direction"]) * (105.0 * block_reaction_scale if blocked else 220.0)
	combat.react(blocked)
	_update_visual(0.0)
	return hits_taken

func _update_visual(delta: float) -> void:
	visual.transform = Transform2D(Vector2(face, 0), Vector2.DOWN, Vector2(0, -elevation))
	var move := combat.attack_state.move
	var pose := &"idle"
	if move != null:
		pose = move.animation
	elif combat.is_guarding():
		pose = &"guard"
	elif combat.is_hurt():
		pose = &"hurt"
	elif not grounded:
		pose = &"jump"
	elif not is_zero_approx(movement):
		pose = &"walk"
	if animation_player.assigned_animation != pose:
		animation_player.play(pose)
		animation_player.advance(0.0)
	if move != null:
		var clip_time := combat.attack_state.elapsed / move.duration * animation_player.current_animation_length
		animation_player.seek(clip_time, true)
	else:
		animation_player.advance(delta)
	queue_redraw()

func _draw() -> void:
	var shadow_scale := 1.0 - clampf(elevation / 160.0, 0.0, 0.55)
	draw_set_transform(Vector2(0, 4), 0.0, Vector2(shadow_scale, 0.24 * shadow_scale))
	draw_circle(Vector2.ZERO, 45, Color(0.02, 0.02, 0.08, 0.48))
	if ability != null and ability.is_using_ability():
		draw_circle(Vector2.ZERO, 42, Color(accent, 0.25))
		draw_circle(Vector2.ZERO, 42, accent, false, 3.0, true)
