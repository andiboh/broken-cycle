# EncounterSystem: decides when a random encounter happens, and which one.
#
# The map calls take_step() every time the player moves one step. When it is
# time for a fight, the system announces it with `encounter_triggered` and
# returns the BattleSetup to play. It knows nothing about maps or sprites.
#
# A "step" is whatever the map decides: one tile, or a fixed distance.
class_name EncounterSystem
extends RefCounted

signal encounter_triggered(battle: BattleSetup)

var table: EncounterTable
var steps_taken: int = 0
var steps_until_encounter: int = 0

var _state: GameState
var _rng: RandomNumberGenerator


# `rng` can be given a fixed seed in tests, so "random" results repeat.
func _init(area_table: EncounterTable, game_state: GameState, rng := RandomNumberGenerator.new()) -> void:
	table = area_table
	_state = game_state
	_rng = rng
	_reset_counter()


# Called by the map for each step. Returns the battle to start, or null.
func take_step() -> BattleSetup:
	# While a repellent works, steps don't bring fights closer.
	if _state.repel_steps_left > 0:
		_state.repel_steps_left -= 1
		return null
	if table == null or table.entries.is_empty():
		return null

	steps_taken += 1
	if steps_taken < steps_until_encounter:
		return null

	_reset_counter()
	var battle := _pick_battle()
	encounter_triggered.emit(battle)
	return battle


# How many steps of protection a repellent gives is decided by the item.
func use_repellent(steps: int) -> void:
	_state.repel_steps_left = maxi(_state.repel_steps_left, steps)


func _reset_counter() -> void:
	steps_taken = 0
	if table != null:
		steps_until_encounter = _rng.randi_range(table.min_steps, maxi(table.min_steps, table.max_steps))


# Weighted random choice: imagine each entry as a slice of a wheel,
# as wide as its weight, and spin.
func _pick_battle() -> BattleSetup:
	var total := 0
	for entry in table.entries:
		total += maxi(entry.weight, 0)
	var roll := _rng.randi_range(1, maxi(total, 1))
	for entry in table.entries:
		roll -= maxi(entry.weight, 0)
		if roll <= 0:
			return entry.battle
	return table.entries[-1].battle
