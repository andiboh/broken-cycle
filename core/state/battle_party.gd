# BattleParty: the bridge between the playthrough (GameState) and a battle.
#
#   before the battle: who fights, and with how many HP
#   after a win:       write the HP back, so wounds carry over
#
# Plain logic with static functions: no nodes, easy to test.
class_name BattleParty
extends RefCounted


# A battle file with an EMPTY party means "the current team": the members in
# GameState.active_ids fight. A battle file with a party (a story fight with
# a fixed line-up, or the test battle) is used as it is.
static func prepare(base: BattleSetup, state: GameState, database: GameDatabase) -> BattleSetup:
	if not base.party.is_empty():
		return base
	var setup := BattleSetup.new()
	setup.enemies = base.enemies.duplicate()
	setup.is_scripted_defeat = base.is_scripted_defeat
	setup.survivor_ids = base.survivor_ids.duplicate()
	for id in state.active_ids:
		var data := database.get_character(id)
		if data != null:
			setup.party.append(data)
	return setup


# Party members start the battle with the HP they had left.
static func apply_hp(battle: Battle, state: GameState) -> void:
	for combatant in battle.combatants:
		if combatant.team != Combatant.Team.PARTY:
			continue
		var member := state.find_member(combatant.data_id)
		if member != null and member.current_hp >= 0:
			combatant.hp = clampi(member.current_hp, 1, combatant.stats.max_hp)


# After a win: remember each member's HP.
# Rule (decided with Andrea, 10 Dec 2026): a member knocked out (0 HP)
# gets back up with 1 HP after a won battle.
static func store_hp(battle: Battle, state: GameState) -> void:
	for combatant in battle.combatants:
		if combatant.team != Combatant.Team.PARTY:
			continue
		var member := state.find_member(combatant.data_id)
		if member == null:
			continue
		if combatant.hp >= combatant.stats.max_hp:
			member.current_hp = -1
		else:
			member.current_hp = maxi(combatant.hp, 1)
