extends Control

const Arena := preload("res://scripts/arena.gd")
const ARENA_SCENE := preload("res://scenes/arena.tscn")
const Roster := preload("res://scripts/roster.gd")
const StoryProgress := preload("res://scripts/story_progress.gd")
const StoryRun := preload("res://scripts/story_run.gd")
const TouchControls := preload("res://scripts/touch_controls.gd")
const MUTED := Color("#b1a4bf")

var mode := Arena.Mode.CPU
var picks := [-1, -1]
var active_slot := 0
var unlocked_ids := PackedStringArray()
var tiles: Array[Button] = []

@onready var grid: GridContainer = $Grid
@onready var slot_one: Button = $Slots/First
@onready var slot_two: Button = $Slots/Second
@onready var play_button: Button = $Play
@onready var status: Label = $Status

func _ready() -> void:
	$Hint.visible = not TouchControls.has_touchscreen()
	unlocked_ids = StoryProgress.unlocked_ids()
	match mode:
		Arena.Mode.STORY:
			$Mode.text = "HISTORIA"
			slot_two.hide()
			play_button.text = "Comenzar"
		Arena.Mode.LOCAL:
			$Mode.text = "MULTIJUGADOR"
		Arena.Mode.CPU:
			$Mode.text = "VS CPU"
	var available := 0
	for index in range(Roster.IDS.size()):
		var unlocked := StoryProgress.is_unlocked(index, unlocked_ids)
		available += int(unlocked)
		_add_tile(index, unlocked)
	$Count.text = "%d / %d disponibles" % [available, Roster.IDS.size()]
	slot_one.pressed.connect(_edit_slot.bind(0))
	slot_two.pressed.connect(_edit_slot.bind(1))
	play_button.pressed.connect(_start_match)
	$Back.pressed.connect(_back)
	_edit_slot(0)

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()

func _add_tile(index: int, unlocked: bool) -> void:
	var button := Button.new()
	button.name = Roster.IDS[index]
	button.custom_minimum_size = Vector2(103, 94)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.accessibility_name = Roster.NAMES[index]
	if not unlocked:
		button.accessibility_name += " (bloqueado)"
		button.tooltip_text = _unlock_hint(index)
	grid.add_child(button)
	tiles.append(button)

	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(stack)
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE)
	stack.offset_top = 5.0
	stack.offset_bottom = -4.0
	stack.add_theme_constant_override("separation", 0)

	var portrait := TextureRect.new()
	portrait.texture = Roster.portrait(index)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.custom_minimum_size.y = 62.0
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var original := Roster.MARA_COLOR if index % 2 == 0 else Roster.NICO_COLOR
	if index >= Roster.STARTERS or not unlocked:
		portrait.material = Roster.palette(original, Roster.COLORS[index], not unlocked)
	stack.add_child(portrait)

	var label := Label.new()
	label.text = Roster.NAMES[index] if unlocked else "%s  🔒" % Roster.NAMES[index]
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Roster.COLORS[index] if unlocked else MUTED)
	stack.add_child(label)
	button.pressed.connect(_pick.bind(index))

func _unlock_hint(index: int) -> String:
	return "%s puede desbloquearse al completar los diez combates de Historia." % Roster.NAMES[index]

func _edit_slot(slot: int) -> void:
	active_slot = slot
	_refresh_slots()
	tiles[maxi(picks[slot], 0)].grab_focus()

func _pick(index: int) -> void:
	if not StoryProgress.is_unlocked(index, unlocked_ids):
		status.text = _unlock_hint(index)
		return
	picks[active_slot] = index
	var other := 1 - active_slot
	if mode != Arena.Mode.STORY and picks[other] < 0:
		_edit_slot(other)
	else:
		_refresh_slots()
		status.text = "Primer combate contra Mara." if mode == Arena.Mode.STORY else "Todo listo. Puedes cambiar cualquiera de los dos."
		play_button.grab_focus()

func _refresh_slots() -> void:
	slot_one.text = "J1  ·  " + _slot_name(0)
	slot_two.text = ("J2" if mode == Arena.Mode.LOCAL else "CPU") + "  ·  " + _slot_name(1)
	slot_one.modulate = Color.WHITE if active_slot == 0 else MUTED
	slot_two.modulate = Color.WHITE if active_slot == 1 else MUTED
	play_button.disabled = picks[0] < 0 or (mode != Arena.Mode.STORY and picks[1] < 0)
	var current_slot := "J1" if active_slot == 0 else ("J2" if mode == Arena.Mode.LOCAL else "la CPU")
	status.text = "Elige con quién recorrerás Historia." if mode == Arena.Mode.STORY else "Elige un luchador para %s." % current_slot

func _slot_name(slot: int) -> String:
	return Roster.NAMES[picks[slot]] if picks[slot] >= 0 else "Elegir"

func _start_match() -> void:
	if not StoryProgress.is_unlocked(picks[0], unlocked_ids):
		return
	if mode == Arena.Mode.STORY:
		StoryRun.new(picks[0]).open_fight(get_tree())
		return
	if not StoryProgress.is_unlocked(picks[1], unlocked_ids):
		return
	var arena: Arena = ARENA_SCENE.instantiate()
	arena.mode = mode
	arena.first_character = Roster.scene(picks[0])
	arena.second_character = Roster.scene(picks[1])
	var error := get_tree().change_scene_to_node(arena)
	if error != OK:
		arena.free()
		push_error("No se pudo abrir la arena: %s" % error_string(error))

func _back() -> void:
	var error := get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	if error != OK:
		push_error("No se pudo abrir el menú: %s" % error_string(error))
