# Tests for Defend (decided with Andrea, 12 Dec 2026): it costs the turn,
# halves the damage taken until the defender's next turn, heals 10% max HP.
extends GutTest

const H := preload("res://tests/unit/battle/battle_test_helpers.gd")

var battle: Battle
var bram: Combatant
var beast: Combatant


func before_each() -> void:
	BattleBalance.use(BattleBalance.new())
	# Bram is faster: he acts first, then the beast.
	var hero := H.hero(&"bram", 100, 10, 20)
	var foe := H.foe(&"beast", 1000, 20, 15)
	battle = Battle.new(H.setup([hero] as Array[CharacterData], [foe] as Array[EnemyData]))
	battle.start()
	bram = battle.find(&"bram")
	beast = battle.find(&"beast_1")


func after_all() -> void:
	BattleBalance.use(null)


func test_defend_costs_the_turn() -> void:
	assert_eq(battle.current_actor(), bram)
	assert_true(battle.defend())
	assert_eq(battle.current_actor(), beast)


func test_defend_heals_ten_percent_of_max_hp() -> void:
	bram.hp = 50
	watch_signals(battle)
	battle.defend()
	assert_eq(bram.hp, 60)
	assert_signal_emitted_with_parameters(battle, "defended", [bram, 10])


func test_defend_never_heals_above_max() -> void:
	bram.hp = 95
	battle.defend()
	assert_eq(bram.hp, 100)


func test_defending_halves_the_next_hit() -> void:
	battle.defend()
	var hp_before := bram.hp
	battle.run_enemy_turn() # power 10 + attack 20 = 30, halved = 15
	assert_eq(hp_before - bram.hp, 15)


func test_defend_ends_on_the_defenders_next_turn() -> void:
	battle.defend()
	assert_true(bram.is_defending)
	watch_signals(battle)
	battle.run_enemy_turn()
	# Bram's turn again: no more protection.
	assert_eq(battle.current_actor(), bram)
	assert_false(bram.is_defending)
	assert_signal_emitted_with_parameters(battle, "defend_ended", [bram])


func test_better_defend_effect_heals_more() -> void:
	bram.passive_effects.append(BattleRules.EFFECT_BETTER_DEFEND)
	bram.hp = 50
	battle.defend()
	assert_eq(bram.hp, 65)


func test_bram_soul_node_gives_better_defend() -> void:
	# The placeholder Soul node of Bram carries the effect, through the
	# skill tree, into the battle.
	var db := GameDatabase.load_from()
	var member := PartyMemberState.new(&"bram")
	member.level = 10
	member.shrine_level = 1
	member.unlocked_nodes.append(&"bram_soul_first")
	var sheet := Progression.current_character(db.get_character(&"bram"), member, db)
	assert_has(sheet.passive_effects, BattleRules.EFFECT_BETTER_DEFEND)
	assert_has(Combatant.from_character(sheet).passive_effects, BattleRules.EFFECT_BETTER_DEFEND)
