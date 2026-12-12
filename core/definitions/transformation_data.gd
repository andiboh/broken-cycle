# A character's dragon form, in the style of The Legend of Dragoon.
#
# One file per character (data/transformations/). It lists what the form
# can do at each shrine level. The battle reads the level the character
# has reached; the rules of the bar and the duration are in Battle and
# BattleRules, the numbers in the balance file.
class_name TransformationData
extends Resource

@export var id: StringName = &""
# Name of the form, shown in the log and in the banner ("Wind Form").
@export var name_key: String = ""
# levels[0] = shrine level 1, levels[1] = shrine level 2...
@export var levels: Array[TransformationLevel] = []


# The level reached with `shrine_level` trials. Above the last level
# written in the file, the last one is used. Null = still locked (0).
func level_for(shrine_level: int) -> TransformationLevel:
	if shrine_level <= 0 or levels.is_empty():
		return null
	return levels[mini(shrine_level, levels.size()) - 1]
