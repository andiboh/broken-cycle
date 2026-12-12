# The squad attack: when the squad bar is full, the three in the field
# strike together (decided with Andrea, 12 Dec 2026).
#
# Each trio of companions will have its own attack. A file with an EMPTY
# `members` list works for any trio: the demo has just that one.
class_name TeamAttackData
extends Resource

@export var id: StringName = &""
@export var name_key: String = ""
@export var description_key: String = ""
# The ids of the trio, in any order (for example [&"nemo", &"bram", &"lin"]).
# Empty = any trio.
@export var members: Array[StringName] = []
# How the attack hits. Every member in the field deals this skill's damage
# with their own stats, and the hits add up into one big blow.
@export var skill: SkillData


# True if this attack belongs exactly to this trio (or to any trio).
func fits(member_ids: Array[StringName]) -> bool:
	if members.is_empty():
		return true
	if members.size() != member_ids.size():
		return false
	for id in members:
		if not member_ids.has(id):
			return false
	return true
