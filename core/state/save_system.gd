# SaveSystem: writes a GameState to a file and reads it back.
#
# Saves are JSON text files in the player's user folder (`user://saves/`).
# JSON is readable by a human, which makes saves easy to inspect and debug.
#
#     var saves := SaveSystem.new()
#     saves.save_game(state, 1)       # slot 1
#     var loaded := saves.load_game(1)
class_name SaveSystem
extends RefCounted

const DEFAULT_FOLDER := "user://saves"

var folder: String


# Tests pass their own folder, so they never touch real saves.
func _init(save_folder: String = DEFAULT_FOLDER) -> void:
	folder = save_folder


func slot_path(slot: int) -> String:
	return folder.path_join("slot_%d.json" % slot)


func has_save(slot: int) -> bool:
	return FileAccess.file_exists(slot_path(slot))


# Returns true if the file was written.
func save_game(state: GameState, slot: int) -> bool:
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open(slot_path(slot), FileAccess.WRITE)
	if file == null:
		push_error("SaveSystem: cannot write %s (%s)." % [slot_path(slot), error_string(FileAccess.get_open_error())])
		return false
	file.store_string(JSON.stringify(state.to_dict(), "\t"))
	return true


# Returns the loaded state, or null if the slot is empty or the file is damaged.
func load_game(slot: int) -> GameState:
	if not has_save(slot):
		return null
	var text := FileAccess.get_file_as_string(slot_path(slot))
	# A JSON object (instead of JSON.parse_string) reports a broken file
	# quietly through its return value, so we can handle it ourselves.
	var json := JSON.new()
	var data: Variant = json.data if json.parse(text) == OK else null
	if not data is Dictionary:
		push_error("SaveSystem: %s is not a valid save file." % slot_path(slot))
		return null
	if int(data.get("save_version", 0)) > GameState.SAVE_VERSION:
		push_error("SaveSystem: %s comes from a newer version of the game." % slot_path(slot))
		return null
	return GameState.from_dict(data)


# What the save and load screens show for one slot (see GameState.summary).
# An empty or damaged slot gives an empty Dictionary.
func read_summary(slot: int) -> Dictionary:
	var loaded := load_game(slot)
	return loaded.summary() if loaded != null else {}


func delete_save(slot: int) -> void:
	if has_save(slot):
		DirAccess.remove_absolute(slot_path(slot))
