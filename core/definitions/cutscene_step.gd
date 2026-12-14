# One step of a cutscene. This base class does nothing by itself: the real
# steps (MoveStep, WaitStep, DialogueStep, SetFlagStep...) extend it.
# In the Inspector, when you add a step to a cutscene, you pick which kind.
#
# Every step can also depend on the story, like a small "if":
#   only_if_flag = &"lin_saw_the_beast"   -> played only if that flag is set
#   skip_if_flag = &"bram_is_hurt"        -> skipped if that flag is set
# This lets one cutscene change a little with the player's choices, without
# turning the cutscene data into a programming language.
class_name CutsceneStep
extends Resource

# Empty = no condition.
@export var only_if_flag: StringName = &""
@export var skip_if_flag: StringName = &""


func should_run(state: GameState) -> bool:
	if only_if_flag != &"" and not state.has_flag(only_if_flag):
		return false
	if skip_if_flag != &"" and state.has_flag(skip_if_flag):
		return false
	return true
