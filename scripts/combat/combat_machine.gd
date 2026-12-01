extends LimboHSM

const AttackState := preload("res://scripts/combat/attack_state.gd")
const AttackData := preload("res://scripts/combat/attack_data.gd")
const Moveset := preload("res://scripts/combat/moveset.gd")

const MOVE := &"move"
const ATTACK := &"attack"
const GUARD := &"guard"
const HURT := &"hurt"

@onready var movement_state: LimboState = $Movement
@onready var guard_state: LimboState = $Guard
@onready var attack_state: AttackState = $Attack
@onready var hurt_state: LimboState = $Hurt

var fighter
var axis := 0.0
var jump := false
var guard := false
var strike := &""
var rival_x := 0.0

func _ready() -> void:
	update_mode = LimboHSM.MANUAL
	initial_state = movement_state
	add_transition(anystate(), movement_state, MOVE)
	add_transition(anystate(), attack_state, ATTACK)
	add_transition(anystate(), guard_state, GUARD)
	add_transition(anystate(), hurt_state, HURT)
	add_transition(attack_state, movement_state, AttackState.FINISHED)
	movement_state.updated.connect(_handle_control)
	guard_state.updated.connect(_handle_control)
	hurt_state.updated.connect(_handle_control)

func configure(actor: Node2D, moveset: Moveset) -> void:
	fighter = actor
	attack_state.moves = moveset.attacks
	initialize(actor)
	set_active(true)

func reset() -> void:
	set_active(false)
	set_active(true)

func tick(delta: float, move_axis: float, jump_pressed: bool, guard_held: bool, attack_input: StringName, opponent_x: float) -> void:
	axis = move_axis
	jump = jump_pressed
	guard = guard_held
	strike = attack_input
	rival_x = opponent_x
	if is_attacking():
		attack_state.buffer(strike, fighter.grounded)
	update(delta)

func is_attacking() -> bool:
	return get_active_state() == attack_state

func has_attack(input: StringName) -> bool:
	return attack_state.moves.get(input) != null

func is_guarding() -> bool:
	return get_active_state() == guard_state

func is_hurt() -> bool:
	return get_active_state() == hurt_state

func is_neutral() -> bool:
	return get_active_state() == movement_state or is_guarding()

func set_guarding(enabled: bool) -> void:
	if enabled:
		_transition(guard_state, GUARD)
	else:
		_transition(movement_state, MOVE)

func react(blocked: bool) -> void:
	if blocked:
		set_guarding(true)
	else:
		_transition(hurt_state, HURT)

func queue_cpu_follow_up(rng: RandomNumberGenerator) -> void:
	if not is_attacking() or not attack_state.hit_confirmed:
		return
	var options := attack_state.move.follow_ups.keys()
	if not options.is_empty() and rng.randf() < 0.45:
		attack_state.buffer(options[rng.randi_range(0, options.size() - 1)], fighter.grounded)

func _handle_control(delta: float) -> void:
	if fighter.stun_left > 0.0:
		fighter.step_stun(delta)
		return

	fighter.face_rival(rival_x)
	if fighter.grounded and guard:
		set_guarding(true)
		return
	var attack: AttackData = attack_state.moves.get(strike)
	if attack != null:
		attack_state.start(attack)
		dispatch(ATTACK)
		return
	set_guarding(false)
	fighter.move_with_input(delta, axis, jump)

func _transition(target: LimboState, event: StringName) -> void:
	if get_active_state() != target:
		dispatch(event)
