# The balance file (data/balance/game_balance.tres): it loads, its
# numbers make sense, and every technique of the Combo branch has a cost.
extends GutTest

var balance: GameBalance


func before_all() -> void:
	balance = load(GameBalance.DEFAULT_PATH)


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


func test_transformation_and_squad_rules_hold() -> void:
	# Decided with Andrea on 12 Dec 2026.
	assert_eq(balance.transformation_bar_max, 100)
	assert_eq(balance.transformation_base_turns, 3)
	assert_gt(balance.transformation_charge_guard_break, balance.transformation_charge_staggered_hit)
	assert_eq(balance.squad_bar_max, 100)
	assert_eq(balance.squad_charge_attack, 0, "Attacks never charge the squad bar.")


func test_growth_and_economy_rules_hold() -> void:
	# Decided with Andrea on 11 Dec 2026, moved here in PR 19.
	assert_eq(balance.max_level, 70)
	assert_eq(balance.fighter_experience_share, 1.0)
	assert_eq(balance.bench_experience_share, 0.75)
	assert_eq(balance.max_stack, 99)
	assert_eq(balance.sell_price_divisor, 2, "Half price.")
	assert_eq(balance.rarity_effect_count.size(), EquipmentData.Rarity.size(), "One entry per rarity.")


# The real values in the file and the factory values in the code are the
# same: tests that use GameBalance.new() test the real game. (Technique
# costs are the exception: the tests use their own made-up techniques.)
func test_the_file_matches_the_factory_values() -> void:
	var factory := GameBalance.new()
	for property in factory.get_property_list():
		if property.name == "combo_costs":
			continue
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and property.usage & PROPERTY_USAGE_STORAGE:
			assert_eq(str(balance.get(property.name)), str(factory.get(property.name)), property.name)


func test_every_equipment_respects_the_rarity_rule() -> void:
	var db := GameDatabase.load_from()
	for item in db.items.values():
		var gear := item as EquipmentData
		if gear == null:
			continue
		assert_eq(gear.effects.size(), balance.rarity_effect_count[gear.rarity],
			"%s: %s effects for its rarity." % [gear.id, balance.rarity_effect_count[gear.rarity]])


func test_boss_experience_helper() -> void:
	GameBalance.use(GameBalance.new())
	assert_eq(Progression.boss_experience_for_level(1), 30, "3 battles of 10 experience.")
	GameBalance.use(null)
