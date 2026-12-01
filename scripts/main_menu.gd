extends Control

const Arena := preload("res://scripts/arena.gd")
const Roster := preload("res://scripts/roster.gd")
const TouchControls := preload("res://scripts/touch_controls.gd")

@onready var story_button: Button = $Modes/StoryButton

func _ready() -> void:
	story_button.pressed.connect(_open_selection.bind(Arena.Mode.STORY))
	$Modes/CpuButton.pressed.connect(_open_selection.bind(Arena.Mode.CPU))
	$Modes/LocalButton.pressed.connect(_open_selection.bind(Arena.Mode.LOCAL))
	$NavigationHint.visible = not TouchControls.has_touchscreen()
	story_button.grab_focus()

func _open_selection(mode: Arena.Mode) -> void:
	Roster.open_selection(get_tree(), mode)
