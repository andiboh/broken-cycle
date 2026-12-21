# CutsceneRunner: goes through the steps of a cutscene, one at a time.
#
# It decides only the ORDER of the steps and the story flags. Doing a step
# on screen (walking, waiting, showing a dialogue) is the job of the
# presentation: it listens to `step_started` and calls step_finished()
# when that step is over. Some steps only change the story state (a flag,
# healing, a companion who joins, a gift): they need no screen, so the
# runner does them itself and goes on.
# Steps whose story conditions don't hold (see CutsceneStep.should_run)
# are skipped.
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
		if step.should_run(_state) and not _run_story_step(step):
			# A step for the screen: wait for step_finished().
			step_started.emit(step)
			return
		step_index += 1
	_finish()


# Does the steps that only change the story state. Returns false if the
# step is not one of them (so the presentation must play it).
func _run_story_step(step: CutsceneStep) -> bool:
	if step is SetFlagStep:
		_state.set_flag(step.flag)
	elif step is HealPartyStep:
		_state.heal_party()
	elif step is JoinPartyStep:
		_state.add_member(step.member_id)
	elif step is OfferFragmentStep:
		if not FragmentRules.offer(_state, step.member_id):
			push_warning("CutsceneRunner: '%s' has no fragment to offer." % step.member_id)
	elif step is GiveItemStep:
		if step.item_id != &"":
			_state.inventory.add(step.item_id, step.amount)
		if step.scales > 0:
			_state.inventory.add_scales(step.scales)
	else:
		return false
	return true


func _finish() -> void:
	var finished := cutscene
	cutscene = null
	step_index = -1
	if finished.flag_on_finish != &"":
		_state.set_flag(finished.flag_on_finish)
	cutscene_finished.emit(finished)
