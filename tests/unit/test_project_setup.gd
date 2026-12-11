# Smoke test: proves that the test framework (GUT) is installed and running.
# If this file fails, the problem is the setup, not the game logic.
extends GutTest


func test_gut_runs() -> void:
	assert_true(true, "GUT is installed and can run tests.")


func test_main_folders_exist() -> void:
	# The project structure is part of the architecture: logic, data and
	# presentation live in separate folders. Losing one is a real mistake.
	for folder in ["res://core", "res://data", "res://presentation", "res://assets", "res://tests"]:
		assert_true(DirAccess.dir_exists_absolute(folder), "Missing folder: %s" % folder)


# Code reads game actions, never keys: keyboard, controller and touch all
# feed the same actions (the game is also played on phones and tablets).
func test_game_actions_exist() -> void:
	for action in [&"move_left", &"move_right", &"move_up", &"move_down", &"interact", &"menu", &"cancel"]:
		assert_true(InputMap.has_action(action), "Missing action %s" % action)
		assert_gt(InputMap.action_get_events(action).size(), 0)
