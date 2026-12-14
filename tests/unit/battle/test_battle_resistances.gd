# Extra resistances of an enemy (EnemyData.resisted_elements): armoured
# creatures that shrug off some elements, or plain hits with no element.
# First use: the Blackfrost brute of Brenna, which only Nemo's Primordial
# hurts fully.
extends GutTest

const H := preload("res://tests/unit/battle/battle_test_helpers.gd")

var battle: Battle
var hero: Combatant
var brute: Combatant


func before_each() -> void:
	GameBalance.use(GameBalance.new())
	var data := H.hero(&"nemo", 100, 10, 20)
	# punch: no element, guard 1 / gust: Wind, guard 3 / spark: Primordial, guard 3
	var punch := H.named_skill(&"punch")
	var gust := H.named_skill(&"gust", 10, Element.Type.WIND)
	gust.guard_damage = 3
	var spark := H.named_skill(&"spark", 10, Element.Type.PRIMORDIAL)
	spark.guard_damage = 3
	data.skills = [punch, gust, spark]
	var foe := H.foe(&"brute", 1000, 1, 1, 10)
	foe.element = Element.Type.EARTH
	foe.resisted_elements = [Element.Type.NONE, Element.Type.WIND]
	battle = Battle.new(H.setup([data] as Array[CharacterData], [foe] as Array[EnemyData]))
	battle.start()
	hero = battle.find(&"nemo")
	brute = battle.find(&"brute_1")


func after_all() -> void:
	GameBalance.use(null)


func test_a_plain_hit_on_an_armoured_enemy_is_resisted() -> void:
	watch_signals(battle)
	battle.use_skill(hero.skills[0], brute)
	assert_eq(brute.hp, 1000 - 10, "20 damage halved.")
	assert_signal_emitted_with_parameters(battle, "element_matchup",
		[brute, Element.Type.NONE, BattleRules.Matchup.RESISTANT])


func test_a_weak_resisted_hit_breaks_no_guard() -> void:
	battle.use_skill(hero.skills[0], brute)
	assert_eq(brute.guard, 10, "Guard 1 x 0.5 rounded down = 0.")


func test_an_extra_resistance_wins_over_a_weakness() -> void:
	# Wind beats Earth, but this brute is armoured against Wind.
	battle.use_skill(hero.skills[1], brute)
	assert_eq(brute.hp, 1000 - 10)
	assert_eq(brute.guard, 10 - 1, "Guard 3 x 0.5 rounded down = 1.")


func test_the_primordial_hits_fully() -> void:
	watch_signals(battle)
	battle.use_skill(hero.skills[2], brute)
	assert_eq(brute.hp, 1000 - 20)
	assert_eq(brute.guard, 10 - 3)
	assert_signal_emitted_with_parameters(battle, "element_matchup",
		[brute, Element.Type.PRIMORDIAL, BattleRules.Matchup.NEUTRAL])


func test_matchup_against_reads_the_extra_list() -> void:
	assert_eq(BattleRules.matchup_against(Element.Type.NONE, brute), BattleRules.Matchup.RESISTANT)
	assert_eq(BattleRules.matchup_against(Element.Type.LIGHTNING, brute), BattleRules.Matchup.RESISTANT,
		"Its own element still counts: Earth beats Lightning, so Lightning is resisted.")
	assert_eq(BattleRules.matchup_against(Element.Type.FIRE, brute), BattleRules.Matchup.NEUTRAL)


func test_plain_hits_on_normal_enemies_stay_silent() -> void:
	var normal := H.foe(&"slime", 100, 1, 1)
	var other := Battle.new(H.setup([H.hero(&"lin", 100, 10, 20)] as Array[CharacterData], [normal] as Array[EnemyData]))
	other.start()
	watch_signals(other)
	other.use_skill(other.find(&"lin").skills[0], other.find(&"slime_1"))
	assert_signal_not_emitted(other, "element_matchup", "No element and nothing resisted: no popup.")
