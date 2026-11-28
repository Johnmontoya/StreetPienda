extends RefCounted

const Roster := preload("res://scripts/roster.gd")
const SAVE_PATH := "user://story_progress.cfg"

static func unlocked_ids() -> PackedStringArray:
	var save := ConfigFile.new()
	var error := save.load(SAVE_PATH)
	if error != OK and error != ERR_FILE_NOT_FOUND:
		push_warning("No se pudo leer el progreso de Historia: %s" % error_string(error))
	return _read_unlocks(save)

static func is_unlocked(index: int, unlocked: PackedStringArray) -> bool:
	return index >= 0 and index < Roster.IDS.size() and Roster.IDS[index] in unlocked

static func _read_unlocks(save: ConfigFile) -> PackedStringArray:
	var unlocked := PackedStringArray(Roster.IDS.slice(0, Roster.STARTERS))
	var stored = save.get_value("story", "unlocked_ids", false)
	if stored is PackedStringArray:
		for id: String in stored:
			if id in Roster.IDS and id not in unlocked:
				unlocked.append(id)
	else:
		# Earlier saves recorded how many rivals in roster order had been beaten.
		var cleared = save.get_value("story", "completed", 0)
		if cleared is int:
			for index in range(Roster.STARTERS, clampi(cleared + 1, Roster.STARTERS, Roster.IDS.size())):
				unlocked.append(Roster.IDS[index])
	return unlocked

static func unlock_random() -> Dictionary:
	var save := ConfigFile.new()
	var read_error := save.load(SAVE_PATH)
	if read_error != OK and read_error != ERR_FILE_NOT_FOUND:
		return {"error": read_error, "fighter": -1}
	var unlocked := _read_unlocks(save)
	var locked: Array[int] = []
	for index in range(Roster.STARTERS, Roster.IDS.size()):
		if not is_unlocked(index, unlocked):
			locked.append(index)
	if locked.is_empty():
		return {"error": OK, "fighter": -1}

	var fighter: int = locked.pick_random()
	unlocked.append(Roster.IDS[fighter])
	save.set_value("story", "unlocked_ids", unlocked)
	var temporary := "%s.%d.tmp" % [SAVE_PATH, OS.get_process_id()]
	var error := save.save(temporary)
	if error == OK:
		error = DirAccess.rename_absolute(temporary, SAVE_PATH)
	return {"error": error, "fighter": fighter if error == OK else -1}
