# What the game remembers about one party member between battles.
# The fixed numbers (base stats, skills) stay in the CharacterData file;
# this only holds what changes while playing.
class_name PartyMemberState
extends RefCounted

var id: StringName
var level: int = 1
var experience: int = 0
# -1 means "full HP": the real number is filled in from the character data.
var current_hp: int = -1


func _init(member_id: StringName = &"") -> void:
	id = member_id


func to_dict() -> Dictionary:
	return {
		"id": String(id),
		"level": level,
		"experience": experience,
		"current_hp": current_hp,
	}


static func from_dict(data: Dictionary) -> PartyMemberState:
	var member := PartyMemberState.new(StringName(data.get("id", "")))
	# JSON stores every number as a decimal (1.0): turn them back into ints.
	member.level = int(data.get("level", 1))
	member.experience = int(data.get("experience", 0))
	member.current_hp = int(data.get("current_hp", -1))
	return member
