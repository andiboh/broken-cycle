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
