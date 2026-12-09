# Base for data that depends on the story: dialogues, cutscenes...
#
# `required_flag` must be set and `blocked_by_flag` must NOT be set for the
# data to be available. At the end, `flag_on_finish` is set, so the story
# remembers it happened (for example: a scene that plays only once).
class_name StoryConditions
extends Resource

# Empty = no condition.
@export var required_flag: StringName = &""
@export var blocked_by_flag: StringName = &""
# Empty = sets nothing.
@export var flag_on_finish: StringName = &""


func is_available(state: GameState) -> bool:
	if required_flag != &"" and not state.has_flag(required_flag):
		return false
	if blocked_by_flag != &"" and state.has_flag(blocked_by_flag):
		return false
	return true
