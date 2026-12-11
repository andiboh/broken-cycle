# Tests for the damage formula.
extends GutTest

const H := preload("res://tests/unit/battle/battle_test_helpers.gd")


# The factory numbers of BattleBalance, whatever the .tres file says:
# Andrea can rebalance the game without breaking these tests.
func before_each() -> void:
	BattleBalance.use(BattleBalance.new())


func after_all() -> void:
	BattleBalance.use(null)


func _combatant(attack: int, defense: int, element := Element.Type.NONE) -> Combatant:
	var data := H.hero(&"x", 100, attack, 10, element)
	data.base_stats.defense = defense
	data.base_stats.resistance = defense
	return Combatant.from_character(data)


func test_basic_damage() -> void:
	# (power 10 + attack 10) - defense 8 / 2 = 16
	assert_eq(BattleRules.damage(_combatant(10, 0), H.skill(10), _combatant(0, 8)), 16)


func test_damage_is_never_below_minimum() -> void:
	assert_eq(BattleRules.damage(_combatant(1, 0), H.skill(1), _combatant(0, 500)), BattleBalance.current().minimum_damage)


func test_element_advantage_increases_damage() -> void:
	var water_skill := H.skill(10, 1, Element.Type.WATER)
	var fire_target := _combatant(0, 0, Element.Type.FIRE)
	assert_eq(BattleRules.damage(_combatant(10, 0), water_skill, fire_target), 30) # 20 * 1.5


func test_element_disadvantage_reduces_damage() -> void:
	var fire_skill := H.skill(10, 1, Element.Type.FIRE)
	var water_target := _combatant(0, 0, Element.Type.WATER)
	assert_eq(BattleRules.damage(_combatant(10, 0), fire_skill, water_target), 10) # 20 * 0.5


func test_staggered_target_takes_more_damage() -> void:
	var target := _combatant(0, 0)
	target.is_staggered = true
	assert_eq(BattleRules.damage(_combatant(10, 0), H.skill(10), target), 30) # 20 * 1.5


func test_faster_means_shorter_delay() -> void:
	assert_lt(BattleRules.turn_delay(20), BattleRules.turn_delay(10))


# --- Elements (decided with Andrea, 12 Dec 2026) -----------------------------

func test_matchups_follow_the_two_triangles() -> void:
	var T := Element.Type
	assert_eq(BattleRules.matchup(T.WATER, T.FIRE), BattleRules.Matchup.WEAK)
	assert_eq(BattleRules.matchup(T.FIRE, T.ICE), BattleRules.Matchup.WEAK)
	assert_eq(BattleRules.matchup(T.ICE, T.WATER), BattleRules.Matchup.WEAK)
	assert_eq(BattleRules.matchup(T.LIGHTNING, T.WIND), BattleRules.Matchup.WEAK)
	assert_eq(BattleRules.matchup(T.WIND, T.EARTH), BattleRules.Matchup.WEAK)
	assert_eq(BattleRules.matchup(T.EARTH, T.LIGHTNING), BattleRules.Matchup.WEAK)
	assert_eq(BattleRules.matchup(T.FIRE, T.WATER), BattleRules.Matchup.RESISTANT)
	assert_eq(BattleRules.matchup(T.EARTH, T.WIND), BattleRules.Matchup.RESISTANT)


func test_different_triangles_are_neutral() -> void:
	var fire_skill := H.skill(10, 1, Element.Type.FIRE)
	var wind_target := _combatant(0, 0, Element.Type.WIND)
	assert_eq(BattleRules.matchup(Element.Type.FIRE, Element.Type.WIND), BattleRules.Matchup.NEUTRAL)
	assert_eq(BattleRules.damage(_combatant(10, 0), fire_skill, wind_target), 20)


func test_primordial_is_always_neutral() -> void:
	for element in Element.Type.values():
		assert_eq(BattleRules.matchup(Element.Type.PRIMORDIAL, element), BattleRules.Matchup.NEUTRAL)
		assert_eq(BattleRules.matchup(element, Element.Type.PRIMORDIAL), BattleRules.Matchup.NEUTRAL)


func test_weakness_doubles_guard_damage() -> void:
	var wind_skill := H.skill(10, 1, Element.Type.WIND)
	assert_eq(BattleRules.guard_damage(wind_skill, _combatant(0, 0, Element.Type.EARTH)), 2)
	assert_eq(BattleRules.guard_damage(wind_skill, _combatant(0, 0, Element.Type.LIGHTNING)), 1, "Resisted: normal guard damage.")
	assert_eq(BattleRules.guard_damage(wind_skill, _combatant(0, 0, Element.Type.FIRE)), 1)


# --- Defend and combo numbers ---------------------------------------------------

func test_defending_halves_damage() -> void:
	var target := _combatant(0, 0)
	target.is_defending = true
	assert_eq(BattleRules.damage(_combatant(10, 0), H.skill(10), target), 10) # 20 * 0.5


func test_defend_heals_ten_percent() -> void:
	assert_eq(BattleRules.defend_heal(_combatant(0, 0)), 10) # 100 max HP


func test_better_defend_heals_fifteen_percent() -> void:
	var bram := _combatant(0, 0)
	bram.passive_effects.append(BattleRules.EFFECT_BETTER_DEFEND)
	assert_eq(BattleRules.defend_heal(bram), 15)


func test_finisher_hits_harder() -> void:
	assert_eq(BattleRules.damage(_combatant(10, 0), H.skill(10), _combatant(0, 0), true), 40) # 20 * 2


func test_balance_numbers_are_read_from_the_balance() -> void:
	var custom := BattleBalance.new()
	custom.weakness_damage_multiplier = 3.0
	BattleBalance.use(custom)
	var water_skill := H.skill(10, 1, Element.Type.WATER)
	assert_eq(BattleRules.damage(_combatant(10, 0), water_skill, _combatant(0, 0, Element.Type.FIRE)), 60)
