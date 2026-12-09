# Tests for the damage formula.
extends GutTest

const H := preload("res://tests/unit/battle/battle_test_helpers.gd")


func _combatant(attack: int, defense: int, element := Element.Type.NONE) -> Combatant:
	var data := H.hero(&"x", 100, attack, 10, element)
	data.base_stats.defense = defense
	data.base_stats.resistance = defense
	return Combatant.from_character(data)


func test_basic_damage() -> void:
	# (power 10 + attack 10) - defense 8 / 2 = 16
	assert_eq(BattleRules.damage(_combatant(10, 0), H.skill(10), _combatant(0, 8)), 16)


func test_damage_is_never_below_minimum() -> void:
	assert_eq(BattleRules.damage(_combatant(1, 0), H.skill(1), _combatant(0, 500)), BattleRules.MINIMUM_DAMAGE)


func test_element_advantage_increases_damage() -> void:
	var water_skill := H.skill(10, 1, Element.Type.WATER)
	var fire_target := _combatant(0, 0, Element.Type.FIRE)
	assert_eq(BattleRules.damage(_combatant(10, 0), water_skill, fire_target), 30) # 20 * 1.5


func test_element_disadvantage_reduces_damage() -> void:
	var fire_skill := H.skill(10, 1, Element.Type.FIRE)
	var water_target := _combatant(0, 0, Element.Type.WATER)
	assert_eq(BattleRules.damage(_combatant(10, 0), fire_skill, water_target), 15) # 20 * 0.75


func test_staggered_target_takes_more_damage() -> void:
	var target := _combatant(0, 0)
	target.is_staggered = true
	assert_eq(BattleRules.damage(_combatant(10, 0), H.skill(10), target), 30) # 20 * 1.5


func test_faster_means_shorter_delay() -> void:
	assert_lt(BattleRules.turn_delay(20), BattleRules.turn_delay(10))
