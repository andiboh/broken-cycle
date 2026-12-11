# BattleParty: the bridge between the playthrough (GameState) and a battle.
#
#   before the battle: who fights, at which level, with how many HP
#   after a win:       experience for everyone, and the HP written back
#                      so wounds carry over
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
			# Stats for the member's level and skill tree, not level 1.
			setup.party.append(Progression.current_character(data, state.find_member(id)))
	return setup


# After a win: experience for the whole party.
# Rule (decided with Andrea, 11 Dec 2026): the enemies' experience goes
# 100% to everyone who took part in the battle, knocked out members too,
# and 75% to the members on the bench.
#
# Returns one entry per member, for the results screen:
#     {"id": &"lin", "experience": 10, "levels_gained": 1, "level": 3}
static func award_experience(battle: Battle, state: GameState, database: GameDatabase) -> Array[Dictionary]:
	var total := experience_reward(battle, database)
	var fighters: Array[StringName] = []
	for combatant in battle.combatants:
		if combatant.team == Combatant.Team.PARTY:
			fighters.append(combatant.data_id)

	var report: Array[Dictionary] = []
	for member in state.members:
		var share := Progression.FIGHTER_SHARE if fighters.has(member.id) else Progression.BENCH_SHARE
		var amount := int(total * share)
		var levels := Progression.add_experience(member, amount)
		report.append({"id": member.id, "experience": amount, "levels_gained": levels, "level": member.level})
	return report


# The experience of all the enemies in the battle, added up.
static func experience_reward(battle: Battle, database: GameDatabase) -> int:
	var total := 0
	for combatant in battle.combatants:
		if combatant.team != Combatant.Team.ENEMY:
			continue
		var enemy := database.get_enemy(combatant.data_id)
		if enemy != null:
			total += enemy.experience
	return total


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
