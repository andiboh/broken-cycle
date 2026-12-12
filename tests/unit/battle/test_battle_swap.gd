# Tests for the Swap command (decided with Andrea, 12 Dec 2026): it uses
# the turn of who goes out, and who comes in ACTS AT ONCE. HP and
# transformation bar stay, combo points are lost. No swap for a member in
# dragon form, no knocked out member can come in. +10 to the squad bar.
extends GutTest

const H := preload("res://tests/unit/battle/battle_test_helpers.gd")

var battle: Battle
var nemo: Combatant
var bram: Combatant


func before_each() -> void:
	GameBalance.use(GameBalance.new())
	var setup := H.setup([H.transforming_hero(&"nemo", 100, 10, 30)] as Array[CharacterData],
		[H.foe(&"beast", 1000, 1, 5, 99)] as Array[EnemyData])
	setup.bench = [H.hero(&"bram", 100, 10, 10)]
	battle = Battle.new(setup)
	battle.start()
	nemo = battle.find(&"nemo")
	bram = battle.bench[0]


func after_all() -> void:
	GameBalance.use(null)


func test_the_bench_is_not_in_the_field() -> void:
	assert_false(bram.in_field)
	assert_false(battle.alive_on_team(Combatant.Team.PARTY).has(bram))
	assert_false(battle.upcoming_turns().has(bram), "No turns on the timeline.")


func test_who_comes_in_acts_at_once() -> void:
	watch_signals(battle)
	assert_true(battle.swap(bram))
	assert_eq(battle.current_actor(), bram)
	assert_true(battle.is_party_turn())
	assert_signal_emitted_with_parameters(battle, "swapped", [nemo, bram])
	assert_signal_emitted_with_parameters(battle, "turn_started", [bram])
	assert_true(battle.alive_on_team(Combatant.Team.PARTY).has(bram))
	assert_false(battle.alive_on_team(Combatant.Team.PARTY).has(nemo))
	assert_eq(battle.bench, [nemo] as Array[Combatant])


func test_after_acting_the_newcomer_waits_like_everyone() -> void:
	# A quicker beast (speed 15, first turn at tick 67): Nemo (speed 30)
	# acts first at tick 34 and swaps; Bram acts at tick 34, then waits
	# his own delay (speed 10: 100 ticks), so the beast comes next.
	var setup := H.setup([H.hero(&"nemo", 100, 10, 30)] as Array[CharacterData],
		[H.foe(&"beast", 1000, 1, 15, 99)] as Array[EnemyData])
	setup.bench = [H.hero(&"bram", 100, 10, 10)]
	var quick := Battle.new(setup)
	quick.start()
	var newcomer := quick.bench[0]
	quick.swap(newcomer)
	quick.use_skill(newcomer.skills[0], quick.find(&"beast_1"))
	assert_eq(quick.current_actor(), quick.find(&"beast_1"))


func test_the_newcomer_cant_swap_again_on_the_same_turn() -> void:
	battle.swap(bram)
	assert_false(battle.can_swap(nemo))


func test_who_goes_out_keeps_hp_and_bar_but_loses_combo_points() -> void:
	nemo.hp = 40
	nemo.transformation_charge = 60
	nemo.combo_points = 3
	battle.swap(bram)
	assert_eq(nemo.hp, 40)
	assert_eq(nemo.transformation_charge, 60)
	assert_eq(nemo.combo_points, 0)


func test_swap_charges_the_squad_bar() -> void:
	battle.swap(bram)
	assert_eq(battle.squad_bar, 10)


func test_a_transformed_member_cant_go_out() -> void:
	nemo.transformation_charge = 100
	battle.transform()
	assert_false(battle.can_swap(bram))
	assert_false(battle.swap(bram))


func test_a_knocked_out_member_cant_come_in() -> void:
	bram.hp = 0
	assert_false(battle.swap(bram))


func test_who_went_out_counts_as_a_fighter_for_experience() -> void:
	battle.swap(bram)
	assert_true(battle.combatants.has(nemo))
	assert_true(battle.combatants.has(bram))
	assert_true(battle.party_members().has(nemo))


func test_the_party_is_defeated_when_the_field_falls_even_with_a_bench() -> void:
	nemo.hp = 1
	var foe := battle.find(&"beast_1")
	foe.stats.attack = 500
	# Nemo keeps defending until the beast hits hard.
	for i in 20:
		if battle.is_over():
			break
		if battle.is_party_turn():
			battle.defend()
		else:
			battle.run_enemy_turn()
	assert_eq(battle.result, Battle.Result.DEFEAT)
