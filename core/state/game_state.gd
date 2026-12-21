# GameState: everything that makes one playthrough different from another.
#
# Who is in the party, who fights, which story events have happened (flags),
# where the player is, how long they have played. Saving the game means
# writing this object to a file; loading means reading it back.
#
# It is pure logic: no nodes, no graphics, fully testable.
class_name GameState
extends RefCounted

# Bump this when the save format changes, so old saves can be upgraded.
# Version 2 (PR 14): members also save unlocked skill tree nodes and shrine level.
# Version 3 (PR 15): bag, Scales, transformation fragments, worn equipment.
# Version 4 (PR 18): bestiary (weaknesses found) and Combo Book.
# Version 5 (PR 19): each member's transformation bar.
# Version 6 (PR 34): the member who walks alone in a shrine trial.
# Version 7 (PR 36): pure fragments in the bag, fragments offered by each member.
const SAVE_VERSION := 7
# How many party members fight at the same time.
const MAX_ACTIVE_MEMBERS := 3

signal flag_changed(flag: StringName, value: Variant)
signal party_changed

# Story flags: "met_bram" -> true, "village_attack_phase" -> 2...
var flags: Dictionary[StringName, Variant] = {}
# Every companion who has joined, in the order they joined.
var members: Array[PartyMemberState] = []
# The ids of the members who fight (at most MAX_ACTIVE_MEMBERS).
var active_ids: Array[StringName] = []
# Logical id of the current place, for example &"nameless_cave".
var location: StringName = &""
var play_time_seconds: float = 0.0
# Where the player stands on the current map, so returning from a battle
# (or loading a save) puts them back in the same spot.
var field_position: Vector2 = Vector2.ZERO
var has_field_position: bool = false
# Steps left before a repellent wears off (0 = no repellent active).
var repel_steps_left: int = 0
# The shared bag and the Scales (the money).
var inventory := Inventory.new()
# Transformation fragments in the party's bag, waiting to be offered to a
# dragon in a shrine (see FragmentRules). Normal ones come from story
# bosses, pure ones (the last step of the ladder) from secret bosses.
var transformation_fragments: int = 0
var pure_fragments: int = 0
# Weaknesses and resistances found by hitting enemies.
var bestiary := Bestiary.new()
# Secret combos already pulled off.
var combo_book := ComboBook.new()
# The member who is walking ALONE right now (a shrine trial: only the chosen
# one may enter), or empty when the party travels together. While it is
# set, that member leads on the map and fights alone (see BattleParty).
var solo_member_id: StringName = &""


# A fresh game, as described by a NewGameData file.
static func from_new_game(data: NewGameData) -> GameState:
	var state := GameState.new()
	for id in data.starting_party:
		state.add_member(id)
	state.location = data.starting_location
	state.inventory.add_scales(data.starting_scales)
	for item in data.starting_items:
		if item != null:
			state.inventory.add(item.id)
	return state


# --- Story flags ---------------------------------------------------------

func set_flag(flag: StringName, value: Variant = true) -> void:
	flags[flag] = value
	flag_changed.emit(flag, value)


func get_flag(flag: StringName, default: Variant = false) -> Variant:
	return flags.get(flag, default)


func has_flag(flag: StringName) -> bool:
	return flags.has(flag)


# --- Party ---------------------------------------------------------------

# Who the player walks around with on the map: Nemo, unless a member is
# walking alone in a shrine trial.
func field_leader() -> StringName:
	return solo_member_id if solo_member_id != &"" else &"nemo"


# Starts (a member id) or ends (empty) a stretch where one member is alone.
# Only a member of the party can walk alone.
func set_solo(member_id: StringName) -> bool:
	if member_id != &"" and not has_member(member_id):
		return false
	solo_member_id = member_id
	party_changed.emit()
	return true



func has_member(id: StringName) -> bool:
	return find_member(id) != null


func find_member(id: StringName) -> PartyMemberState:
	for member in members:
		if member.id == id:
			return member
	return null


# A companion joins. They also start fighting if there is room.
func add_member(id: StringName) -> void:
	if has_member(id):
		return
	members.append(PartyMemberState.new(id))
	if active_ids.size() < MAX_ACTIVE_MEMBERS:
		active_ids.append(id)
	party_changed.emit()


# Everyone back to full HP.
func heal_party() -> void:
	for member in members:
		member.current_hp = -1


# Chooses who fights. Returns false (and changes nothing) if the list is
# empty, too long, has duplicates or names someone not in the party.
func set_active(ids: Array[StringName]) -> bool:
	if ids.is_empty() or ids.size() > MAX_ACTIVE_MEMBERS:
		return false
	var seen: Array[StringName] = []
	for id in ids:
		if not has_member(id) or seen.has(id):
			return false
		seen.append(id)
	active_ids = ids.duplicate()
	party_changed.emit()
	return true


# The Squad menu: a member on the bench starts fighting (if there is
# room), a member who fights goes to the bench (unless they are the last
# one: someone must always fight). Returns false if nothing changed.
func toggle_active(id: StringName) -> bool:
	var ids := active_ids.duplicate()
	if ids.has(id):
		ids.erase(id)
	else:
		ids.append(id)
	# set_active checks every rule (not empty, at most 3, real members).
	return set_active(ids)


# --- Saving --------------------------------------------------------------

# A short description of this playthrough for the save and load screens:
#     {"location": &"test_field", "play_time_seconds": 725.0,
#      "leader_id": &"nemo", "leader_level": 3, "member_count": 3}
# The leader is the first member who fights.
func summary() -> Dictionary:
	var leader_id: StringName = active_ids[0] if not active_ids.is_empty() else &""
	var leader := find_member(leader_id)
	return {
		"location": location,
		"play_time_seconds": play_time_seconds,
		"leader_id": leader_id,
		"leader_level": leader.level if leader != null else 1,
		"member_count": members.size(),
	}


# Turns the state into plain data (text, numbers, lists) that JSON can store.
func to_dict() -> Dictionary:
	var member_list: Array = []
	for member in members:
		member_list.append(member.to_dict())
	var flag_dict := {}
	for flag in flags:
		flag_dict[String(flag)] = flags[flag]
	var active_list: Array = []
	for id in active_ids:
		active_list.append(String(id))
	return {
		"save_version": SAVE_VERSION,
		"flags": flag_dict,
		"members": member_list,
		"active_ids": active_list,
		"location": String(location),
		"play_time_seconds": play_time_seconds,
		"repel_steps_left": repel_steps_left,
		"inventory": inventory.to_dict(),
		"transformation_fragments": transformation_fragments,
		"pure_fragments": pure_fragments,
		"bestiary": bestiary.to_dict(),
		"combo_book": combo_book.to_list(),
		"solo_member_id": String(solo_member_id),
		"field_position": {"x": field_position.x, "y": field_position.y} if has_field_position else null,
	}


# Rebuilds a state from plain data. Missing fields get safe defaults,
# so a save written by an older version still loads.
static func from_dict(data: Dictionary) -> GameState:
	var state := GameState.new()
	var saved_flags: Dictionary = data.get("flags", {})
	for flag in saved_flags:
		state.flags[StringName(flag)] = saved_flags[flag]
	for member_data in data.get("members", []):
		state.members.append(PartyMemberState.from_dict(member_data))
	for id in data.get("active_ids", []):
		state.active_ids.append(StringName(id))
	state.location = StringName(data.get("location", ""))
	state.play_time_seconds = float(data.get("play_time_seconds", 0.0))
	state.repel_steps_left = int(data.get("repel_steps_left", 0))
	state.inventory = Inventory.from_dict(data.get("inventory", {}))
	state.transformation_fragments = int(data.get("transformation_fragments", 0))
	state.pure_fragments = int(data.get("pure_fragments", 0))
	state.bestiary = Bestiary.from_dict(data.get("bestiary", {}))
	state.combo_book = ComboBook.from_list(data.get("combo_book", []))
	state.solo_member_id = StringName(data.get("solo_member_id", ""))
	var position_data: Variant = data.get("field_position")
	if position_data is Dictionary:
		state.field_position = Vector2(float(position_data.get("x", 0.0)), float(position_data.get("y", 0.0)))
		state.has_field_position = true
	return state
