# ItemUse: using a consumable OUTSIDE battle, from the pause menu.
#
# In battle a potion goes through Battle.use_item (it costs the turn).
# On the map there are no turns: the potion simply heals the member and
# leaves the bag.
#
#     if ItemUse.check(state, &"lin", potion, database) == ItemUse.Check.OK:
#         var healed := ItemUse.use(state, &"lin", potion, database)  # -> 50
#
# Plain logic with static functions, like EquipmentRules: easy to test.
class_name ItemUse
extends RefCounted

# Why an item can or cannot be used. The menu turns these into messages.
enum Check { OK, NOT_USABLE, NOT_IN_BAG, UNKNOWN_MEMBER, HP_FULL }


static func check(state: GameState, member_id: StringName, item: ItemData, database: GameDatabase) -> Check:
	# Only consumables that do something on the map. For now that means
	# healing: a future "repellent" will be added here.
	if not item is ConsumableData or (item as ConsumableData).heal_hp <= 0:
		return Check.NOT_USABLE
	if not state.inventory.has(item.id):
		return Check.NOT_IN_BAG
	var member := state.find_member(member_id)
	if member == null:
		return Check.UNKNOWN_MEMBER
	if Progression.current_hp(member, database) >= Progression.max_hp(member, database):
		return Check.HP_FULL
	return Check.OK


# Uses the item on a member. Returns the HP really healed (0 = refused,
# nothing changed).
static func use(state: GameState, member_id: StringName, item: ItemData, database: GameDatabase) -> int:
	if check(state, member_id, item, database) != Check.OK:
		return 0
	var member := state.find_member(member_id)
	var max_hp := Progression.max_hp(member, database)
	var before := Progression.current_hp(member, database)
	var after := mini(before + (item as ConsumableData).heal_hp, max_hp)
	# Back to full: store -1 ("full"), the same way battles do. So if the
	# member levels up later, "full" still means full.
	member.current_hp = -1 if after >= max_hp else after
	state.inventory.remove(item.id)
	return after - before
