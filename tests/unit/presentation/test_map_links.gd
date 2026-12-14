# Tests for the links between maps: exits, named arrival spots, scenes
# that end on another map, and the fade around each trip.
# The real Game autoload is used, with scene changes and autosaves sent to
# harmless places, and everything put back after each test.
extends GutTest

const FieldFile := preload("res://presentation/exploration/test_field.tscn")
const ClearingFile := preload("res://presentation/exploration/test_clearing.tscn")

var _saved_state: GameState
var _saved_saves: SaveSystem


func before_each() -> void:
	_saved_state = Game.state
	_saved_saves = Game.saves
	Game.state = GameState.new()
	# The test field's opening scene would stop the player: already seen.
	Game.state.set_flag(&"seen_test_awakening")
	Game.saves = SaveSystem.new("user://test_saves")
	Game.saves.delete_save(Game.AUTOSAVE_SLOT)
	Game.scene_changes_enabled = false
	Game.requested_scene = ""
	Game.clear_arrival()


func after_each() -> void:
	Game.scene_changes_enabled = true
	Game.requested_scene = ""
	Game.clear_arrival()
	Game.clear_paused_cutscene()
	Game.saves.delete_save(Game.AUTOSAVE_SLOT)
	Game.saves = _saved_saves
	Game.state = _saved_state


func _open(file: PackedScene) -> Node2D:
	var map: Node2D = file.instantiate()
	add_child_autofree(map)
	return map


func _exit(map: Node2D, exit_name: String) -> MapExit:
	return map.get_node(exit_name)


# --- Game.travel_to -------------------------------------------------------------

func test_travel_remembers_where_to_appear() -> void:
	Game.state.location = &"test_field"
	assert_true(Game.travel_to(&"test_clearing", &"from_field"))
	assert_eq(Game.arrival_entry, &"from_field")
	assert_true(Game.arrive_with_fade)
	assert_eq(Game.requested_scene, Game.LOCATION_SCENES[&"test_clearing"])


func test_travel_to_an_unknown_place_goes_nowhere() -> void:
	assert_false(Game.travel_to(&"nowhere", &"gate"))
	assert_push_error("no scene for location")
	assert_eq(Game.arrival_entry, &"", "Nothing is left half-set.")
	assert_eq(Game.requested_scene, "")


func test_new_game_and_load_forget_a_pending_arrival() -> void:
	Game.arrival_entry = &"from_field"
	Game.arrive_with_fade = true
	Game.start_new_game()
	assert_eq(Game.arrival_entry, &"")
	assert_false(Game.arrive_with_fade)


# --- Arriving -------------------------------------------------------------------

func test_arriving_puts_the_player_at_the_named_entry() -> void:
	Game.arrival_entry = &"from_field"
	var clearing := _open(ClearingFile)
	var entry: MapEntry = clearing.get_node("FromField")
	assert_eq(clearing.player.position, entry.position)
	var sprite: WalkSprite = clearing.player.get_node("%Sprite")
	assert_eq(sprite.facing, WalkSprite.Facing.RIGHT, "Looks the way the entry says.")
	assert_eq(Game.arrival_entry, &"", "Used once, then forgotten.")


func test_the_entry_wins_over_an_old_saved_spot() -> void:
	Game.state.field_position = Vector2(300, 300)
	Game.state.has_field_position = true
	Game.arrival_entry = &"by_the_spring"
	var field := _open(FieldFile)
	assert_eq(field.player.position, field.get_node("BySpring").position)


func test_an_unknown_entry_falls_back_to_the_spawn_point() -> void:
	Game.arrival_entry = &"no_such_entry"
	var field := _open(FieldFile)
	assert_eq(field.player.position, field.get_node("%Spawn").position)


func test_arriving_writes_the_autosave_at_the_entry() -> void:
	Game.state.location = &"test_field"
	Game.arrival_entry = &"from_field"
	var clearing := _open(ClearingFile)
	var saved := Game.saves.load_game(Game.AUTOSAVE_SLOT)
	assert_not_null(saved, "A new place: the automatic save is written.")
	assert_eq(saved.location, &"test_clearing")
	assert_eq(saved.field_position, clearing.player.position)


func test_arriving_through_an_exit_fades_in() -> void:
	Game.arrival_entry = &"from_field"
	Game.arrive_with_fade = true
	var clearing := _open(ClearingFile)
	var fade: ScreenFade = clearing.get_node("%CutsceneDirector").screen_fade
	assert_true(fade.is_covering(), "Starts dark...")
	await wait_seconds(clearing.EXIT_FADE_SECONDS + 0.2)
	assert_false(fade.is_covering(), "...and the picture comes back.")
	assert_false(Game.arrive_with_fade)


func test_a_new_game_opens_without_a_fade() -> void:
	var field := _open(FieldFile)
	assert_false(field.get_node("%CutsceneDirector").screen_fade.is_covering())


# --- Leaving through an exit ---------------------------------------------------------

func test_walking_into_an_exit_takes_you_to_the_other_map() -> void:
	var field := _open(FieldFile)
	field.exits_ready = true
	_exit(field, "ExitToClearing").player_entered.emit(_exit(field, "ExitToClearing"))
	assert_true(field.is_leaving)
	assert_false(field.player.can_move, "No walking while the screen goes dark.")
	await wait_until(func(): return Game.requested_scene != "", 2.0)
	assert_eq(Game.requested_scene, Game.LOCATION_SCENES[&"test_clearing"])
	assert_eq(Game.arrival_entry, &"from_field")


func test_exits_wait_a_moment_after_the_map_opens() -> void:
	var field := _open(FieldFile)
	assert_false(field.exits_ready, "Just opened: someone standing in an exit stays put.")
	_exit(field, "ExitToClearing").player_entered.emit(_exit(field, "ExitToClearing"))
	assert_false(field.is_leaving)
	await wait_seconds(field.EXIT_GRACE_SECONDS + 0.1)
	assert_true(field.exits_ready)


func test_a_closed_exit_does_nothing() -> void:
	var field := _open(FieldFile)
	field.exits_ready = true
	var exit := _exit(field, "ExitToClearing")
	exit.required_flag = &"feast_over"
	assert_false(exit.is_open(Game.state))
	exit.player_entered.emit(exit)
	assert_false(field.is_leaving)
	Game.state.set_flag(&"feast_over")
	assert_true(exit.is_open(Game.state))


func test_no_exit_during_a_dialogue() -> void:
	var field := _open(FieldFile)
	field.exits_ready = true
	field.talk_to(field.get_node("Traveler"))
	_exit(field, "ExitToClearing").player_entered.emit(_exit(field, "ExitToClearing"))
	assert_false(field.is_leaving)


func test_an_exit_to_a_missing_map_lets_you_walk_again() -> void:
	var field := _open(FieldFile)
	field.exits_ready = true
	var exit := _exit(field, "ExitToClearing")
	exit.target_location = &"nowhere"
	exit.player_entered.emit(exit)
	await wait_until(func(): return not field.is_leaving, 2.0)
	assert_push_error("no scene for location")
	assert_true(field.player.can_move, "Not stuck in the dark.")


# --- Scenes that end on another map --------------------------------------------------

func test_a_scene_can_end_on_another_map() -> void:
	Game.state.location = &"test_clearing"
	var clearing := _open(ClearingFile)
	clearing.play_cutscene(load("res://data/cutscenes/test_shortcut.tres"))
	await wait_until(func(): return clearing.dialogue_runner.is_running(), 2.0)
	while clearing.dialogue_runner.is_running():
		clearing.dialogue_runner.advance()
	await wait_until(func(): return Game.requested_scene != "", 3.0)
	assert_eq(Game.requested_scene, Game.LOCATION_SCENES[&"test_field"])
	assert_eq(Game.arrival_entry, &"by_the_spring")
	assert_false(clearing.cutscene_runner.is_running(), "The scene ended before the trip.")
	assert_false(clearing.player.can_move, "The map is about to change: nobody walks.")


func test_the_trip_happens_after_the_scene_flag_is_set() -> void:
	var clearing := _open(ClearingFile)
	var trip := GoToLocationStep.new()
	trip.location_id = &"test_field"
	trip.entry_id = &"by_the_spring"
	trip.fade_seconds = 0.0
	var scene := CutsceneData.new()
	var steps: Array[CutsceneStep] = [trip]
	scene.steps = steps
	scene.flag_on_finish = &"left_the_clearing"
	clearing.play_cutscene(scene)
	await wait_until(func(): return Game.requested_scene != "", 2.0)
	assert_true(Game.state.has_flag(&"left_the_clearing"))
