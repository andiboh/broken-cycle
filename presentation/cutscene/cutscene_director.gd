# CutsceneDirector: does on screen the steps that a CutsceneRunner (logic)
# asks for, then tells the runner when each step is over.
#
#   MoveStep     -> slides a character with a Tween
#   WaitStep     -> waits with a timer
#   DialogueStep -> opens the dialogue and waits until it is closed
#   BattleStep   -> asks Game to start the battle; the map is left, and the
#                   cutscene goes on when the map is rebuilt after the fight
#
# Characters are found by their `actor_id` among the children of
# `actors_root` (the map), so the data never needs node paths.
class_name CutsceneDirector
extends Node

var runner: CutsceneRunner
var dialogue_runner: DialogueRunner
var actors_root: Node

var _waiting_for_dialogue: bool = false


func setup(cutscene_runner: CutsceneRunner, dialogues: DialogueRunner, root: Node) -> void:
	runner = cutscene_runner
	dialogue_runner = dialogues
	actors_root = root
	runner.step_started.connect(_on_step_started)
	dialogue_runner.dialogue_finished.connect(_on_dialogue_finished)


func find_actor(actor_id: StringName) -> Node2D:
	for node in actors_root.get_children():
		if node is Node2D and node.get("actor_id") == actor_id:
			return node
	return null


func _on_step_started(step: CutsceneStep) -> void:
	if step is MoveStep:
		_move(step)
	elif step is WaitStep:
		get_tree().create_timer(step.seconds).timeout.connect(_step_done)
	elif step is BattleStep:
		# No step_finished() here: the runner is left with this map, and the
		# map resumes the cutscene from the NEXT step after the battle.
		Game.start_battle(step.battle, runner.cutscene, runner.step_index)
	elif step is DialogueStep:
		_waiting_for_dialogue = true
		if not dialogue_runner.start(step.dialogue):
			push_warning("CutsceneDirector: could not start the dialogue, skipping it.")
			_waiting_for_dialogue = false
			_step_done.call_deferred()
	else:
		push_warning("CutsceneDirector: unknown step %s, skipping it." % step)
		_step_done.call_deferred()


func _move(step: MoveStep) -> void:
	var actor := find_actor(step.actor_id)
	if actor == null:
		push_warning("CutsceneDirector: no actor '%s' on this map." % step.actor_id)
		_step_done.call_deferred()
		return
	# Time = distance / speed, so a longer walk takes longer.
	var seconds := step.offset.length() / maxf(step.speed, 1.0)
	var tween := create_tween()
	tween.tween_property(actor, "position", actor.position + step.offset, seconds)
	if step.run_in_parallel:
		_step_done.call_deferred()
	else:
		tween.finished.connect(_step_done)


func _on_dialogue_finished(_dialogue: DialogueData) -> void:
	if _waiting_for_dialogue:
		_waiting_for_dialogue = false
		_step_done()


func _step_done() -> void:
	runner.step_finished()
