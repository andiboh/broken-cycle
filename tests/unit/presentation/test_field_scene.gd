# Smoke test for the walkable test map: it loads, puts the player in the
# right spot, and counts steps the way the encounter system expects.
# The real Game autoload is used, so its state is saved and put back.
extends GutTest

const FieldSceneFile := preload("res://presentation/exploration/test_field.tscn")

var _saved_state: GameState


func before_each() -> void:
	_saved_state = Game.state
	Game.state = GameState.new()


func after_each() -> void:
	Game.state = _saved_state


func _open_field() -> Node2D:
	var field: Node2D = FieldSceneFile.instantiate()
	add_child_autofree(field)
	return field


func test_new_visit_starts_at_the_spawn_point() -> void:
	var field := _open_field()
	assert_eq(field.player.position, field.get_node("%Spawn").position)
	assert_eq(Game.state.location, &"test_field")


func test_coming_back_uses_the_saved_position() -> void:
	Game.state.field_position = Vector2(200, 150)
	Game.state.has_field_position = true
	var field := _open_field()
	assert_eq(field.player.position, Vector2(200, 150))


func test_camera_stays_inside_the_map() -> void:
	var field := _open_field()
	var camera: Camera2D = field.get_node("%Camera")
	assert_eq(camera.limit_left, 0)
	assert_eq(camera.limit_top, 0)
	assert_gt(camera.limit_right, 640, "The test map is wider than the screen.")
	assert_gt(camera.limit_bottom, 360, "The test map is taller than the screen.")


func test_a_step_is_one_tile_of_distance() -> void:
	var field := _open_field()
	watch_signals(field.player)
	field.player._count_steps(FieldPlayer.STEP_LENGTH * 2.5)
	assert_signal_emit_count(field.player, "stepped", 2)
	# The leftover half step is kept for later.
	field.player._count_steps(FieldPlayer.STEP_LENGTH * 0.5)
	assert_signal_emit_count(field.player, "stepped", 3)


func test_each_step_saves_the_position() -> void:
	# A repellent makes sure this step can't start a battle (and change scene).
	Game.state.repel_steps_left = 99
	var field := _open_field()
	field.player.position = Vector2(64, 96)
	field.player.stepped.emit()
	assert_true(Game.state.has_field_position)
	assert_eq(Game.state.field_position, Vector2(64, 96))
	assert_eq(Game.state.repel_steps_left, 98)


# --- Talking ----------------------------------------------------------------

func test_talking_stops_the_player_and_sets_the_flag() -> void:
	var field := _open_field()
	var traveler: FieldNpc = field.get_node("Traveler")
	field.talk_to(traveler)
	assert_true(field.dialogue_runner.is_running())
	assert_false(field.player.can_move, "No walking while talking.")
	while field.dialogue_runner.is_running():
		field.dialogue_runner.advance()
	assert_true(field.player.can_move)
	assert_true(Game.state.has_flag(&"talked_to_test_traveler"))


func test_second_talk_uses_the_other_dialogue() -> void:
	var field := _open_field()
	var traveler: FieldNpc = field.get_node("Traveler")
	assert_eq(traveler.get_dialogue(Game.state).id, &"test_traveler_hello")
	Game.state.set_flag(&"talked_to_test_traveler")
	assert_eq(traveler.get_dialogue(Game.state).id, &"test_traveler_again")
