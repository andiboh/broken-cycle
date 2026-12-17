# Tests for levels, the experience curve and stats that grow with level.
extends GutTest

var db: GameDatabase


func before_all() -> void:
	db = GameDatabase.load_from()


func test_curve_grows_level_after_level() -> void:
	for level in range(1, Progression.max_level() - 1):
		assert_gt(Progression.experience_to_next_level(level + 1), Progression.experience_to_next_level(level),
			"Level %d should need more experience than level %d." % [level + 1, level])


func test_nothing_to_collect_at_max_level() -> void:
	assert_eq(Progression.experience_to_next_level(Progression.max_level()), 0)


func test_battles_per_level_grow_from_3_to_about_17() -> void:
	# Decided with Andrea on 11 Dec 2026: hard, but not pointlessly slow.
	assert_eq(_battles(1), 3.0)
	assert_almost_eq(_battles(69), 17.0, 0.5)
	for level in range(1, Progression.max_level() - 1):
		assert_true(_battles(level + 1) >= _battles(level), "Level %d should not take fewer battles." % (level + 1))


func test_the_demo_ends_around_level_10() -> void:
	var total := 0.0
	for level in range(1, 10):
		total += _battles(level)
	assert_almost_eq(total, 34.0, 1.0)


func test_level_1_matches_the_first_enemy() -> void:
	# Three battles against one Corrupted Beast take you to level 2.
	var beast := db.get_enemy(&"corrupted_beast")
	assert_eq(beast.experience, Progression.battle_experience_for_level(1))
	assert_eq(Progression.experience_to_next_level(1), beast.experience * 3)


# Battles of the right area needed to go from `level` to the next.
func _battles(level: int) -> float:
	return float(Progression.experience_to_next_level(level)) / Progression.battle_experience_for_level(level)


func test_add_experience_levels_up_and_keeps_the_rest() -> void:
	var member := PartyMemberState.new(&"lin")
	var needed := Progression.experience_to_next_level(1)
	var gained := Progression.add_experience(member, needed + 5)
	assert_eq(gained, 1)
	assert_eq(member.level, 2)
	assert_eq(member.experience, 5)


func test_add_experience_can_give_many_levels_at_once() -> void:
	var member := PartyMemberState.new(&"lin")
	var amount := Progression.experience_to_next_level(1) + Progression.experience_to_next_level(2)
	assert_eq(Progression.add_experience(member, amount), 2)
	assert_eq(member.level, 3)
	assert_eq(member.experience, 0)


func test_level_never_goes_past_the_max() -> void:
	var member := PartyMemberState.new(&"lin")
	Progression.add_experience(member, 10_000_000)
	assert_eq(member.level, Progression.max_level())
	assert_eq(member.experience, 0)
	assert_eq(Progression.add_experience(member, 500), 0)


func test_level_1_stats_are_the_base_stats() -> void:
	var lin := db.get_character(&"lin")
	var stats := Progression.stats_at_level(lin, 1)
	assert_eq(stats.max_hp, lin.base_stats.max_hp)
	assert_eq(stats.speed, lin.base_stats.speed)


func test_stats_grow_in_a_straight_line() -> void:
	# Lin, approved example: HP 80 (+9), Attack 12 (+1.6), Speed 14 (+0.3).
	var lin := db.get_character(&"lin")
	var stats := Progression.stats_at_level(lin, 6)  # five level ups
	assert_eq(stats.max_hp, 80 + 45)
	assert_eq(stats.attack, 12 + 8)   # 1.6 x 5 = 8, not 7.999
	assert_eq(stats.speed, 14 + 1)    # 0.3 x 5 = 1.5 -> 1 (rounded down)


func test_data_file_is_not_changed() -> void:
	var lin := db.get_character(&"lin")
	Progression.stats_at_level(lin, 50)
	assert_eq(lin.base_stats.max_hp, 80)


func test_speed_grows_less_than_any_other_stat() -> void:
	for character in db.characters.values():
		var g: StatGrowth = character.growth
		for other in [g.max_hp, g.attack, g.defense, g.magic, g.resistance]:
			assert_lt(g.speed, other, "%s: speed should be the slowest stat to grow." % character.id)


func test_current_character_uses_level_and_tree() -> void:
	var lin := db.get_character(&"lin")
	var member := PartyMemberState.new(&"lin")
	member.level = 6
	for node_id in [&"lin_combo_light_blade", &"lin_combo_attack_up", &"lin_combo_air_slash"]:
		SkillTreeRules.unlock(lin.skill_tree, member, node_id)
	var sheet := Progression.current_character(lin, member)
	assert_eq(sheet.base_stats.max_hp, 125)
	assert_true(sheet.skills.has(db.get_skill(&"lin_air_slash")))
	assert_false(lin.skills.has(db.get_skill(&"lin_air_slash")), "The data file is not changed.")
