# A whole conversation: a list of lines played one after the other.
#
# It can depend on the story: `required_flag` must be set and
# `blocked_by_flag` must NOT be set for this dialogue to be available.
# At the end it can set `flag_on_finish`, so the next talk can be different.
class_name DialogueData
extends Resource

@export var id: StringName = &""
@export var lines: Array[DialogueLine] = []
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


# From a list (for example everything a villager can say), the first
# dialogue whose conditions hold. Put the most specific ones first.
static func pick(dialogues: Array[DialogueData], state: GameState) -> DialogueData:
	for dialogue in dialogues:
		if dialogue != null and dialogue.is_available(state):
			return dialogue
	return null
