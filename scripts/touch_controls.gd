extends Node2D

const Arena := preload("res://scripts/arena.gd")
const Fighter := preload("res://scripts/fighter.gd")
const TouchButton := preload("res://scripts/touch_button.gd")
const SYSTEM_ACCENT := Color("#ffd494")
const DIRECTION_SIZE := Vector2(52, 47)
const ATTACK_SIZE := Vector2(72, 62)
const COMMAND_SIZE := Vector2(116, 48)

var arena: Arena
var pause_button: TouchButton
var restart_button: TouchButton
var continue_button: TouchButton
var combat_buttons: Array[TouchButton] = []
var bindings: Dictionary[StringName, StringName]
var previous_mouse_emulation := false

static func has_touchscreen() -> bool:
	return OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()

func configure(match_arena: Arena) -> void:
	arena = match_arena
	previous_mouse_emulation = Input.emulate_touch_from_mouse
	Input.emulate_touch_from_mouse = true
	if arena.local_multiplayer:
		_add_player(arena.first, "p1_", Vector2(107, 443), 243.0, "J1")
		_add_player(arena.second, "p2_", Vector2(580, 443), 716.0, "J2")
	else:
		_add_player(arena.first, "p1_", Vector2(122, 443), 729.0)
	pause_button = _button(self, "Pausa", &"pause_match", Vector2(302, 128), COMMAND_SIZE, SYSTEM_ACCENT)
	_button(self, "Menú", &"return_to_menu", Vector2(658, 128), COMMAND_SIZE, SYSTEM_ACCENT)
	restart_button = _button(self, "Reiniciar", &"restart", Vector2(480, 278), Vector2(178, 52), SYSTEM_ACCENT)
	continue_button = _button(self, "Continuar", &"ui_accept", Vector2(480, 278), Vector2(178, 52), SYSTEM_ACCENT)
	sync()

func _exit_tree() -> void:
	if arena != null:
		Input.emulate_touch_from_mouse = previous_mouse_emulation

func _process(_delta: float) -> void:
	if arena != null:
		sync()

func just_pressed(action: StringName) -> bool:
	return bindings.has(action) and Input.is_action_just_pressed(bindings[action])

func strength(action: StringName) -> float:
	return Input.get_action_strength(bindings[action]) if bindings.has(action) else 0.0

func _add_player(fighter: Fighter, prefix: String, center: Vector2, attack_x: float, player_label := "") -> void:
	var group := Node2D.new()
	group.name = "PlayerOne" if prefix == "p1_" else "PlayerTwo"
	add_child(group)
	var tint: Color = fighter.accent

	var cross := Polygon2D.new()
	cross.position = center
	cross.color = Color("#151222e8")
	cross.polygon = PackedVector2Array([
		Vector2(-26, -74), Vector2(26, -74), Vector2(26, -25), Vector2(81, -25),
		Vector2(81, 25), Vector2(26, 25), Vector2(26, 74), Vector2(-26, 74),
		Vector2(-26, 25), Vector2(-81, 25), Vector2(-81, -25), Vector2(-26, -25),
	])
	group.add_child(cross)
	_direction(group, "←", "", prefix + "left", center + Vector2(-55, 0), tint)
	_direction(group, "→", "", prefix + "right", center + Vector2(55, 0), tint)
	_direction(group, "↑", "Salto", prefix + "jump", center + Vector2(0, -51), tint)
	_direction(group, "↓", "Guardia", prefix + "guard", center + Vector2(0, 51), tint)
	_attack_button(group, fighter, "Puño 1", prefix, &"punch", Vector2(attack_x, 423))
	_attack_button(group, fighter, "Puño 2", prefix, &"rear_punch", Vector2(attack_x + 79, 423))
	_attack_button(group, fighter, "Patada 1", prefix, &"kick", Vector2(attack_x, 491))
	_attack_button(group, fighter, "Patada 2", prefix, &"rear_kick", Vector2(attack_x + 79, 491))
	if fighter.ability != null:
		combat_buttons.append(_button(group, "Especial", prefix + "special", Vector2(attack_x + 158, 491), ATTACK_SIZE, tint.lightened(0.22)))
	if not player_label.is_empty():
		_add_player_label(group, player_label, center + Vector2(-81, -70), tint)

func _attack_button(group: Node2D, fighter: Fighter, label: String, prefix: String, attack: StringName, center: Vector2) -> void:
	if fighter.combat.has_attack(attack):
		combat_buttons.append(_button(group, label, prefix + String(attack), center, ATTACK_SIZE, fighter.accent))

func _direction(group: Node2D, glyph: String, hint: String, input_action: String, center: Vector2, tint: Color) -> void:
	var button := _button(group, glyph, input_action, center, DIRECTION_SIZE, tint)
	button.hint = hint
	button.hit_target.passby_press = true
	combat_buttons.append(button)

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
	var fighting := not arena.paused and arena.phase == Arena.Phase.FIGHT
	var finished := arena.phase == Arena.Phase.MATCH_END
	var story_won := finished and arena.story_run != null and arena.first_wins == Arena.ROUNDS_TO_WIN
	for button in combat_buttons:
		button.set_interactive(fighting)
	pause_button.visible = not finished
	pause_button.set_caption("Reanudar" if arena.paused else "Pausa")
	restart_button.visible = arena.paused or (finished and not story_won)
	restart_button.set_caption("Reintentar" if finished and arena.story_run != null else "Reiniciar")
	continue_button.visible = story_won
