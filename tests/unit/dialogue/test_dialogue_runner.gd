# Tests for dialogues: lines in order, story flags, choosing what to say.
extends GutTest

var state: GameState
var runner: DialogueRunner


func before_each() -> void:
	state = GameState.new()
	runner = DialogueRunner.new(state)


func _dialogue(line_count: int, flag_on_finish := &"") -> DialogueData:
	var dialogue := DialogueData.new()
	for i in line_count:
		var line := DialogueLine.new()
		line.text_key = "LINE_%d" % i
		dialogue.lines.append(line)
	dialogue.flag_on_finish = flag_on_finish
	return dialogue


func test_start_shows_the_first_line() -> void:
	watch_signals(runner)
	assert_true(runner.start(_dialogue(3)))
	assert_true(runner.is_running())
	assert_eq(runner.current_line().text_key, "LINE_0")
	assert_signal_emit_count(runner, "line_started", 1)


func test_advance_goes_through_every_line_then_ends() -> void:
	var dialogue := _dialogue(3)
	watch_signals(runner)
	runner.start(dialogue)
	runner.advance()
	assert_eq(runner.current_line().text_key, "LINE_1")
	runner.advance()
	assert_eq(runner.current_line().text_key, "LINE_2")
	runner.advance()
	assert_false(runner.is_running())
	assert_signal_emit_count(runner, "line_started", 3)
	assert_signal_emitted_with_parameters(runner, "dialogue_finished", [dialogue])


func test_finishing_sets_the_story_flag() -> void:
	runner.start(_dialogue(1, &"talked_to_traveler"))
	assert_false(state.has_flag(&"talked_to_traveler"), "Not before the end.")
	runner.advance()
	assert_true(state.has_flag(&"talked_to_traveler"))


func test_cannot_start_twice_or_start_an_empty_dialogue() -> void:
	assert_false(runner.start(_dialogue(0)))
	assert_false(runner.start(null))
	runner.start(_dialogue(2))
	assert_false(runner.start(_dialogue(2)), "One dialogue at a time.")


func test_advance_without_a_dialogue_does_nothing() -> void:
	watch_signals(runner)
	runner.advance()
	assert_signal_not_emitted(runner, "dialogue_finished")


func test_pick_follows_the_story_flags() -> void:
	var again := _dialogue(1)
	again.required_flag = &"talked_to_traveler"
	var first_time := _dialogue(1)
	first_time.blocked_by_flag = &"talked_to_traveler"
	var options: Array[DialogueData] = [again, first_time]

	assert_eq(DialogueData.pick(options, state), first_time)
	state.set_flag(&"talked_to_traveler")
	assert_eq(DialogueData.pick(options, state), again)


func test_pick_returns_null_when_nothing_fits() -> void:
	var locked := _dialogue(1)
	locked.required_flag = &"never_set"
	var options: Array[DialogueData] = [locked]
	assert_null(DialogueData.pick(options, state))
