# Tests for the inn: paying for a night heals the whole party.
extends GutTest

var state: GameState


func before_each() -> void:
	state = GameState.new()
	for id in [&"nemo", &"bram", &"lin"]:
		state.add_member(id)
		state.find_member(id).current_hp = 5


func test_a_night_costs_scales_and_heals_everyone() -> void:
	state.inventory.add_scales(50)
	assert_true(Inn.rest(state, 20))
	assert_eq(state.inventory.scales, 30)
	for member in state.members:
		assert_eq(member.current_hp, -1, "%s back to full." % member.id)


func test_without_enough_scales_nothing_changes() -> void:
	state.inventory.add_scales(10)
	assert_false(Inn.can_rest(state, 20))
	assert_false(Inn.rest(state, 20))
	assert_eq(state.inventory.scales, 10)
	for member in state.members:
		assert_eq(member.current_hp, 5)


func test_the_bench_sleeps_too() -> void:
	state.inventory.add_scales(20)
	var only_nemo: Array[StringName] = [&"nemo"]
	assert_true(state.set_active(only_nemo))
	Inn.rest(state, 20)
	assert_eq(state.find_member(&"lin").current_hp, -1)
