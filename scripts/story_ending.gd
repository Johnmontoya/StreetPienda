extends Control

const Roster := preload("res://scripts/roster.gd")
const StoryProgress := preload("res://scripts/story_progress.gd")
const StoryRun := preload("res://scripts/story_run.gd")

var run: StoryRun
var video_finished := false
var reward_revealed := false

@onready var video: VideoStreamPlayer = $Video
@onready var results: Control = $Results
@onready var title: Label = $Results/Title
@onready var message: Label = $Results/Message
@onready var portrait: TextureRect = $Results/Portrait
@onready var retry_button: Button = $Results/Actions/Retry
@onready var menu_button: Button = $Results/Actions/Menu

func _ready() -> void:
	video.finished.connect(_on_video_finished)
	retry_button.pressed.connect(_retry)
	menu_button.pressed.connect(_menu)
	_start_video()

func _start_video() -> void:
	if run == null or run.wins != StoryRun.FIGHT_COUNT:
		_show_message("Epílogo", "Completa los diez combates de Historia para verlo.")
		return
	var path := "res://assets/story/%s.ogv" % Roster.IDS[run.player_index]
	var stream := load(path) as VideoStream if ResourceLoader.exists(path, "VideoStream") else null
	if stream == null:
		_show_message("No se pudo abrir el epílogo", "Vuelve a intentar la reproducción.", true)
		return
	results.hide()
	video.stream = stream
	video.show()
	video.play()

func _on_video_finished() -> void:
	video_finished = true
	_reveal_reward()

func _reveal_reward() -> void:
	if not video_finished or reward_revealed:
		return
	var reward := StoryProgress.unlock_random()
	if reward["error"] != OK:
		_show_message("No se guardó el desbloqueo", "Puedes volver a intentar guardarlo.", true)
		return
	reward_revealed = true
	var index: int = reward["fighter"]
	if index < 0:
		_show_message("Historia completada", "Ya tienes a todos los luchadores.")
		return
	portrait.texture = Roster.portrait(index)
	var original := Roster.MARA_COLOR if index % 2 == 0 else Roster.NICO_COLOR
	portrait.material = Roster.palette(original, Roster.COLORS[index])
	portrait.show()
	_show_message("¡Luchador desbloqueado!", "%s se une al plantel." % Roster.NAMES[index])

func _show_message(heading: String, detail: String, can_retry := false) -> void:
	video.hide()
	results.show()
	title.text = heading
	message.text = detail
	retry_button.visible = can_retry
	if can_retry:
		retry_button.grab_focus()
	else:
		menu_button.grab_focus()

func _retry() -> void:
	if video_finished:
		_reveal_reward()
	else:
		_start_video()

func _menu() -> void:
	var error := get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	if error != OK:
		push_error("No se pudo abrir el menú: %s" % error_string(error))
