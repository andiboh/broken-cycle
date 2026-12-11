# GameSettings: choices that belong to the DEVICE, not to a playthrough.
#
# A save slot remembers a story (where you are, your level, your bag).
# Settings remember things about the person holding this phone or PC:
# for now, only whether they have already seen the touch controls hint.
# Starting a new game on the same phone must not show the hint again,
# while a new phone (a new player) must: that is why it lives here and
# not in GameState.
#
# Settings are a small text file in the player's user folder, written with
# Godot's ConfigFile ("INI" format: [section] then key=value lines):
#
#     [touch]
#     hint_seen=true
class_name GameSettings
extends RefCounted

const DEFAULT_PATH := "user://settings.cfg"

var path: String
# True once the player has used the touch joystick for the first time.
var touch_hint_seen: bool = false


# Tests pass their own path, so they never touch the real settings.
func _init(settings_path: String = DEFAULT_PATH) -> void:
	path = settings_path


# Reads the file. A missing or broken file simply keeps the defaults:
# settings are never worth a crash.
func load_file() -> void:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return
	touch_hint_seen = file.get_value("touch", "hint_seen", false)


# Returns true if the file was written.
func save_file() -> bool:
	var file := ConfigFile.new()
	file.set_value("touch", "hint_seen", touch_hint_seen)
	var error := file.save(path)
	if error != OK:
		push_error("GameSettings: cannot write %s (%s)." % [path, error_string(error)])
		return false
	return true


func delete_file() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
