# Tests for using items in battle: a potion heals and costs the turn.
extends GutTest

const H := preload("res://tests/unit/battle/battle_test_helpers.gd")

var battle: Battle
var potion: ConsumableData


func before_each() -> void:
	potion = ConsumableData.new()
	potion.id = &"potion"
	potion.heal_hp = 50
	# The hero acts first, then the friend (speed 20 > 15 > 10).
	var party: Array[CharacterData] = [H.hero(&"hero", 100, 10, 20), H.hero(&"friend", 100, 10, 15)]
	var enemies: Array[EnemyData] = [H.foe(&"foe", 100, 10, 10)]
	battle = Battle.new(H.setup(party, enemies))
	battle.inventory = Inventory.new()
	battle.inventory.add(&"potion", 2)
	battle.start()


func test_a_potion_heals_and_costs_the_turn() -> void:
	var friend := battle.find(&"friend")
	friend.hp = 30
	var actor := battle.current_actor()
	watch_signals(battle)
	assert_true(battle.use_item(potion, friend))
	assert_eq(friend.hp, 80)
	assert_eq(battle.inventory.count(&"potion"), 1)
	assert_eq(battle.used_items, [&"potion"] as Array[StringName])
	assert_signal_emitted_with_parameters(battle, "healed", [friend, 50])
	assert_ne(battle.current_actor(), actor, "The turn passed.")


func test_healing_stops_at_max_hp() -> void:
	var hero := battle.find(&"hero")
	hero.hp = 90
	watch_signals(battle)
	battle.use_item(potion, hero)
	assert_eq(hero.hp, 100)
	assert_signal_emitted_with_parameters(battle, "healed", [hero, 10])


func test_refused_without_potions() -> void:
	battle.inventory.remove(&"potion", 2)
	var actor := battle.current_actor()
	assert_false(battle.use_item(potion, battle.find(&"hero")))
	assert_eq(battle.current_actor(), actor, "The turn did not pass.")


func test_refused_on_enemies_and_fallen_allies() -> void:
	assert_false(battle.use_item(potion, battle.find(&"foe_1")))
	battle.find(&"friend").hp = 0
	assert_false(battle.use_item(potion, battle.find(&"friend")))
	assert_eq(battle.inventory.count(&"potion"), 2, "No potion wasted.")


func test_refused_without_a_bag() -> void:
	battle.inventory = null
	assert_false(battle.use_item(potion, battle.find(&"hero")))
