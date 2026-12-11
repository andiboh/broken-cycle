# Elements in a real battle: the "weak / resists" signal and the notes
# in the bestiary (weaknesses are found by hitting, then remembered).
extends GutTest

const H := preload("res://tests/unit/battle/battle_test_helpers.gd")

var battle: Battle
var lin: Combatant
var beast: Combatant


func before_each() -> void:
	BattleBalance.use(BattleBalance.new())
	var hero := H.hero(&"lin", 100, 10, 20)
	hero.skills = [H.named_skill(&"gust", 10, Element.Type.WIND), H.named_skill(&"spark", 10, Element.Type.LIGHTNING), H.named_skill(&"punch")]
	var foe := H.foe(&"beast", 1000, 1, 1, 10)
	foe.element = Element.Type.EARTH
	battle = Battle.new(H.setup([hero] as Array[CharacterData], [foe] as Array[EnemyData]))
	battle.bestiary = Bestiary.new()
	battle.start()
	lin = battle.find(&"lin")
	beast = battle.find(&"beast_1")


func after_all() -> void:
	BattleBalance.use(null)


func test_hitting_a_weakness_announces_it() -> void:
	watch_signals(battle)
	battle.use_skill(lin.skills[0], beast)
	assert_signal_emitted_with_parameters(battle, "element_matchup", [beast, Element.Type.WIND, BattleRules.Matchup.WEAK])
	assert_eq(beast.hp, 1000 - 30) # 20 x 1.5
	assert_eq(beast.guard, 10 - 2, "A weakness breaks the guard twice as fast.")


func test_hitting_a_resistance_announces_it() -> void:
	watch_signals(battle)
	battle.use_skill(lin.skills[1], beast)
	assert_signal_emitted_with_parameters(battle, "element_matchup", [beast, Element.Type.LIGHTNING, BattleRules.Matchup.RESISTANT])
	assert_eq(beast.hp, 1000 - 10) # 20 x 0.5


func test_a_hit_without_element_says_nothing() -> void:
	watch_signals(battle)
	battle.use_skill(lin.skills[2], beast)
	assert_signal_not_emitted(battle, "element_matchup")


func test_weaknesses_are_written_in_the_bestiary() -> void:
	assert_false(battle.bestiary.is_known(&"beast", Element.Type.WIND), "Unknown before the first hit.")
	battle.use_skill(lin.skills[0], beast)
	battle.use_skill(lin.skills[1], beast)
	assert_eq(battle.bestiary.known_matchup(&"beast", Element.Type.WIND), BattleRules.Matchup.WEAK)
	assert_eq(battle.bestiary.known_matchup(&"beast", Element.Type.LIGHTNING), BattleRules.Matchup.RESISTANT)
	assert_eq(battle.bestiary.known_matchup(&"beast", Element.Type.FIRE), Bestiary.UNKNOWN)
