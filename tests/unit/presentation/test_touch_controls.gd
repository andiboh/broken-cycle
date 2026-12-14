# The touch controls press the SAME Input Map actions as keyboard and
# controller. These tests "touch" the screen with fake touch events and
# check the actions, never Nemo directly.
extends GutTest

const TouchControlsFile := preload("res://presentation/touch/touch_controls.tscn")
const FieldSceneFile := preload("res://presentation/exploration/test_field.tscn")

var controls: TouchControls
var _saved_settings: GameSettings


func before_each() -> void:
	_saved_settings = Game.settings
	Game.settings = GameSettings.new("user://test_settings.cfg")
	controls = TouchControlsFile.instantiate()
	add_child_autofree(controls)


func after_each() -> void:
	for action in VirtualStick.ACTIONS:
		Input.action_release(action)
	Input.action_release(&"interact")
	Input.action_release(&"menu")
	Input.flush_buffered_events()
	Game.settings.delete_file()
	Game.settings = _saved_settings


func test_thumb_on_the_left_and_pushed_right_walks_right() -> void:
	_touch(0, Vector2(100, 250), true)
	_drag(0, Vector2(100 + controls.joystick.radius, 250))
	assert_almost_eq(Input.get_action_strength(&"move_right"), 1.0, 0.001)
	assert_eq(Input.get_action_strength(&"move_left"), 0.0)
	var walk := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	assert_gt(walk.x, 0.9, "FieldPlayer reads this exact vector.")


func test_lifting_the_thumb_stops_walking() -> void:
	_touch(0, Vector2(100, 250), true)
	_drag(0, Vector2(100, 250 - controls.joystick.radius))
	assert_gt(Input.get_action_strength(&"move_up"), 0.9)
	_touch(0, Vector2(100, 250 - controls.joystick.radius), false)
	assert_eq(Input.get_action_strength(&"move_up"), 0.0)
	assert_false(controls.joystick.is_held())


func test_a_touch_on_the_right_half_is_not_the_joystick() -> void:
	_touch(0, Vector2(450, 200), true)
	assert_false(controls.joystick.is_held())


func test_a_second_finger_does_not_steal_the_joystick() -> void:
	_touch(0, Vector2(100, 250), true)
	_touch(1, Vector2(200, 100), true)
	_drag(1, Vector2(250, 100))
	assert_eq(Input.get_action_strength(&"move_right"), 0.0, "Finger 1 is ignored.")


func test_interact_button_presses_the_interact_action() -> void:
	_touch(1, controls.interact_button.position, true)
	Input.flush_buffered_events()
	assert_true(Input.is_action_pressed(&"interact"))
	_touch(1, controls.interact_button.position, false)
	Input.flush_buffered_events()
	assert_false(Input.is_action_pressed(&"interact"))


func test_menu_button_presses_the_menu_action() -> void:
	_touch(0, controls.menu_button.position, true)
	Input.flush_buffered_events()
	assert_true(Input.is_action_pressed(&"menu"))


func test_buttons_are_on_the_right_and_big_enough_for_a_thumb() -> void:
	for button in [controls.interact_button, controls.menu_button]:
		assert_gt(button.position.x, 320.0)
		assert_gte(button.radius * 2.0, 44.0)


func test_switched_off_controls_ignore_touches_and_let_go() -> void:
	_touch(0, Vector2(100, 250), true)
	_drag(0, Vector2(140, 250))
	controls.set_active(false)
	assert_eq(Input.get_action_strength(&"move_right"), 0.0, "Let go at once.")
	assert_false(controls.visible)
	_touch(1, Vector2(100, 250), true)
	assert_false(controls.joystick.is_held())


func test_hint_shows_until_the_joystick_is_used_once() -> void:
	assert_true(controls.is_hint_visible())
	_touch(0, Vector2(100, 250), true)
	_drag(0, Vector2(130, 250))
	assert_false(controls.is_hint_visible())
	assert_true(Game.settings.touch_hint_seen)


func test_hint_is_not_shown_again_once_seen() -> void:
	Game.settings.touch_hint_seen = true
	var again: TouchControls = TouchControlsFile.instantiate()
	add_child_autofree(again)
	assert_false(again.is_hint_visible())


# --- On a map ---------------------------------------------------------------

func test_map_hides_the_controls_while_the_menu_is_open() -> void:
	var saved_state := Game.state
	var saved_saves := Game.saves
	Game.state = GameState.from_new_game(load(Game.NEW_GAME_PATH))
	# The test map's opening scene would stop the player: already seen.
	Game.state.set_flag(&"seen_test_awakening")
	Game.saves = SaveSystem.new("user://test_saves")
	var field: Node2D = FieldSceneFile.instantiate()
	add_child_autofree(field)
	field.add_touch_controls()
	field._process(0.0)
	assert_true(field.touch_controls.is_active())
	field.open_pause_menu()
	field._process(0.0)
	assert_false(field.touch_controls.is_active())
	field.get_node("%PauseMenu").close()
	field._process(0.0)
	assert_true(field.touch_controls.is_active())
	Game.saves.delete_save(Game.AUTOSAVE_SLOT)
	Game.saves = saved_saves
	Game.state = saved_state


func _touch(index: int, at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = pressed
	_send(event)


func _drag(index: int, to: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = to
	_send(event)


# Every touch node sees the event, as with a real finger.
func _send(event: InputEvent) -> void:
	controls.joystick._input(event)
	controls.interact_button._input(event)
	controls.menu_button._input(event)
