# Tests for SaveSystem. They use their own folder, never the real saves.
extends GutTest

const TEST_FOLDER := "user://test_saves"

var saves: SaveSystem


func before_each() -> void:
	saves = SaveSystem.new(TEST_FOLDER)
	for slot in [1, 2, 3]:
		saves.delete_save(slot)


func after_all() -> void:
	for slot in [1, 2, 3]:
		saves.delete_save(slot)


func _sample_state() -> GameState:
	var state := GameState.new()
	state.add_member(&"nemo")
	state.add_member(&"lin")
	state.set_flag(&"lin_trial_done")
	state.location = &"wind_sanctuary"
	return state


func test_empty_slot() -> void:
	assert_false(saves.has_save(1))
	assert_null(saves.load_game(1))


func test_save_then_load() -> void:
	assert_true(saves.save_game(_sample_state(), 1))
	assert_true(saves.has_save(1))
	var loaded := saves.load_game(1)
	assert_not_null(loaded)
	assert_eq(loaded.active_ids, [&"nemo", &"lin"] as Array[StringName])
	assert_true(loaded.get_flag(&"lin_trial_done"))
	assert_eq(loaded.location, &"wind_sanctuary")


func test_slots_are_independent() -> void:
	saves.save_game(_sample_state(), 1)
	var other := GameState.new()
	other.location = &"village"
	saves.save_game(other, 2)
	assert_eq(saves.load_game(1).location, &"wind_sanctuary")
	assert_eq(saves.load_game(2).location, &"village")


func test_summary_of_a_slot() -> void:
	assert_eq(saves.read_summary(2), {}, "An empty slot has no summary.")
	saves.save_game(_sample_state(), 2)
	var summary := saves.read_summary(2)
	assert_eq(summary.location, _sample_state().location)
	assert_true(summary.has("leader_level"))


func test_delete_save() -> void:
	saves.save_game(_sample_state(), 1)
	saves.delete_save(1)
	assert_false(saves.has_save(1))


func test_damaged_file_is_refused() -> void:
	DirAccess.make_dir_recursive_absolute(TEST_FOLDER)
	var file := FileAccess.open(saves.slot_path(3), FileAccess.WRITE)
	file.store_string("this is not json {")
	file.close()
	assert_null(saves.load_game(3))
	assert_push_error("not a valid save file")


func test_save_from_a_newer_game_is_refused() -> void:
	DirAccess.make_dir_recursive_absolute(TEST_FOLDER)
	var file := FileAccess.open(saves.slot_path(3), FileAccess.WRITE)
	file.store_string(JSON.stringify({"save_version": GameState.SAVE_VERSION + 1}))
	file.close()
	assert_null(saves.load_game(3))
	assert_push_error("newer version")


func test_game_autoload_starts_a_new_game() -> void:
	assert_not_null(Game.state)
	assert_true(Game.state.has_member(&"nemo"))
