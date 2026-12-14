# Tests for cutscenes: steps in order, flag steps, play-once scenes.
# Here the test itself plays the part of the presentation: it calls
# step_finished() as if each walk or wait had ended.
extends GutTest

var state: GameState
var runner: CutsceneRunner


func before_each() -> void:
	state = GameState.new()
	runner = CutsceneRunner.new(state)


func _wait(seconds: float) -> WaitStep:
	var step := WaitStep.new()
	step.seconds = seconds
	return step


func _flag(flag: StringName) -> SetFlagStep:
	var step := SetFlagStep.new()
	step.flag = flag
	return step


func _cutscene(steps: Array[CutsceneStep]) -> CutsceneData:
	var cutscene := CutsceneData.new()
	cutscene.steps = steps
	return cutscene


func test_steps_start_one_at_a_time() -> void:
	var first := _wait(1.0)
	var second := _wait(2.0)
	watch_signals(runner)
	assert_true(runner.start(_cutscene([first, second])))
	assert_eq(runner.current_step(), first)
	assert_signal_emit_count(runner, "step_started", 1, "The second waits for the first.")
	runner.step_finished()
	assert_eq(runner.current_step(), second)
	runner.step_finished()
	assert_false(runner.is_running())
	assert_signal_emit_count(runner, "cutscene_finished", 1)


func test_flag_steps_happen_by_themselves() -> void:
	var cutscene := _cutscene([_flag(&"bram_joined"), _wait(1.0)])
	watch_signals(runner)
	runner.start(cutscene)
	assert_true(state.has_flag(&"bram_joined"))
	assert_true(runner.current_step() is WaitStep)
	assert_signal_emit_count(runner, "step_started", 1, "No step_started for a flag.")


func test_a_scene_of_only_flags_ends_at_once() -> void:
	runner.start(_cutscene([_flag(&"a"), _flag(&"b")]))
	assert_false(runner.is_running())
	assert_true(state.has_flag(&"a") and state.has_flag(&"b"))


func test_play_once_scene() -> void:
	var cutscene := _cutscene([_wait(1.0)])
	cutscene.blocked_by_flag = &"seen_intro"
	cutscene.flag_on_finish = &"seen_intro"
	assert_true(runner.start(cutscene))
	runner.step_finished()
	assert_true(state.has_flag(&"seen_intro"))
	assert_false(runner.start(cutscene), "It already played.")


func test_cannot_start_twice_or_start_an_empty_scene() -> void:
	assert_false(runner.start(null))
	assert_false(runner.start(_cutscene([])))
	runner.start(_cutscene([_wait(1.0)]))
	assert_false(runner.start(_cutscene([_wait(1.0)])))


func test_step_finished_without_a_scene_does_nothing() -> void:
	watch_signals(runner)
	runner.step_finished()
	assert_signal_not_emitted(runner, "cutscene_finished")


func test_heal_steps_happen_by_themselves() -> void:
	state.add_member(&"nemo")
	state.find_member(&"nemo").current_hp = 5
	runner.start(_cutscene([HealPartyStep.new(), _wait(1.0)]))
	assert_eq(state.find_member(&"nemo").current_hp, -1)
	assert_true(runner.current_step() is WaitStep)


func test_resume_goes_on_from_the_given_step() -> void:
	var cutscene := _cutscene([_wait(1.0), _wait(2.0), _wait(3.0)])
	cutscene.blocked_by_flag = &"seen"
	state.set_flag(&"seen")  # conditions are not checked again on resume
	assert_true(runner.resume(cutscene, 2))
	assert_eq(runner.step_index, 2)
	assert_eq((runner.current_step() as WaitStep).seconds, 3.0)


# --- Steps that depend on the story (PR 20) ---------------------------------

func test_a_step_with_only_if_flag_is_skipped_without_the_flag() -> void:
	var conditional := _wait(1.0)
	conditional.only_if_flag = &"lin_saw_the_beast"
	var last := _wait(2.0)
	runner.start(_cutscene([conditional, last]))
	assert_eq(runner.current_step(), last, "The conditional step was skipped.")


func test_a_step_with_only_if_flag_plays_with_the_flag() -> void:
	state.set_flag(&"lin_saw_the_beast")
	var conditional := _wait(1.0)
	conditional.only_if_flag = &"lin_saw_the_beast"
	runner.start(_cutscene([conditional, _wait(2.0)]))
	assert_eq(runner.current_step(), conditional)


func test_a_step_with_skip_if_flag_is_skipped_with_the_flag() -> void:
	state.set_flag(&"bram_is_hurt")
	var skipped := _flag(&"bram_runs")
	skipped.skip_if_flag = &"bram_is_hurt"
	runner.start(_cutscene([skipped]))
	assert_false(state.has_flag(&"bram_runs"), "A story step is skipped too.")
	assert_false(runner.is_running(), "Nothing left: the scene ends.")


func test_conditions_are_checked_when_the_step_comes() -> void:
	# A flag set by an earlier step of the SAME scene already counts.
	var conditional := _wait(1.0)
	conditional.only_if_flag = &"door_open"
	runner.start(_cutscene([_flag(&"door_open"), conditional]))
	assert_eq(runner.current_step(), conditional)


func test_join_party_step_adds_a_companion() -> void:
	var join := JoinPartyStep.new()
	join.member_id = &"bram"
	watch_signals(runner)
	runner.start(_cutscene([join, _wait(1.0)]))
	assert_true(state.has_member(&"bram"))
	assert_true(state.active_ids.has(&"bram"), "There is room: Bram fights.")
	assert_signal_emit_count(runner, "step_started", 1, "Only the wait needs the screen.")


func test_give_item_step_fills_the_bag() -> void:
	var gift := GiveItemStep.new()
	gift.item_id = &"potion"
	gift.amount = 2
	gift.scales = 30
	runner.start(_cutscene([gift]))
	assert_eq(state.inventory.count(&"potion"), 2)
	assert_eq(state.inventory.scales, 30)


func test_give_item_step_with_only_scales() -> void:
	var gift := GiveItemStep.new()
	gift.scales = 10
	runner.start(_cutscene([gift]))
	assert_true(state.inventory.item_ids().is_empty())
	assert_eq(state.inventory.scales, 10)


func test_screen_steps_wait_for_the_presentation() -> void:
	var camera := CameraStep.new()
	var fade := FadeStep.new()
	var face := FaceStep.new()
	var show := ShowActorStep.new()
	runner.start(_cutscene([camera, fade, face, show]))
	for step in [camera, fade, face, show]:
		assert_eq(runner.current_step(), step)
		runner.step_finished()
	assert_false(runner.is_running())
