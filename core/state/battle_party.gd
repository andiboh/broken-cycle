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
	setup.enemy_damage_growth = base.enemy_damage_growth
	setup.rewards = base.rewards
	setup.tips = base.tips.duplicate()
	for member in state.members:
		var data := database.get_character(member.id)
		if data == null:
			continue
		# Stats for the member's level, equipment and skill tree.
		var sheet := Progression.current_character(data, member, database)
		sheet.offered_fragments = member.offered_fragments
		# "???" until the story gives the name (see CharacterData.name_key_for).
		sheet.name_key = data.name_key_for(state)
		# A member walking alone (shrine trial) fights alone: nobody else
		# in the field, nobody on the bench.
		if state.solo_member_id != &"":
			if member.id == state.solo_member_id:
				setup.party.append(sheet)
			continue
		# Who is not in the active team waits on the bench (Swap command).
		if state.active_ids.has(member.id):
			setup.party.append(sheet)
		else:
			setup.bench.append(sheet)
	# The fighters in the order of the active team, not of arrival.
	setup.party.sort_custom(func(a: CharacterData, b: CharacterData) -> bool:
		return state.active_ids.find(a.id) < state.active_ids.find(b.id))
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
		var share := Progression.fighter_share() if fighters.has(member.id) else Progression.bench_share()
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


# After a win: Scales from every enemy, plus the special rewards of the
# battle (bosses): items, more Scales, transformation fragments.
# Only a real VICTORY pays: a scripted defeat gives nothing (decided with
# Andrea, 11 Dec 2026).
#
# Returns what was found, for the results screen:
#     {"scales": 40, "items": [&"potion", &"lin_wind_blade_rare"],
#      "lost_items": [], "fragments": 1}
# "lost_items" lists items that didn't fit (already 99 in the bag).
static func award_loot(battle: Battle, state: GameState, database: GameDatabase) -> Dictionary:
	var loot := {"scales": 0, "items": [] as Array[StringName], "lost_items": [] as Array[StringName], "fragments": 0, "pure_fragments": 0}
	if battle.result != Battle.Result.VICTORY:
		return loot
	for combatant in battle.combatants:
		if combatant.team != Combatant.Team.ENEMY:
			continue
		var enemy := database.get_enemy(combatant.data_id)
		if enemy != null:
			loot.scales += enemy.scales
	var rewards := battle.setup.rewards
	if rewards != null:
		loot.scales += rewards.scales
		loot.fragments = rewards.transformation_fragments
		loot.pure_fragments = rewards.pure_fragments
		for item in rewards.items:
			if item == null:
				continue
			if state.inventory.add(item.id) == 1:
				loot.items.append(item.id)
			else:
				loot.lost_items.append(item.id)
	state.inventory.add_scales(loot.scales)
	state.transformation_fragments += loot.fragments
	state.pure_fragments += loot.pure_fragments
	return loot


# After a battle that was not lost: the items used are gone from the real
# bag too. (After a defeat nothing changes, so Retry starts with the same
# potions as the first try.)
static func store_used_items(battle: Battle, state: GameState) -> void:
	for item_id in battle.used_items:
		state.inventory.remove(item_id)


# Party members start the battle with the HP they had left.
# (Bench members too: they come in with their own wounds.)
static func apply_hp(battle: Battle, state: GameState) -> void:
	for combatant in battle.party_members():
		var member := state.find_member(combatant.data_id)
		if member != null and member.current_hp >= 0:
			combatant.hp = clampi(member.current_hp, 1, combatant.stats.max_hp)


# After a win: remember each member's HP.
# Rule (decided with Andrea, 10 Dec 2026): a member knocked out (0 HP)
# gets back up with 1 HP after a won battle.
static func store_hp(battle: Battle, state: GameState) -> void:
	for combatant in battle.party_members():
		var member := state.find_member(combatant.data_id)
		if member == null:
			continue
		if combatant.hp >= combatant.stats.max_hp:
			member.current_hp = -1
		else:
			member.current_hp = maxi(combatant.hp, 1)


# After a battle that was not lost: remember each member's transformation
# bar, so it carries over to the next battle (decided with Andrea, 12 Dec
# 2026). After a defeat nothing changes, like the HP.
static func store_transformation(battle: Battle, state: GameState) -> void:
	for combatant in battle.party_members():
		var member := state.find_member(combatant.data_id)
		if member != null:
			member.transformation_charge = combatant.transformation_charge
