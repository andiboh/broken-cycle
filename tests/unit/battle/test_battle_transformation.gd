# Tests for the dragon form (decided with Andrea, 12 Dec 2026):
#   bar 0..100: guard break +30, hit on STAGGERED +15, personal trait +10,
#   basic attack +5; full bar -> Transform, which does NOT cost the turn;
#   the form lasts 3 of the member's own turns, then back to normal with
#   the bar at 0; the bar is kept between battles.
extends GutTest

const H := preload("res://tests/unit/battle/battle_test_helpers.gd")


func before_each() -> void:
	GameBalance.use(GameBalance.new())


func after_all() -> void:
	GameBalance.use(null)


# Lin (fast) against a slow beast with lots of HP.
func _battle(lin: CharacterData, beast_guard: int = 3) -> Battle:
	var foe := H.foe(&"beast", 5000, 1, 5, beast_guard)
	var battle := Battle.new(H.setup([lin] as Array[CharacterData], [foe] as Array[EnemyData]))
	battle.start()
	return battle


# Plays turns until it is the party's turn again.
func _skip_enemies(battle: Battle) -> void:
	while not battle.is_over() and not battle.is_party_turn():
		battle.run_enemy_turn()


func test_a_locked_form_never_charges() -> void:
	var data := H.transforming_hero(&"lin", 100, 10, 20)
	data.shrine_level = 0
	var battle := _battle(data)
	var lin := battle.find(&"lin")
	assert_false(lin.has_transformation(), "Shrine level 0 = still locked by the story.")
	battle.use_skill(lin.skills[0], battle.find(&"beast_1"))
	assert_eq(lin.transformation_charge, 0)


func test_basic_attack_gives_five() -> void:
	# Big guard: no break, and the beast already acted? No: Lin is first,
	# so her trait (+10) counts too on the very first hit.
	var battle := _battle(H.transforming_hero(&"lin", 100, 10, 20), 99)
	var lin := battle.find(&"lin")
	battle.use_skill(lin.skills[0], battle.find(&"beast_1"))
	assert_eq(lin.transformation_charge, 5, "Basic attack +5 (no trait: Lin has none here).")


func test_guard_break_and_staggered_hit_charge_the_bar() -> void:
	var battle := _battle(H.transforming_hero(&"lin", 100, 10, 20), 1)
	var lin := battle.find(&"lin")
	var beast := battle.find(&"beast_1")
	battle.use_skill(lin.skills[0], beast)
	assert_true(beast.is_staggered)
	assert_eq(lin.transformation_charge, 30 + 5, "Guard break +30, basic attack +5.")
	_skip_enemies(battle)
	battle.use_skill(lin.skills[0], beast)
	assert_eq(lin.transformation_charge, 35 + 15 + 5, "Hit on STAGGERED +15, basic attack +5.")


func test_the_bar_stops_at_the_maximum() -> void:
	var battle := _battle(H.transforming_hero(&"lin", 100, 10, 20, 98))
	var lin := battle.find(&"lin")
	battle.use_skill(lin.skills[0], battle.find(&"beast_1"))
	assert_eq(lin.transformation_charge, 100)


func test_first_strike_trait() -> void:
	var data := H.transforming_hero(&"lin", 100, 10, 20)
	data.personal_trait = CharacterData.PersonalTrait.FIRST_STRIKE
	var battle := _battle(data, 99)
	var lin := battle.find(&"lin")
	var beast := battle.find(&"beast_1")
	# Lin speed 20, beast speed 5: Lin acts 4 times for each beast turn.
	battle.use_skill(lin.skills[0], beast)
	assert_eq(lin.transformation_charge, 5 + 10, "The beast never acted: first strike.")
	battle.use_skill(lin.skills[0], beast)
	assert_eq(lin.transformation_charge, 15 + 5 + 10, "Still before the beast's turn.")


func test_first_strike_does_not_count_after_the_enemy_acted() -> void:
	var data := H.transforming_hero(&"lin", 100, 10, 10)
	data.personal_trait = CharacterData.PersonalTrait.FIRST_STRIKE
	# Same speed: Lin, beast, Lin, beast...
	var foe := H.foe(&"beast", 5000, 1, 10, 99)
	var battle := Battle.new(H.setup([data] as Array[CharacterData], [foe] as Array[EnemyData]))
	battle.start()
	var lin := battle.find(&"lin")
	battle.use_skill(lin.skills[0], battle.find(&"beast_1"))
	battle.run_enemy_turn()
	var before := lin.transformation_charge
	battle.use_skill(lin.skills[0], battle.find(&"beast_1"))
	assert_eq(lin.transformation_charge - before, 5, "The beast acted in between: no trait.")


func test_guardian_trait_charges_on_defend() -> void:
	var data := H.transforming_hero(&"bram", 100, 10, 20)
	data.personal_trait = CharacterData.PersonalTrait.GUARDIAN
	var battle := _battle(data)
	battle.defend()
	assert_eq(battle.find(&"bram").transformation_charge, 10)


func test_transform_needs_a_full_bar() -> void:
	var battle := _battle(H.transforming_hero(&"lin", 100, 10, 20, 99))
	assert_false(battle.can_transform())
	assert_false(battle.transform())


func test_transform_does_not_cost_the_turn() -> void:
	var battle := _battle(H.transforming_hero(&"lin", 100, 10, 20, 100))
	var lin := battle.find(&"lin")
	watch_signals(battle)
	assert_true(battle.transform())
	assert_signal_emitted_with_parameters(battle, "transformed", [lin])
	assert_eq(battle.current_actor(), lin, "Still Lin's turn.")
	assert_true(lin.is_transformed)
	assert_eq(lin.transformation_charge, 0, "The bar is spent.")


func test_the_form_raises_stats_and_changes_skills() -> void:
	var battle := _battle(H.transforming_hero(&"lin", 100, 10, 20, 100))
	var lin := battle.find(&"lin")
	lin.hp = 70
	battle.transform()
	assert_eq(lin.stats.attack, 20)
	assert_eq(lin.stats.speed, 25)
	assert_eq(lin.stats.max_hp, 120)
	assert_eq(lin.hp, 70, "HP stay the same number.")
	assert_eq(lin.skills[1].id, &"form_claw", "The form's skills.")
	assert_true(battle.can_use_skill(lin.skills[1]))


func test_defend_and_items_work_in_the_form() -> void:
	var battle := _battle(H.transforming_hero(&"lin", 100, 10, 20, 100))
	battle.transform()
	assert_true(battle.defend())


func test_the_form_lasts_three_own_turns() -> void:
	var battle := _battle(H.transforming_hero(&"lin", 100, 10, 20, 100))
	var lin := battle.find(&"lin")
	var beast := battle.find(&"beast_1")
	battle.transform()
	assert_eq(lin.form_turns_left, 3)
	watch_signals(battle)
	for i in 2:
		battle.use_skill(lin.skills[0], beast)
		_skip_enemies(battle)
		assert_true(lin.is_transformed, "Turn %d of 3: still in form." % (i + 1))
	battle.use_skill(lin.skills[0], beast)
	assert_false(lin.is_transformed, "After the third turn: back to normal.")
	assert_signal_emitted_with_parameters(battle, "transformation_ended", [lin])
	assert_eq(lin.stats.attack, 10)
	assert_eq(lin.transformation_charge, 0)


func test_no_charge_while_in_the_form() -> void:
	var battle := _battle(H.transforming_hero(&"lin", 100, 10, 20, 100), 1)
	var lin := battle.find(&"lin")
	battle.transform()
	battle.use_skill(lin.skills[0], battle.find(&"beast_1"))
	assert_eq(lin.transformation_charge, 0, "Even a guard break gives nothing in form.")


func test_hp_above_the_normal_max_are_cut_when_the_form_ends() -> void:
	var battle := _battle(H.transforming_hero(&"lin", 100, 10, 20, 100))
	var lin := battle.find(&"lin")
	battle.transform()
	lin.hp = 115
	lin.leave_form()
	assert_eq(lin.hp, 100)


func test_duration_grows_with_the_offered_fragments() -> void:
	var data := H.transforming_hero(&"lin", 100, 10, 20, 100)
	# The first fragment unlocked the form, then steps 1 (+1), 2 (+1), 3 (skin).
	data.offered_fragments = 4
	var battle := _battle(data)
	battle.transform()
	# 3 base + 1 + 1 + 0.
	assert_eq(battle.find(&"lin").form_turns_left, 5)


func test_the_form_ends_with_the_battle() -> void:
	var data := H.transforming_hero(&"lin", 100, 10, 20, 100)
	var foe := H.foe(&"beast", 1, 1, 5)
	var battle := Battle.new(H.setup([data] as Array[CharacterData], [foe] as Array[EnemyData]))
	battle.start()
	var lin := battle.find(&"lin")
	battle.transform()
	battle.use_skill(lin.skills[0], battle.find(&"beast_1"))
	assert_eq(battle.result, Battle.Result.VICTORY)
	assert_false(lin.is_transformed)
	assert_eq(lin.stats.max_hp, 100)


func test_a_higher_shrine_level_uses_the_last_level_written() -> void:
	var data := H.form()
	assert_null(data.level_for(0))
	assert_eq(data.level_for(1), data.levels[0])
	assert_eq(data.level_for(5), data.levels[0])
