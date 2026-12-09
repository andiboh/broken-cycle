# Smoke test for the dialogue box: it opens on the first line, the first
# "go on" finishes the letters, the next one goes to the next line.
extends GutTest

const DialogueBoxFile := preload("res://presentation/dialogue/dialogue_box.tscn")

var box: DialogueBox
var runner: DialogueRunner


func before_each() -> void:
	box = DialogueBoxFile.instantiate()
	add_child_autofree(box)
	runner = DialogueRunner.new(GameState.new())
	box.attach(runner)


func _dialogue() -> DialogueData:
	var dialogue := DialogueData.new()
	for key in ["DLG_TEST_TRAVELER_HELLO_1", "DLG_TEST_TRAVELER_HELLO_2"]:
		var line := DialogueLine.new()
		line.speaker_key = "NPC_TRAVELER_NAME"
		line.text_key = key
		line.portrait_id = &"portrait_traveler"
		dialogue.lines.append(line)
	return dialogue


func test_closed_until_a_dialogue_starts() -> void:
	assert_false(box.is_open())
	runner.start(_dialogue())
	assert_true(box.is_open())
	assert_true(box.get_node("%NameLabel").visible)
	assert_not_null(box.get_node("%Portrait").texture)


func test_first_confirm_shows_the_whole_line() -> void:
	runner.start(_dialogue())
	assert_true(box.is_typing(), "Letters appear one by one.")
	box.confirm()
	assert_false(box.is_typing())
	assert_eq(runner.line_index, 0, "Still on the same line.")


func test_confirm_after_the_text_goes_on_and_closes_at_the_end() -> void:
	runner.start(_dialogue())
	box.confirm()  # whole first line
	box.confirm()  # second line
	assert_eq(runner.line_index, 1)
	box.confirm()  # whole second line
	box.confirm()  # end
	assert_false(runner.is_running())
	assert_false(box.is_open())
