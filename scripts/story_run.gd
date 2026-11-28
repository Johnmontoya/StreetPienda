extends RefCounted

const Roster := preload("res://scripts/roster.gd")
const StoryProgress := preload("res://scripts/story_progress.gd")
const FIGHT_COUNT := 10

var player_index: int
var opponents: Array[int] = [0]
var wins := 0

func _init(selected: int) -> void:
	player_index = selected
	var unlocked := StoryProgress.unlocked_ids()
	var locked: Array[int] = []
	var available: Array[int] = []
	for index in range(1, Roster.IDS.size()):
		if index == selected:
			continue
		if StoryProgress.is_unlocked(index, unlocked):
			available.append(index)
		else:
			locked.append(index)
	locked.shuffle()
	available.shuffle()
	locked.append_array(available)
	opponents.append_array(locked.slice(0, FIGHT_COUNT - 1))

func open_fight(tree: SceneTree) -> void:
	var arena = load("res://scenes/arena.tscn").instantiate()
	arena.prepare_story_fight(self)
	var error := tree.change_scene_to_node(arena)
	if error != OK:
		arena.free()
		push_error("No se pudo abrir el combate de Historia: %s" % error_string(error))

func open_ending(tree: SceneTree) -> void:
	var ending = load("res://scenes/story_ending.tscn").instantiate()
	ending.run = self
	var error := tree.change_scene_to_node(ending)
	if error != OK:
		ending.free()
		push_error("No se pudo abrir el epílogo: %s" % error_string(error))
