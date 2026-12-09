# A whole conversation: a list of lines played one after the other.
#
# The story conditions (required_flag, blocked_by_flag, flag_on_finish)
# come from StoryConditions, shared with cutscenes.
class_name DialogueData
extends StoryConditions

@export var id: StringName = &""
@export var lines: Array[DialogueLine] = []


# From a list (for example everything a villager can say), the first
# dialogue whose conditions hold. Put the most specific ones first.
static func pick(dialogues: Array[DialogueData], state: GameState) -> DialogueData:
	for dialogue in dialogues:
		if dialogue != null and dialogue.is_available(state):
			return dialogue
	return null
