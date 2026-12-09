# CutsceneRunner: goes through the steps of a cutscene, one at a time.
#
# It decides only the ORDER of the steps and the story flags. Doing a step
# on screen (walking, waiting, showing a dialogue) is the job of the
# presentation: it listens to `step_started` and calls step_finished()
# when that step is over. Flag and heal steps need no screen, so the runner
# does them itself and goes on.
class_name CutsceneRunner
extends RefCounted

signal step_started(step: CutsceneStep)
signal cutscene_finished(cutscene: CutsceneData)

var cutscene: CutsceneData
var step_index: int = -1

var _state: GameState


func _init(game_state: GameState) -> void:
	_state = game_state


func is_running() -> bool:
	return cutscene != null


func current_step() -> CutsceneStep:
	if not is_running():
		return null
	return cutscene.steps[step_index]


# Returns false if another cutscene is running, or this one can't play now
# (empty, or its story conditions don't hold).
func start(new_cutscene: CutsceneData) -> bool:
	if is_running() or new_cutscene == null or new_cutscene.steps.is_empty():
		return false
	if not new_cutscene.is_available(_state):
		return false
	cutscene = new_cutscene
	step_index = -1
	_next_step()
	return true


# Picks a cutscene up again from a given step, without checking its story
# conditions (it had already started). Used after a battle inside a
# cutscene: the map is rebuilt, and the scene must go on where it was.
func resume(paused_cutscene: CutsceneData, from_step: int) -> bool:
	if is_running() or paused_cutscene == null:
		return false
	cutscene = paused_cutscene
	step_index = from_step - 1
	_next_step()
	return true


# The presentation calls this when the current step is done.
func step_finished() -> void:
	if is_running():
		_next_step()


func _next_step() -> void:
	step_index += 1
	while step_index < cutscene.steps.size():
		var step := cutscene.steps[step_index]
		if step is SetFlagStep:
			_state.set_flag(step.flag)
			step_index += 1
			continue
		if step is HealPartyStep:
			_state.heal_party()
			step_index += 1
			continue
		step_started.emit(step)
		return
	_finish()


func _finish() -> void:
	var finished := cutscene
	cutscene = null
	step_index = -1
	if finished.flag_on_finish != &"":
		_state.set_flag(finished.flag_on_finish)
	cutscene_finished.emit(finished)
