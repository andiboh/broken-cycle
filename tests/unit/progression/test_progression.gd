# Tests for levels, the experience curve and stats that grow with level.
extends GutTest

var db: GameDatabase


func before_all() -> void:
	db = GameDatabase.load_from()


func test_curve_grows_level_after_level() -> void:
	for level in range(1, Progression.MAX_LEVEL - 1):
		assert_gt(Progression.experience_to_next_level(level + 1), Progression.experience_to_next_level(level),
			"Level %d should need more experience than level %d." % [level + 1, level])


func test_nothing_to_collect_at_max_level() -> void:
	assert_eq(Progression.experience_to_next_level(Progression.MAX_LEVEL), 0)


func test_battles_per_level_stay_about_the_same() -> void:
	# A typical battle of the right area pays for 1/BATTLES_PER_LEVEL of a level,
	# at the start of the game and at the end.
	for level in [1, 20, 69]:
		var battles := float(Progression.experience_to_next_level(level)) / Progression.battle_experience_for_level(level)
		assert_almost_eq(battles, float(Progression.BATTLES_PER_LEVEL), 0.2)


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
	assert_eq(member.level, Progression.MAX_LEVEL)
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
	member.level = 2
	SkillTreeRules.unlock(lin.skill_tree, member, &"lin_combo_double_strike")
	var sheet := Progression.current_character(lin, member)
	assert_eq(sheet.base_stats.max_hp, 89)
	assert_true(sheet.skills.has(db.get_skill(&"lin_double_strike")))
	assert_false(lin.skills.has(db.get_skill(&"lin_double_strike")), "The data file is not changed.")
