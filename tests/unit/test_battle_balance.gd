# The balance file (data/balance/battle_balance.tres): it loads, its
# numbers make sense, and every technique of the Combo branch has a cost.
extends GutTest

var balance: BattleBalance


func before_all() -> void:
	balance = load(BattleBalance.DEFAULT_PATH)


func test_the_balance_file_loads() -> void:
	assert_not_null(balance)


func test_decided_rules_hold() -> void:
	# Numbers decided with Andrea on 12 Dec 2026. If they change in the
	# file on purpose, change them here too.
	assert_gt(balance.weakness_damage_multiplier, 1.0, "A weakness hurts more.")
	assert_lt(balance.resistance_damage_multiplier, 1.0, "A resistance hurts less.")
	assert_gt(balance.weakness_guard_multiplier, 1.0)
	assert_lt(balance.defend_damage_multiplier, 1.0)
	assert_gt(balance.defend_heal_percent_improved, balance.defend_heal_percent)
	assert_gt(balance.max_combo_points, 0)
	assert_eq(balance.combo_points_gained.get(&"basic_attack", 0), 1)


func test_every_combo_technique_has_a_cost() -> void:
	var db := GameDatabase.load_from()
	for character in db.characters.values():
		if character.skill_tree == null:
			continue
		for node in character.skill_tree.nodes_in_branch(SkillTreeNode.Branch.COMBO):
			if node.unlocks_skill != null:
				assert_gt(balance.combo_cost(node.unlocks_skill), 0,
					"%s (Combo branch) needs a cost in the balance file." % node.unlocks_skill.id)


func test_no_technique_costs_more_than_the_maximum() -> void:
	for skill_id in balance.combo_costs:
		assert_lte(balance.combo_costs[skill_id], balance.max_combo_points, String(skill_id))


func test_secret_sequences_fit_in_the_battle_memory() -> void:
	var db := GameDatabase.load_from()
	for character in db.characters.values():
		for sequence in character.combo_sequences:
			assert_between(sequence.steps.size(), 2, Battle.SEQUENCE_MEMORY, String(sequence.id))
			for step in sequence.steps:
				assert_not_null(step, String(sequence.id))
