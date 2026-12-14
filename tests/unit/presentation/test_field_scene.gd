# Smoke test for the walkable test map: it loads, puts the player in the
# right spot, and counts steps the way the encounter system expects.
# The real Game autoload is used, so its state is saved and put back.
extends GutTest

const FieldSceneFile := preload("res://presentation/exploration/test_field.tscn")

var _saved_state: GameState


var _saved_saves: SaveSystem


func before_each() -> void:
	_saved_state = Game.state
	Game.state = GameState.new()
	# The test map plays an opening scene when it opens: here it was
	# already seen, so the player can walk at once. The tests of that
	# scene remove this flag.
	Game.state.set_flag(&"seen_test_awakening")
	# Autosaves go to a test folder, never to the player's real saves.
	_saved_saves = Game.saves
	Game.saves = SaveSystem.new("user://test_saves")
	Game.saves.delete_save(Game.AUTOSAVE_SLOT)


func after_each() -> void:
	Game.state = _saved_state
	Game.clear_paused_cutscene()
	Game.saves.delete_save(Game.AUTOSAVE_SLOT)
	Game.saves = _saved_saves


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


# --- Cutscenes --------------------------------------------------------------

const TestScene := preload("res://data/cutscenes/test_traveler_runs_up.tres")


func test_the_test_scene_plays_once_and_puts_everything_back() -> void:
	var field := _open_field()
	var traveler: FieldNpc = field.get_node("Traveler")
	var start := traveler.position
	field.play_cutscene(TestScene)
	assert_true(field.cutscene_runner.is_running())
	assert_false(field.player.can_move, "No walking during a scene.")

	# Wait, walk... until the dialogue opens.
	await wait_until(func(): return field.dialogue_runner.is_running(), 5.0)
	assert_ne(traveler.position, start, "The traveler walked by himself.")
	while field.dialogue_runner.is_running():
		field.dialogue_runner.advance()
	assert_false(field.player.can_move, "The scene is not over after the dialogue.")

	await wait_until(func(): return not field.cutscene_runner.is_running(), 5.0)
	assert_true(field.player.can_move)
	assert_almost_eq(traveler.position, start, Vector2(0.01, 0.01))
	assert_true(Game.state.has_flag(&"seen_test_scene"))
	field.play_cutscene(TestScene)
	assert_false(field.cutscene_runner.is_running(), "It plays only once.")


func test_director_finds_actors_by_id() -> void:
	var field := _open_field()
	var director: CutsceneDirector = field.get_node("%CutsceneDirector")
	assert_eq(director.find_actor(&"nemo"), field.player)
	assert_eq(director.find_actor(&"traveler"), field.get_node("Traveler"))
	assert_null(director.find_actor(&"nobody"))


func test_a_missing_actor_is_skipped_not_stuck() -> void:
	var field := _open_field()
	var move := MoveStep.new()
	move.actor_id = &"nobody"
	move.offset = Vector2(16, 0)
	var scene := CutsceneData.new()
	var steps: Array[CutsceneStep] = [move]
	scene.steps = steps
	field.play_cutscene(scene)
	await wait_until(func(): return not field.cutscene_runner.is_running(), 1.0)
	assert_false(field.cutscene_runner.is_running())
	assert_true(field.player.can_move)


# --- Richer cutscenes (PR 20) -------------------------------------------------

func _scene(steps: Array[CutsceneStep]) -> CutsceneData:
	var scene := CutsceneData.new()
	scene.steps = steps
	return scene


func _director(field: Node2D) -> CutsceneDirector:
	return field.get_node("%CutsceneDirector")


func test_the_opening_scene_plays_by_itself_once() -> void:
	Game.state.flags.erase(&"seen_test_awakening")
	var field := _open_field()
	await wait_frames(2)
	assert_true(field.cutscene_runner.is_running(), "The map started its opening scene.")
	assert_eq(field.cutscene_runner.cutscene.id, &"test_awakening")
	assert_false(field.player.can_move)
	assert_true(_director(field).screen_fade.is_covering(), "It starts in the dark.")
	# Play it to the end: close each dialogue as it opens.
	await wait_until(func():
		if field.dialogue_runner.is_running():
			field.dialogue_runner.advance()
		return not field.cutscene_runner.is_running(), 15.0)
	assert_true(Game.state.has_flag(&"seen_test_awakening"))
	assert_true(field.player.can_move)
	assert_false(_director(field).is_camera_away(), "The camera follows the player again.")
	# Opening the map again: the scene does not come back.
	var again := _open_field()
	await wait_frames(2)
	assert_false(again.cutscene_runner.is_running())


func test_fade_to_black_and_back() -> void:
	var field := _open_field()
	var dark := FadeStep.new()
	dark.seconds = 0.1
	var light := FadeStep.new()
	light.to_black = false
	light.seconds = 0.1
	var wait := WaitStep.new()
	wait.seconds = 5.0
	field.play_cutscene(_scene([dark, light, wait]))
	await wait_until(func(): return field.cutscene_runner.current_step() == light, 2.0)
	assert_true(_director(field).screen_fade.is_covering())
	await wait_until(func(): return field.cutscene_runner.current_step() == wait, 2.0)
	assert_false(_director(field).screen_fade.is_covering())


func test_a_scene_left_in_the_dark_lights_up_at_the_end() -> void:
	var field := _open_field()
	var dark := FadeStep.new()
	dark.seconds = 0.0
	field.play_cutscene(_scene([dark]))
	await wait_until(func(): return not field.cutscene_runner.is_running(), 1.0)
	await wait_seconds(CutsceneDirector.TIDY_UP_SECONDS + 0.2)
	assert_false(_director(field).screen_fade.is_covering(), "Never walk in the dark.")


func test_camera_goes_to_an_actor_and_back() -> void:
	var field := _open_field()
	var director := _director(field)
	var camera: Camera2D = field.get_node("%Camera")
	var to_traveler := CameraStep.new()
	to_traveler.target_actor_id = &"traveler"
	to_traveler.seconds = 0.1
	var back := CameraStep.new()
	back.seconds = 0.1
	var wait := WaitStep.new()
	wait.seconds = 5.0
	field.play_cutscene(_scene([to_traveler, wait.duplicate(), back, wait]))
	await wait_until(func(): return field.cutscene_runner.step_index == 1, 2.0)
	assert_true(director.is_camera_away())
	var traveler: Node2D = field.get_node("Traveler")
	assert_almost_eq(camera.global_position, director._clamped_to_limits(traveler.global_position),
		Vector2(0.5, 0.5))
	field.cutscene_runner.step_finished()  # end the first wait
	await wait_until(func(): return field.cutscene_runner.step_index == 3, 2.0)
	assert_false(director.is_camera_away(), "Back on the player, as its child.")
	assert_false(camera.top_level)


func test_face_turns_a_character() -> void:
	var field := _open_field()
	var face := FaceStep.new()
	face.actor_id = &"traveler"
	face.direction = FaceStep.Direction.UP
	field.play_cutscene(_scene([face]))
	var sprite: WalkSprite = field.get_node("Traveler").get_node("%Sprite")
	assert_eq(sprite.facing, WalkSprite.Facing.UP)


func test_show_actor_hides_a_character_completely() -> void:
	var field := _open_field()
	var traveler: FieldNpc = field.get_node("Traveler")
	var hide := ShowActorStep.new()
	hide.actor_id = &"traveler"
	hide.visible = false
	field.play_cutscene(_scene([hide]))
	assert_false(traveler.visible)
	assert_false(traveler.is_present())
	assert_false(traveler.is_in_reach(field.player), "Nobody to talk to.")
	var show := ShowActorStep.new()
	show.actor_id = &"traveler"
	await wait_until(func(): return not field.cutscene_runner.is_running(), 1.0)
	field.play_cutscene(_scene([show]))
	assert_true(traveler.is_present())


func test_npcs_follow_their_story_flags_when_the_map_opens() -> void:
	var field := _open_field()
	var traveler: FieldNpc = field.get_node("Traveler")
	assert_true(traveler.is_present(), "No conditions: always there.")
	traveler.gone_if_flag = &"traveler_left"
	assert_true(traveler.should_be_present(Game.state))
	Game.state.set_flag(&"traveler_left")
	assert_false(traveler.should_be_present(Game.state))
	traveler.gone_if_flag = &""
	traveler.appears_if_flag = &"feast_attacked"
	Game.state.flags.erase(&"traveler_left")
	assert_false(traveler.should_be_present(Game.state))
	Game.state.set_flag(&"feast_attacked")
	assert_true(traveler.should_be_present(Game.state))


func test_join_party_in_a_scene() -> void:
	var field := _open_field()
	var join := JoinPartyStep.new()
	join.member_id = &"lin"
	field.play_cutscene(_scene([join]))
	assert_true(Game.state.has_member(&"lin"))


# --- Battles inside cutscenes and healing -----------------------------------

func test_after_the_battle_the_cutscene_goes_on() -> void:
	# As if the ambush had started its battle (step 1) and we won it.
	Game.paused_cutscene = load("res://data/cutscenes/test_ambush.tres")
	Game.paused_cutscene_step = 1
	var field := _open_field()
	assert_true(field.cutscene_runner.is_running())
	assert_eq(field.cutscene_runner.step_index, 2, "Goes on from the step after the battle.")
	assert_true(field.dialogue_runner.is_running())
	assert_false(field.player.can_move)
	assert_null(Game.paused_cutscene, "Picked up only once.")
	while field.dialogue_runner.is_running():
		field.dialogue_runner.advance()
	assert_true(Game.state.has_flag(&"seen_test_ambush"))
	assert_true(field.player.can_move)


func test_the_spring_heals_the_party() -> void:
	Game.state.add_member(&"nemo")
	Game.state.find_member(&"nemo").current_hp = 7
	var field := _open_field()
	field.play_cutscene(load("res://data/cutscenes/test_spring.tres"))
	assert_eq(Game.state.find_member(&"nemo").current_hp, -1)



# --- Automatic save -----------------------------------------------------------

func test_entering_a_new_place_writes_the_autosave() -> void:
	var field := _open_field()
	assert_true(Game.saves.has_save(Game.AUTOSAVE_SLOT))
	var saved := Game.saves.load_game(Game.AUTOSAVE_SLOT)
	assert_eq(saved.location, &"test_field")
	assert_eq(saved.field_position, field.player.position)


func test_coming_back_to_the_same_place_does_not_save_again() -> void:
	_open_field()
	var before := FileAccess.get_file_as_string(Game.saves.slot_path(Game.AUTOSAVE_SLOT))
	Game.state.set_flag(&"after_the_save")
	_open_field()  # same place, as when coming back from a battle
	var after := FileAccess.get_file_as_string(Game.saves.slot_path(Game.AUTOSAVE_SLOT))
	assert_eq(after, before)


# --- Retry only for story battles ---------------------------------------------

func test_retry_only_for_battles_started_by_a_cutscene() -> void:
	Game.pending_battle = load("res://data/battles/test_encounter.tres")
	assert_false(Game.can_retry(), "Random encounter: back to the last save.")
	Game.paused_cutscene = load("res://data/cutscenes/test_ambush.tres")
	assert_true(Game.can_retry(), "Story battle: Retry is offered.")
	Game.pending_battle = null


func test_menu_action_opens_the_pause_menu() -> void:
	var field := _open_field()
	field.open_pause_menu()
	assert_true(field.get_node("%PauseMenu").is_open())
	assert_false(field.player.can_move, "The player stands still while the menu is open.")
	field.get_node("%PauseMenu").close()
	assert_true(field.player.can_move)


func test_no_pause_menu_during_a_dialogue() -> void:
	var field := _open_field()
	field.talk_to(field.get_node("Traveler"))
	field.open_pause_menu()
	assert_false(field.get_node("%PauseMenu").is_open(), "No menu (and no saving) during a dialogue or a scene.")
