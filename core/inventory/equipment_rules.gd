# EquipmentRules: putting equipment on and off, and what it adds to stats.
#
# Equipping moves the item OUT of the bag and onto the character;
# unequipping puts it back. So the same sword can never be in the bag and
# in Lin's hands at the same time.
#
# Plain logic with static functions, like SkillTreeRules.
class_name EquipmentRules
extends RefCounted

# Why an item can or cannot be equipped. The equipment menu will turn
# these into messages.
enum Check { OK, UNKNOWN_MEMBER, NOT_EQUIPMENT, NOT_IN_BAG, WRONG_CHARACTER }


static func check(state: GameState, member_id: StringName, item: ItemData) -> Check:
	if not state.has_member(member_id):
		return Check.UNKNOWN_MEMBER
	if not item is EquipmentData:
		return Check.NOT_EQUIPMENT
	if not state.inventory.has(item.id):
		return Check.NOT_IN_BAG
	if not (item as EquipmentData).can_be_worn_by(member_id):
		return Check.WRONG_CHARACTER
	return Check.OK


# Puts an item from the bag on a member. Whatever was in that slot goes
# back to the bag. Returns false (and changes nothing) if not allowed.
static func equip(state: GameState, member_id: StringName, item: ItemData) -> bool:
	if check(state, member_id, item) != Check.OK:
		return false
	var equipment := item as EquipmentData
	var member := state.find_member(member_id)
	state.inventory.remove(equipment.id)
	var old_id: StringName = member.equipment.get(equipment.slot, &"")
	if old_id != &"":
		state.inventory.add(old_id)
	member.equipment[equipment.slot] = equipment.id
	return true


# Takes off what a member wears in a slot and puts it back in the bag.
# Refused if the bag already holds 99 of that item (nothing is ever lost).
static func unequip(state: GameState, member_id: StringName, slot: EquipmentData.Slot) -> bool:
	var member := state.find_member(member_id)
	if member == null or not member.equipment.has(slot):
		return false
	var item_id: StringName = member.equipment[slot]
	if state.inventory.room_for(item_id) < 1:
		return false
	state.inventory.add(item_id)
	member.equipment.erase(slot)
	return true


# The EquipmentData a member wears, slot by slot (unknown ids are skipped).
static func worn_items(member: PartyMemberState, database: GameDatabase) -> Array[EquipmentData]:
	var worn: Array[EquipmentData] = []
	if member == null or database == null:
		return worn
	for slot in member.equipment:
		var item := database.get_item(member.equipment[slot]) as EquipmentData
		if item != null:
			worn.append(item)
	return worn


# Adds the flat stat bonuses of everything worn.
static func apply_flat_bonuses(worn: Array[EquipmentData], stats: Stats) -> void:
	for item in worn:
		for stat_name in EquipmentData.STAT_NAMES:
			stats.set(stat_name, stats.get(stat_name) + item.get(stat_name))


# Adds the percentage effects (STAT_PERCENT), rounded down. They come
# last, so "+3% speed" counts the whole speed, equipment included.
static func apply_percent_effects(worn: Array[EquipmentData], stats: Stats) -> void:
	var percents: Dictionary[StringName, int] = {}
	for item in worn:
		for effect in item.effects:
			if effect.kind == EquipmentEffect.Kind.STAT_PERCENT and effect.stat != &"":
				percents[effect.stat] = percents.get(effect.stat, 0) + effect.value
	for stat_name in percents:
		stats.set(stat_name, stats.get(stat_name) * (100 + percents[stat_name]) / 100)


# The names of every TAG effect of the worn equipment, once each
# (two pieces with the same tag don't count twice).
static func tag_effects(worn: Array[EquipmentData]) -> Array[StringName]:
	var tags: Array[StringName] = []
	for item in worn:
		for effect in item.effects:
			if effect.kind == EquipmentEffect.Kind.TAG and effect.tag != &"" and not tags.has(effect.tag):
				tags.append(effect.tag)
	return tags


# True if something worn has the named TAG effect. Future systems (the
# transformation, the corruption) will ask this.
static func has_effect(member: PartyMemberState, tag: StringName, database: GameDatabase) -> bool:
	for item in worn_items(member, database):
		for effect in item.effects:
			if effect.kind == EquipmentEffect.Kind.TAG and effect.tag == tag:
				return true
	return false
