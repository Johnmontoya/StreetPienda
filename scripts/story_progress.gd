extends RefCounted

const Roster := preload("res://scripts/roster.gd")
const SAVE_PATH := "user://story_progress.cfg"

static func chapter_count() -> int:
	return Roster.IDS.size() - 1

static func completed() -> int:
	var save := ConfigFile.new()
	var error := save.load(SAVE_PATH)
	if error != OK:
		if error != ERR_FILE_NOT_FOUND:
			push_warning("No se pudo leer el progreso de Historia: %s" % error_string(error))
		return 0
	var value = save.get_value("story", "completed", 0)
	return clampi(value, 0, chapter_count()) if value is int else 0

static func is_unlocked(index: int, cleared: int) -> bool:
	return index >= 0 and index < Roster.IDS.size() and index < maxi(Roster.STARTERS, cleared + 1)

static func complete(chapter: int) -> Error:
	if chapter < 0 or chapter >= chapter_count():
		return ERR_INVALID_PARAMETER
	var cleared := completed()
	if chapter < cleared:
		return OK
	if chapter != cleared:
		return ERR_INVALID_PARAMETER
	var save := ConfigFile.new()
	save.set_value("story", "completed", chapter + 1)
	var temporary := "%s.%d.tmp" % [SAVE_PATH, OS.get_process_id()]
	var error := save.save(temporary)
	if error != OK:
		return error
	return DirAccess.rename_absolute(temporary, SAVE_PATH)
