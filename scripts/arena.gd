extends Node2D

const Fighter := preload("res://scripts/fighter.gd")
const Roster := preload("res://scripts/roster.gd")
const StoryRun := preload("res://scripts/story_run.gd")
const FLOOR_Y := 423.0
const ROUND_TIME := 45.0
const ROUNDS_TO_WIN := 2
const BODY_WIDTH := 54.0
const BOUNDS := Vector2(61.0, 899.0)

enum Phase { INTRO, FIGHT, ROUND_END, MATCH_END }
enum Mode { CPU, LOCAL, STORY }

const CONTROLS := {
	"p1_left": KEY_A, "p1_right": KEY_D, "p1_jump": KEY_W,
	"p1_guard": KEY_S, "p1_punch": KEY_F, "p1_kick": KEY_G,
	"p1_rear_punch": KEY_T, "p1_rear_kick": KEY_Y,
	"p1_special": KEY_H,
	"p2_left": KEY_LEFT, "p2_right": KEY_RIGHT, "p2_jump": KEY_UP,
	"p2_guard": KEY_DOWN, "p2_punch": KEY_K, "p2_kick": KEY_L,
	"p2_rear_punch": KEY_I, "p2_rear_kick": KEY_P,
	"p2_special": KEY_O,
	"mode_cpu": KEY_F1, "mode_local": KEY_F2, "restart": KEY_R, "pause_match": KEY_ESCAPE,
	"return_to_menu": KEY_M,
}
const ATTACK_INPUTS: Array[StringName] = [&"punch", &"kick", &"rear_punch", &"rear_kick"]

@export var mode := Mode.CPU
@export var first_character: PackedScene
@export var second_character: PackedScene
@onready var touch_controls: Node2D = $Overlay/HUD/TouchControls
var story_run: StoryRun
var story_fight_number := 0

var first: Fighter
var second: Fighter
var phase := Phase.INTRO
var round_number := 1
var first_wins := 0
var second_wins := 0
var time_left := ROUND_TIME
var phase_left := 0.0
var paused := false
var local_multiplayer: bool:
	get:
		return mode == Mode.LOCAL
var result := ""
var spark_time := 0.0
var spark_position := Vector2.ZERO
var spark_color := Color.WHITE
var cpu_wait := 0.0
var cpu_guard := 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	for action: String in CONTROLS:
		if InputMap.has_action(action):
			continue
		var event := InputEventKey.new()
		event.physical_keycode = CONTROLS[action]
		InputMap.add_action(action)
		InputMap.action_add_event(action, event)
	first = _spawn_fighter(first_character)
	second = _spawn_fighter(second_character)
	if first == null or second == null:
		set_physics_process(false)
		return
	$Overlay/HUD.arena = self
	_new_match(mode)
	touch_controls.configure(self)

func _spawn_fighter(character_scene: PackedScene) -> Fighter:
	if character_scene == null or not character_scene.can_instantiate():
		push_error("Asigna una escena de luchador para cada puesto de la arena.")
		return null
	var character := character_scene.instantiate()
	if character is Fighter:
		add_child(character)
		return character
	push_error("La raíz de %s debe usar fighter.gd." % character_scene.resource_path)
	character.free()
	return null

func _new_match(next_mode: Mode) -> void:
	mode = next_mode
	first_wins = 0
	second_wins = 0
	round_number = 1
	paused = false
	_new_round()

func prepare_story_fight(run: StoryRun) -> void:
	mode = Mode.STORY
	story_run = run
	story_fight_number = run.wins + 1
	first_character = Roster.scene(run.player_index)
	second_character = Roster.scene(run.opponents[run.wins])

func return_to_menu() -> void:
	var error := get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	if error != OK:
		push_error("No se pudo abrir el menú principal: %s" % error_string(error))

func _new_round() -> void:
	first.reset_at(305.0, FLOOR_Y, 1.0)
	second.reset_at(655.0, FLOOR_Y, -1.0)
	phase = Phase.INTRO
	phase_left = 1.25
	time_left = ROUND_TIME
	spark_time = 0.0
	cpu_wait = 0.0
	cpu_guard = 0.0
	result = ""

func _physics_process(delta: float) -> void:
	if _just_pressed("return_to_menu"):
		return_to_menu()
		return
	elif Input.is_action_just_pressed("mode_cpu"):
		Roster.open_selection(get_tree(), Mode.CPU)
		return
	elif Input.is_action_just_pressed("mode_local"):
		Roster.open_selection(get_tree(), Mode.LOCAL)
		return
	elif phase == Phase.MATCH_END and story_run != null and first_wins == ROUNDS_TO_WIN:
		if _just_pressed("ui_accept"):
			_advance_story()
			return
	elif _just_pressed("restart"):
		_new_match(mode)
	elif _just_pressed("pause_match"):
		paused = not paused

	$Overlay/HUD.queue_redraw()
	if paused:
		return
	spark_time = maxf(0.0, spark_time - delta)
	first.combo_display_left = maxf(0.0, first.combo_display_left - delta)
	second.combo_display_left = maxf(0.0, second.combo_display_left - delta)
	if phase == Phase.MATCH_END:
		return

	phase_left -= delta
	match phase:
		Phase.INTRO:
			if phase_left <= 0.0:
				phase = Phase.FIGHT
				phase_left = 0.65
		Phase.FIGHT:
			_play_frame(delta)
		Phase.ROUND_END:
			if phase_left <= 0.0:
				round_number += 1
				_new_round()

func _play_frame(delta: float) -> void:
	var old_first := first.position.x
	var old_second := second.position.x
	_read_player(first, "p1_", delta, old_second)
	if local_multiplayer:
		_read_player(second, "p2_", delta, old_first)
	else:
		_step_cpu(delta, old_first)
	_separate(old_first <= old_second)
	var first_contact := first.contact_with(second)
	var second_contact := second.contact_with(first)
	if not first_contact.is_empty():
		_resolve_contact(first, second, first_contact)
	if not second_contact.is_empty():
		_resolve_contact(second, first, second_contact)
	time_left = maxf(0.0, time_left - delta)
	if first.health == 0 or second.health == 0 or time_left <= 0.0:
		_end_round()

func _resolve_contact(attacker: Fighter, target: Fighter, contact: Dictionary) -> void:
	var hit_count := target.receive(contact)
	if hit_count > 1:
		attacker.combo_hits = hit_count
		attacker.combo_display_left = Fighter.COMBO_DISPLAY_TIME
	_show_contact(target, contact["blocked"])
	if not local_multiplayer and attacker == second:
		attacker.combat.queue_cpu_follow_up(rng)

func _read_player(fighter: Fighter, prefix: String, delta: float, rival_x: float) -> void:
	var strike := &""
	for attack in ATTACK_INPUTS:
		if fighter.combat.has_attack(attack) and _just_pressed(prefix + String(attack)):
			strike = attack
			break
	fighter.step(
		delta, _strength(prefix + "right") - _strength(prefix + "left"),
		_just_pressed(prefix + "jump"),
		_strength(prefix + "guard") > 0.0, strike, rival_x,
		_just_pressed(prefix + "special")
	)

func _just_pressed(action: StringName) -> bool:
	return Input.is_action_just_pressed(action) or touch_controls.just_pressed(action)

func _strength(action: StringName) -> float:
	return maxf(Input.get_action_strength(action), touch_controls.strength(action))

func _step_cpu(delta: float, rival_x: float) -> void:
	var offset := rival_x - second.position.x
	var distance := absf(offset)
	var axis := signf(offset) if distance > 83.0 else 0.0
	var strike := &""
	var jump := false
	var special := false
	cpu_wait -= delta
	cpu_guard = maxf(0.0, cpu_guard - delta)
	if cpu_wait <= 0.0 and second.combat.is_neutral() and second.stun_left <= 0.0:
		cpu_wait = rng.randf_range(0.19, 0.46)
		if second.grounded and second.ability != null and second.ability.should_use(first, distance):
			special = true
		elif distance < 146.0 and first.combat.is_attacking() and rng.randf() < 0.62:
			cpu_guard = rng.randf_range(0.19, 0.38)
		elif distance <= 124.0:
			strike = &"punch" if distance < 90.0 and rng.randf() < 0.7 else &"kick"
			var rear_attack := &"rear_punch" if strike == &"punch" else &"rear_kick"
			if second.combat.has_attack(rear_attack) and rng.randf() < 0.2:
				strike = rear_attack
		elif distance < 215.0 and rng.randf() < 0.16:
			jump = true
	second.step(delta, axis, jump, cpu_guard > 0.0, strike, rival_x, special)

func _separate(first_was_left: bool) -> void:
	first.position.x = clampf(first.position.x, BOUNDS.x, BOUNDS.y)
	second.position.x = clampf(second.position.x, BOUNDS.x, BOUNDS.y)
	if absf(first.elevation - second.elevation) > 73.0:
		return
	var left := first if first_was_left else second
	var right := second if first_was_left else first
	if right.position.x - left.position.x < BODY_WIDTH:
		var midpoint := (left.position.x + right.position.x) * 0.5
		left.position.x = clampf(midpoint - BODY_WIDTH * 0.5, BOUNDS.x, BOUNDS.y - BODY_WIDTH)
		right.position.x = left.position.x + BODY_WIDTH

func _show_contact(target: Fighter, blocked: bool) -> void:
	spark_time = 0.19
	spark_position = target.position + Vector2(target.face * 17.0, -target.elevation - 68.0)
	spark_color = Color("#91eeff") if blocked else Color("#ffd170")

func _end_round() -> void:
	if first.health > second.health:
		first_wins += 1
		result = first.fighter_name + " gana"
	elif second.health > first.health:
		second_wins += 1
		result = second.fighter_name + " gana"
	else:
		result = "Empate"
	if first_wins == ROUNDS_TO_WIN or second_wins == ROUNDS_TO_WIN:
		phase = Phase.MATCH_END
		if story_run != null and first_wins == ROUNDS_TO_WIN:
			story_run.wins = story_fight_number
			if story_run.wins == StoryRun.FIGHT_COUNT:
				_advance_story.call_deferred()
	else:
		phase = Phase.ROUND_END
		phase_left = 2.2

func _advance_story() -> void:
	if not is_inside_tree():
		return
	if story_run.wins == StoryRun.FIGHT_COUNT:
		story_run.open_ending(get_tree())
	else:
		story_run.open_fight(get_tree())
