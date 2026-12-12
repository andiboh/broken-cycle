# Combo points and secret sequences (decided with Andrea, 12 Dec 2026):
# the basic attack gives +1 CP (max 5), techniques spend CP, and some
# techniques in a precise order on consecutive turns end in a finisher.
extends GutTest

const H := preload("res://tests/unit/battle/battle_test_helpers.gd")

var battle: Battle
var lin: Combatant
var beast: Combatant
var attack: SkillData
var slash: SkillData
var spin: SkillData
var sequence: ComboSequence


func before_each() -> void:
	BattleBalance.use(H.combo_balance())
	attack = H.named_skill(&"basic_attack")
	slash = H.named_skill(&"slash") # costs 2 CP
	spin = H.named_skill(&"spin") # costs 1 CP
	sequence = ComboSequence.new()
	sequence.id = &"test_finisher"
	sequence.steps = [spin, attack, slash]
	var hero := H.hero(&"lin", 100, 10, 50)
	hero.skills = [attack, slash, spin]
	hero.combo_sequences = [sequence]
	# A slow beast with lots of HP: Lin acts many times in a row.
	var foe := H.foe(&"beast", 100000, 1, 1, 1000)
	battle = Battle.new(H.setup([hero] as Array[CharacterData], [foe] as Array[EnemyData]))
	battle.combo_book = ComboBook.new()
	battle.start()
	lin = battle.find(&"lin")
	beast = battle.find(&"beast_1")


func after_all() -> void:
	BattleBalance.use(null)


func _use(skill: SkillData) -> bool:
	# Lin is much faster: let the beast act whenever its turn comes.
	while not battle.is_party_turn():
		battle.run_enemy_turn()
	return battle.use_skill(skill, beast)


func test_combo_points_start_at_zero() -> void:
	assert_eq(lin.combo_points, 0)


func test_basic_attack_gives_one_point() -> void:
	watch_signals(battle)
	_use(attack)
	assert_eq(lin.combo_points, 1)
	assert_signal_emitted_with_parameters(battle, "combo_points_changed", [lin, 1])


func test_points_stop_at_five() -> void:
	for i in 7:
		_use(attack)
	assert_eq(lin.combo_points, 5)


func test_a_technique_needs_enough_points() -> void:
	_use(attack)
	assert_false(battle.can_use_skill(slash), "1 CP is not enough for a 2 CP technique.")
	assert_false(_use(slash))
	assert_eq(battle.current_actor(), lin, "Refused: still Lin's turn.")
	_use(attack)
	assert_true(_use(slash))
	assert_eq(lin.combo_points, 0)


func test_the_sequence_ends_in_a_finisher() -> void:
	_use(attack)
	_use(attack)
	_use(attack) # 3 CP
	watch_signals(battle)
	_use(spin) # 2 CP left
	_use(attack) # 3 CP
	var hp_before := beast.hp
	_use(slash) # the finisher
	assert_signal_emitted_with_parameters(battle, "secret_combo", [lin, sequence, true])
	assert_eq(hp_before - beast.hp, 40, "20 damage x 2 for the finisher.")


func test_the_first_finisher_is_written_in_the_combo_book() -> void:
	for skill in [attack, attack, attack, spin, attack, slash]:
		_use(skill)
	assert_true(battle.combo_book.has(&"test_finisher"))
	# Second time: still a finisher, but not "new" any more.
	watch_signals(battle)
	for skill in [attack, spin, attack, slash]:
		_use(skill)
	assert_signal_emitted_with_parameters(battle, "secret_combo", [lin, sequence, false])


func test_defend_breaks_the_sequence() -> void:
	for skill in [attack, attack, attack, spin, attack]:
		_use(skill)
	while not battle.is_party_turn():
		battle.run_enemy_turn()
	battle.defend()
	watch_signals(battle)
	_use(slash)
	assert_signal_not_emitted(battle, "secret_combo")


func test_wrong_order_is_no_finisher() -> void:
	watch_signals(battle)
	for skill in [attack, attack, attack, attack, spin, slash]:
		_use(skill)
	assert_signal_not_emitted(battle, "secret_combo")


func test_enemies_never_collect_combo_points() -> void:
	beast.skills = [attack]
	while battle.is_party_turn():
		battle.use_skill(attack, beast)
	battle.run_enemy_turn()
	assert_eq(beast.combo_points, 0)
