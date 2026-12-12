# A secret combo: techniques used in a precise order, on CONSECUTIVE turns
# of the same character. When the last one lands, it becomes a powered-up
# finisher with a special name (decided with Andrea, 12 Dec 2026).
#
# The first time the player pulls it off, it is written in the Combo Book
# (pause menu > Skills), so it can be read again later.
#
# Example (Lin, placeholder): Double Strike -> Attack -> Air Slash.
class_name ComboSequence
extends Resource

@export var id: StringName = &""
# Name of the finisher, shown on screen and in the Combo Book.
@export var name_key: String = ""
@export var description_key: String = ""
# The skills, in order. The last one is the one that gets powered up.
@export var steps: Array[SkillData] = []


# True if the most recent skills (oldest first) END with these steps.
func matches(recent_skill_ids: Array[StringName]) -> bool:
	if steps.is_empty() or recent_skill_ids.size() < steps.size():
		return false
	var offset := recent_skill_ids.size() - steps.size()
	for i in steps.size():
		if steps[i] == null or recent_skill_ids[offset + i] != steps[i].id:
			return false
	return true
