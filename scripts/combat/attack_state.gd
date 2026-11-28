extends LimboState

const AttackData := preload("res://scripts/combat/attack_data.gd")
const CANCEL_GRACE := 0.04
const FINISHED := &"attack_finished"

var moves: Dictionary[StringName, AttackData]
var move: AttackData
var elapsed := 0.0
var connected := false
var hit_confirmed := false
var queued_move: AttackData

func start(attack: AttackData) -> void:
	move = attack
	elapsed = 0.0
	connected = false
	hit_confirmed = false
	queued_move = null

func contact_move() -> AttackData:
	if move != null and not connected and elapsed >= move.startup and elapsed <= move.active_end:
		return move
	return null

func confirm_contact(can_chain: bool) -> void:
	connected = true
	hit_confirmed = can_chain

func buffer(strike: StringName, grounded: bool) -> void:
	if strike == &"" or move == null or queued_move != null or not grounded:
		return
	if (connected and not hit_confirmed) or elapsed > move.active_end + CANCEL_GRACE:
		return
	var next_attack: StringName = move.follow_ups.get(strike, &"")
	queued_move = moves.get(next_attack)

func _update(delta: float) -> void:
	var fighter = agent
	var previous_time := elapsed
	elapsed += delta
	if fighter.grounded and move.advance > 0.0:
		var startup_fraction := (minf(elapsed, move.startup) - minf(previous_time, move.startup)) / move.startup
		fighter.position.x += fighter.face * move.advance * startup_fraction
	if hit_confirmed and queued_move != null and elapsed > move.active_end:
		start(queued_move)
	elif elapsed >= move.duration:
		dispatch(FINISHED)

func _exit() -> void:
	start(null)
