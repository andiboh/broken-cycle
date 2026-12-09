# Tests for random encounters. A fixed seed makes "random" repeatable.
extends GutTest

var state: GameState
var battle_a: BattleSetup
var battle_b: BattleSetup


func before_each() -> void:
	state = GameState.new()
	battle_a = BattleSetup.new()
	battle_b = BattleSetup.new()


func _table(min_steps: int, max_steps: int, weights: Array[int] = [1]) -> EncounterTable:
	var table := EncounterTable.new()
	table.min_steps = min_steps
	table.max_steps = max_steps
	var battles := [battle_a, battle_b]
	for i in weights.size():
		var entry := EncounterEntry.new()
		entry.battle = battles[i]
		entry.weight = weights[i]
		table.entries.append(entry)
	return table


func _seeded(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


# Walks until a fight and returns how many steps it took.
func _steps_to_fight(system: EncounterSystem, limit: int = 1000) -> int:
	for step in range(1, limit + 1):
		if system.take_step() != null:
			return step
	return -1


func test_fight_never_comes_before_min_steps_or_after_max_steps() -> void:
	var system := EncounterSystem.new(_table(10, 20), state, _seeded(1))
	for i in 50:
		var steps := _steps_to_fight(system)
		assert_between(steps, 10, 20)


func test_fixed_distance_when_min_equals_max() -> void:
	var system := EncounterSystem.new(_table(5, 5), state, _seeded(2))
	assert_eq(_steps_to_fight(system), 5)
	assert_eq(_steps_to_fight(system), 5)


func test_encounter_is_announced() -> void:
	var system := EncounterSystem.new(_table(1, 1), state, _seeded(3))
	watch_signals(system)
	var battle := system.take_step()
	assert_eq(battle, battle_a)
	assert_signal_emitted_with_parameters(system, "encounter_triggered", [battle_a])


func test_weights_change_how_often_each_fight_appears() -> void:
	var system := EncounterSystem.new(_table(1, 1, [3, 1]), state, _seeded(4))
	var count_a := 0
	for i in 400:
		if system.take_step() == battle_a:
			count_a += 1
	# Expected about 300 out of 400 (75%).
	assert_between(count_a, 260, 340)


func test_empty_table_never_fights() -> void:
	var system := EncounterSystem.new(EncounterTable.new(), state, _seeded(5))
	assert_eq(_steps_to_fight(system, 200), -1)


func test_repellent_blocks_fights_then_wears_off() -> void:
	var system := EncounterSystem.new(_table(1, 1), state, _seeded(6))
	system.use_repellent(30)
	for i in 30:
		assert_null(system.take_step(), "Step %d should be safe." % i)
	assert_eq(state.repel_steps_left, 0)
	assert_not_null(system.take_step())


func test_repellent_does_not_shorten_an_active_one() -> void:
	var system := EncounterSystem.new(_table(1, 1), state, _seeded(7))
	system.use_repellent(50)
	system.use_repellent(10)
	assert_eq(state.repel_steps_left, 50)


func test_repellent_is_saved_with_the_game() -> void:
	state.repel_steps_left = 42
	var copy := GameState.from_dict(JSON.parse_string(JSON.stringify(state.to_dict())))
	assert_eq(copy.repel_steps_left, 42)
