extends Node2D

const Arena := preload("res://scripts/arena.gd")
const TouchButton := preload("res://scripts/touch_button.gd")
const SYSTEM_ACCENT := Color("#ffd494")
const COMBAT_SIZE := Vector2(64, 60)
const COMMAND_SIZE := Vector2(116, 48)

var enabled := false
var arena: Arena
var controls_one: Node2D
var controls_two: Node2D
var pause_button: TouchButton
var restart_button: TouchButton
var continue_button: TouchButton
var bindings: Dictionary[StringName, StringName]

static func should_show() -> bool:
	return OS.has_feature("mobile") or DisplayServer.is_touchscreen_available() or "--touch-controls" in OS.get_cmdline_user_args()

func configure(match_arena: Arena) -> void:
	arena = match_arena
	enabled = should_show()
	set_process(enabled)
	if not enabled:
		return
	if "--touch-controls" in OS.get_cmdline_user_args():
		Input.emulate_touch_from_mouse = true
	controls_one = Node2D.new()
	controls_one.name = "PlayerOne"
	controls_two = Node2D.new()
	controls_two.name = "PlayerTwo"
	add_child(controls_one)
	add_child(controls_two)
	_add_player(controls_one, "p1_", arena.first.accent, arena.first.ability != null, 25.0, 731.0 if not arena.local_multiplayer else 235.0)
	if arena.local_multiplayer:
		_add_player(controls_two, "p2_", arena.second.accent, arena.second.ability != null, 521.0, 731.0)
		_add_player_label(controls_one, "J1", Vector2(25, 370), arena.first.accent)
		_add_player_label(controls_two, "J2", Vector2(521, 370), arena.second.accent)
	pause_button = _button(self, "Pausa", &"pause_match", Vector2(302, 128), COMMAND_SIZE, SYSTEM_ACCENT)
	_button(self, "Menú", &"return_to_menu", Vector2(658, 128), COMMAND_SIZE, SYSTEM_ACCENT)
	restart_button = _button(self, "Reiniciar", &"restart", Vector2(480, 278), Vector2(178, 52), SYSTEM_ACCENT)
	continue_button = _button(self, "Continuar", &"ui_accept", Vector2(480, 278), Vector2(178, 52), SYSTEM_ACCENT)
	sync()

func _process(_delta: float) -> void:
	sync()

func just_pressed(action: StringName) -> bool:
	return bindings.has(action) and Input.is_action_just_pressed(bindings[action])

func strength(action: StringName) -> float:
	return Input.get_action_strength(bindings[action]) if bindings.has(action) else 0.0

func _add_player(group: Node2D, prefix: String, tint: Color, has_special: bool, left_edge: float, attack_edge: float) -> void:
	_button(group, "←", prefix + "left", Vector2(left_edge + 32, 492), COMBAT_SIZE, tint)
	_button(group, "→", prefix + "right", Vector2(left_edge + 102, 492), COMBAT_SIZE, tint)
	_button(group, "Salto", prefix + "jump", Vector2(left_edge + 32, 424), COMBAT_SIZE, tint)
	_button(group, "Guardia", prefix + "guard", Vector2(left_edge + 102, 424), COMBAT_SIZE, tint)
	_button(group, "Puño", prefix + "punch", Vector2(attack_edge + 32, 492), COMBAT_SIZE, tint)
	_button(group, "Patada", prefix + "kick", Vector2(attack_edge + 102, 492), COMBAT_SIZE, tint)
	if has_special:
		_button(group, "Especial", prefix + "special", Vector2(attack_edge + 172, 492), COMBAT_SIZE, tint.lightened(0.22))

func _add_player_label(group: Node2D, caption: String, origin: Vector2, tint: Color) -> void:
	var label := Label.new()
	label.text = caption
	label.position = origin
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", tint)
	group.add_child(label)

func _button(parent: Node2D, label: String, input_action: StringName, center: Vector2, size: Vector2, tint: Color) -> TouchButton:
	var button := TouchButton.new()
	button.name = input_action
	var touch_action := StringName("touch_" + String(input_action))
	if not InputMap.has_action(touch_action):
		InputMap.add_action(touch_action)
	bindings[input_action] = touch_action
	button.configure(label, touch_action, center, size, tint)
	parent.add_child(button)
	return button

func sync() -> void:
	if not enabled:
		return
	var fighting := not arena.paused and arena.phase == Arena.Phase.FIGHT
	var finished := arena.phase == Arena.Phase.MATCH_END
	var story_won := finished and arena.story_run != null and arena.first_wins == Arena.ROUNDS_TO_WIN
	controls_one.visible = fighting
	controls_two.visible = fighting and arena.local_multiplayer
	pause_button.visible = not finished
	pause_button.set_caption("Reanudar" if arena.paused else "Pausa")
	restart_button.visible = arena.paused or (finished and not story_won)
	restart_button.set_caption("Reintentar" if finished and arena.story_run != null else "Reiniciar")
	continue_button.visible = story_won
