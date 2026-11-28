extends Control

const Arena := preload("res://scripts/arena.gd")
const Roster := preload("res://scripts/roster.gd")
const StoryProgress := preload("res://scripts/story_progress.gd")
const ARENA_SCENE := preload("res://scenes/arena.tscn")

@export var story_player: PackedScene
@export var story_rival: PackedScene

var open_story_on_ready := false

@onready var modes: VBoxContainer = $Modes
@onready var story: VBoxContainer = $Story
@onready var story_button: Button = $Modes/StoryButton
@onready var fight_button: Button = $Story/FightButton
@onready var navigation_hint: Label = $NavigationHint

func _ready() -> void:
	story_button.pressed.connect(_show_story)
	$Modes/CpuButton.pressed.connect(_open_selection.bind(false))
	$Modes/LocalButton.pressed.connect(_open_selection.bind(true))
	fight_button.pressed.connect(_start_story)
	$Story/BackButton.pressed.connect(_show_modes)
	if open_story_on_ready:
		_show_story()
	else:
		_show_modes()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and story.visible:
		_show_modes()
		get_viewport().set_input_as_handled()

func _show_story() -> void:
	modes.hide()
	story.show()
	var chapter := StoryProgress.completed()
	fight_button.visible = chapter < StoryProgress.chapter_count()
	if chapter == StoryProgress.chapter_count():
		$Story/Chapter.text = "Historia completada"
		$Story/Premise.text = "Desbloqueaste a los %d luchadores." % Roster.IDS.size()
	elif chapter == 0:
		$Story/Chapter.text = "La primera noche"
		$Story/Premise.text = "Vence a Nico para abrir la ruta de la Calle Pienda."
	else:
		var rival: String = Roster.NAMES[chapter + 1]
		$Story/Chapter.text = "Capítulo %d · %s" % [chapter + 1, rival]
		$Story/Premise.text = "Vence a %s para que se una al plantel." % rival
	navigation_hint.text = "↑ ↓  Elegir     Enter  Confirmar     Esc  Volver"
	if fight_button.visible:
		fight_button.grab_focus()
	else:
		$Story/BackButton.grab_focus()

func _show_modes() -> void:
	story.hide()
	modes.show()
	navigation_hint.text = "↑ ↓  Elegir     Enter  Confirmar"
	story_button.grab_focus()

func _open_selection(local: bool) -> void:
	Roster.open_selection(get_tree(), local)

func _start_story() -> void:
	var chapter := StoryProgress.completed()
	if chapter >= StoryProgress.chapter_count():
		return
	var arena: Arena = ARENA_SCENE.instantiate()
	arena.mode = Arena.Mode.STORY
	arena.story_chapter = chapter
	arena.first_character = story_player
	arena.second_character = story_rival if chapter == 0 else Roster.scene(chapter + 1)
	var error := get_tree().change_scene_to_node(arena)
	if error != OK:
		arena.free()
		push_error("No se pudo abrir la arena: %s" % error_string(error))
