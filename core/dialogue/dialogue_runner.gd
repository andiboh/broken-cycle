# DialogueRunner: plays a dialogue one line at a time.
#
# It only knows the order of the lines and the story flags: showing the
# text (box, portrait, letters appearing) is the job of the presentation,
# which listens to the signals and calls advance() when the player asks.
class_name DialogueRunner
extends RefCounted

signal line_started(line: DialogueLine)
signal dialogue_finished(dialogue: DialogueData)

var dialogue: DialogueData
var line_index: int = -1

var _state: GameState


func _init(game_state: GameState) -> void:
	_state = game_state


func is_running() -> bool:
	return dialogue != null


func current_line() -> DialogueLine:
	if not is_running():
		return null
	return dialogue.lines[line_index]


# Returns false (and does nothing) if a dialogue is already running
# or the new one is empty.
func start(new_dialogue: DialogueData) -> bool:
	if is_running() or new_dialogue == null or new_dialogue.lines.is_empty():
		return false
	dialogue = new_dialogue
	line_index = 0
	line_started.emit(current_line())
	return true


# Goes to the next line, or ends the dialogue after the last one.
func advance() -> void:
	if not is_running():
		return
	line_index += 1
	if line_index < dialogue.lines.size():
		line_started.emit(current_line())
		return
	_finish()


func _finish() -> void:
	var finished := dialogue
	dialogue = null
	line_index = -1
	# The flag is set before the signal, so whoever listens already
	# sees the story moved on.
	if finished.flag_on_finish != &"":
		_state.set_flag(finished.flag_on_finish)
	dialogue_finished.emit(finished)
