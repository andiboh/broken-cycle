# What the game remembers about one party member between battles.
# The fixed numbers (base stats, growth, skill tree) stay in the
# CharacterData file; this only holds what changes while playing.
class_name PartyMemberState
extends RefCounted

var id: StringName
var level: int = 1
# Experience collected towards the NEXT level (it starts again from 0
# at every level up). See Progression.add_experience.
var experience: int = 0
# -1 means "full HP": the real number is filled in from the character data.
var current_hp: int = -1
# Ids of the skill tree nodes bought with skill points. The points
# themselves are not stored: they are always "level - 1" minus the cost
# of these nodes, so they can never get out of sync.
var unlocked_nodes: Array[StringName] = []
# Trials passed in the character's own shrine (= transformation level).
# Some Soul nodes need it. Shrines don't exist yet: it stays 0 for now.
var shrine_level: int = 0


func _init(member_id: StringName = &"") -> void:
	id = member_id


func to_dict() -> Dictionary:
	var node_list: Array = []
	for node_id in unlocked_nodes:
		node_list.append(String(node_id))
	return {
		"id": String(id),
		"level": level,
		"experience": experience,
		"current_hp": current_hp,
		"unlocked_nodes": node_list,
		"shrine_level": shrine_level,
	}


static func from_dict(data: Dictionary) -> PartyMemberState:
	var member := PartyMemberState.new(StringName(data.get("id", "")))
	# JSON stores every number as a decimal (1.0): turn them back into ints.
	member.level = int(data.get("level", 1))
	member.experience = int(data.get("experience", 0))
	member.current_hp = int(data.get("current_hp", -1))
	for node_id in data.get("unlocked_nodes", []):
		member.unlocked_nodes.append(StringName(node_id))
	member.shrine_level = int(data.get("shrine_level", 0))
	return member
