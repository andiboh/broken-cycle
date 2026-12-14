# The battle tutorial: which tips are queued, when, and that each one is
# shown only once in the whole playthrough.
extends GutTest

const H := preload("res://tests/unit/battle/battle_test_helpers.gd")

var state: GameState


func before_each() -> void:
	GameBalance.use(GameBalance.new())
	state = GameState.new()


func after_all() -> void:
	GameBalance.use(null)


func _tip(id: StringName, trigger := BattleTip.Trigger.PARTY_TURN, on_turn := 1, actor := &"") -> BattleTip:
	var tip := BattleTip.new()
	tip.id = id
	tip.trigger = trigger
	tip.on_turn = on_turn
	tip.actor_id = actor
	tip.rule_key = "RULE_" + String(id)
	return tip


# Lin is faster than Bram, the slime is the slowest: Lin, Bram, slime...
func _battle(slime_guard := 3, slime_armour: Array[Element.Type] = []) -> Battle:
	var slime := H.foe(&"slime", 1000, 1, 1, slime_guard)
	slime.resisted_elements = slime_armour
	var party: Array[CharacterData] = [H.hero(&"lin", 100, 10, 30), H.hero(&"bram", 100, 10, 20)]
	return Battle.new(H.setup(party, [slime] as Array[EnemyData]))


func _start(tips: Array[BattleTip], battle: Battle) -> BattleTutorial:
	var tutorial := BattleTutorial.new(tips, state)
	tutorial.watch(battle)
	battle.start()
	return tutorial


func test_a_first_turn_tip_is_waiting_when_the_battle_starts() -> void:
	var tutorial := _start([_tip(&"first")] as Array[BattleTip], _battle())
	assert_true(tutorial.has_pending())
	assert_eq(tutorial.take_next().id, &"first")
	assert_false(tutorial.has_pending())


func test_taking_a_tip_marks_it_as_seen_for_good() -> void:
	var tip := _tip(&"first")
	_start([tip] as Array[BattleTip], _battle()).take_next()
	assert_true(state.has_flag(&"tip_first"))
	# A second battle (or a Retry): the tip is not shown again.
	var again := _start([tip] as Array[BattleTip], _battle())
	assert_false(again.has_pending())


func test_a_tip_for_one_character_waits_for_their_turn() -> void:
	var battle := _battle()
	var tutorial := _start([_tip(&"bram_first", BattleTip.Trigger.PARTY_TURN, 1, &"bram")] as Array[BattleTip], battle)
	assert_false(tutorial.has_pending(), "Lin acts first.")
	battle.use_skill(battle.current_actor().skills[0], battle.find(&"slime_1"))
	assert_eq(battle.current_actor().data_id, &"bram")
	assert_eq(tutorial.take_next().id, &"bram_first")


func test_the_second_party_turn() -> void:
	var battle := _battle()
	var tutorial := _start([_tip(&"second", BattleTip.Trigger.PARTY_TURN, 2)] as Array[BattleTip], battle)
	assert_false(tutorial.has_pending())
	battle.use_skill(battle.current_actor().skills[0], battle.find(&"slime_1"))
	assert_true(tutorial.has_pending())


func test_a_resisted_hit_queues_its_tip() -> void:
	var battle := _battle(3, [Element.Type.NONE] as Array[Element.Type])
	var tutorial := _start([_tip(&"resisted", BattleTip.Trigger.RESISTED_HIT)] as Array[BattleTip], battle)
	assert_false(tutorial.has_pending())
	battle.use_skill(battle.current_actor().skills[0], battle.find(&"slime_1"))
	assert_eq(tutorial.take_next().id, &"resisted")


func test_breaking_the_guard_queues_its_tip_once() -> void:
	var battle := _battle(1)
	var tutorial := _start([_tip(&"breach", BattleTip.Trigger.GUARD_BROKEN)] as Array[BattleTip], battle)
	battle.use_skill(battle.current_actor().skills[0], battle.find(&"slime_1"))
	assert_true(tutorial.has_pending())
	tutorial.take_next()
	assert_false(tutorial.has_pending())


func test_tips_come_out_in_the_order_they_happened() -> void:
	var battle := _battle(1)
	var tips: Array[BattleTip] = [_tip(&"breach", BattleTip.Trigger.GUARD_BROKEN), _tip(&"bram_first", BattleTip.Trigger.PARTY_TURN, 1, &"bram")]
	var tutorial := _start(tips, battle)
	battle.use_skill(battle.current_actor().skills[0], battle.find(&"slime_1"))
	assert_eq(tutorial.take_next().id, &"breach")
	assert_eq(tutorial.take_next().id, &"bram_first")
