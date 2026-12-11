# Device settings: a small file, separate from the save slots.
extends GutTest

const TEST_PATH := "user://test_settings.cfg"

var settings: GameSettings


func before_each() -> void:
	settings = GameSettings.new(TEST_PATH)
	settings.delete_file()


func after_each() -> void:
	settings.delete_file()


func test_new_settings_have_not_seen_the_hint() -> void:
	assert_false(settings.touch_hint_seen)


func test_a_missing_file_keeps_the_defaults() -> void:
	settings.load_file()
	assert_false(settings.touch_hint_seen)


func test_hint_seen_survives_a_restart() -> void:
	settings.touch_hint_seen = true
	assert_true(settings.save_file())
	var after_restart := GameSettings.new(TEST_PATH)
	after_restart.load_file()
	assert_true(after_restart.touch_hint_seen)


func test_game_remembers_the_hint_once_seen() -> void:
	var saved_settings: GameSettings = Game.settings
	Game.settings = settings
	Game.mark_touch_hint_seen()
	assert_true(Game.settings.touch_hint_seen)
	assert_true(FileAccess.file_exists(TEST_PATH), "Written to the settings file.")
	Game.settings = saved_settings
