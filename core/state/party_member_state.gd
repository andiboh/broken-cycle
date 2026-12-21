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
# 0 = the dragon form is still locked; the story sets it to 1 when the
# first trial is passed (in the demo: Lin). Some Soul nodes need it too.
var shrine_level: int = 0
# The transformation bar, KEPT from one battle to the next (decided with
# Andrea, 12 Dec 2026): 0..GameBalance.transformation_bar_max.
var transformation_charge: int = 0
# Fragments this member offered to their own dragon (see FragmentRules):
# the first gave birth to the form, the next ones make it last longer.
var offered_fragments: int = 0
# What the member wears: slot -> item id. An empty slot is simply missing.
# The items themselves are out of the bag while worn (see EquipmentRules).
var equipment: Dictionary[EquipmentData.Slot, StringName] = {}


func _init(member_id: StringName = &"") -> void:
	id = member_id


func to_dict() -> Dictionary:
	var node_list: Array = []
	for node_id in unlocked_nodes:
		node_list.append(String(node_id))
	# Slots are saved by NAME ("WEAPON"), not by number, so adding a slot
	# later can't shift the old ones.
	var equipment_dict := {}
	for slot in equipment:
		equipment_dict[EquipmentData.Slot.find_key(slot)] = String(equipment[slot])
	return {
		"id": String(id),
		"level": level,
		"experience": experience,
		"current_hp": current_hp,
		"unlocked_nodes": node_list,
		"shrine_level": shrine_level,
		"transformation_charge": transformation_charge,
		"offered_fragments": offered_fragments,
		"equipment": equipment_dict,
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
	member.transformation_charge = int(data.get("transformation_charge", 0))
	member.offered_fragments = int(data.get("offered_fragments", 0))
	var saved_equipment: Dictionary = data.get("equipment", {})
	for slot_name in saved_equipment:
		if EquipmentData.Slot.has(slot_name):
			member.equipment[EquipmentData.Slot[slot_name]] = StringName(saved_equipment[slot_name])
	return member
