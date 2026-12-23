# Tests for FragmentRules: offering fragments to a dragon.
extends GutTest

var state: GameState
var balance: GameBalance


func before_each() -> void:
	state = GameState.new()
	state.add_member(&"lin")
	balance = GameBalance.new()
	balance.fragment_step_extra_turns = [1, 1, 0, 1, 1]


func test_the_first_offering_gives_birth_to_the_form() -> void:
	state.transformation_fragments = 1
	assert_true(FragmentRules.offer(state, &"lin"))
	var lin := state.find_member(&"lin")
	assert_eq(state.transformation_fragments, 0, "The fragment left the bag.")
	assert_eq(lin.offered_fragments, 1)
	assert_eq(lin.shrine_level, 1, "The dragon form is unlocked.")
	assert_eq(lin.transformation_charge, GameBalance.current().transformation_bar_max,
		"Ready to be tried in the next battle.")


func test_later_offerings_do_not_fill_the_bar() -> void:
	var lin := state.find_member(&"lin")
	lin.offered_fragments = 1
	lin.transformation_charge = 20
	state.transformation_fragments = 1
	assert_true(FragmentRules.offer(state, &"lin"))
	assert_eq(lin.transformation_charge, 20)


func test_nothing_to_offer_with_an_empty_bag() -> void:
	assert_false(FragmentRules.can_offer(state, &"lin"))
	assert_false(FragmentRules.offer(state, &"lin"))
	assert_eq(state.find_member(&"lin").offered_fragments, 0)


func test_only_party_members_can_offer() -> void:
	state.transformation_fragments = 1
	assert_false(FragmentRules.offer(state, &"vesh"))
	assert_eq(state.transformation_fragments, 1)


func test_the_last_step_needs_a_pure_fragment() -> void:
	var lin := state.find_member(&"lin")
	lin.offered_fragments = FragmentRules.MAX_OFFERINGS - 1
	state.transformation_fragments = 3
	assert_eq(FragmentRules.next_kind(lin), FragmentRules.Kind.PURE)
	assert_false(FragmentRules.offer(state, &"lin"), "A normal one is not enough.")
	state.pure_fragments = 1
	assert_true(FragmentRules.offer(state, &"lin"))
	assert_eq(state.pure_fragments, 0)
	assert_eq(state.transformation_fragments, 3, "The normal ones stay in the bag.")


func test_the_ladder_ends() -> void:
	var lin := state.find_member(&"lin")
	lin.offered_fragments = FragmentRules.MAX_OFFERINGS
	state.transformation_fragments = 1
	state.pure_fragments = 1
	assert_eq(FragmentRules.next_kind(lin), FragmentRules.Kind.NONE)
	assert_false(FragmentRules.offer(state, &"lin"))


func test_extra_turns_climb_the_ladder() -> void:
	# 0 offered = no form; 1 = the form is born with the base turns.
	assert_eq(FragmentRules.extra_turns(0, balance), 0)
	assert_eq(FragmentRules.extra_turns(1, balance), 0)
	assert_eq(FragmentRules.extra_turns(2, balance), 1)
	assert_eq(FragmentRules.extra_turns(3, balance), 2)
	assert_eq(FragmentRules.extra_turns(4, balance), 2, "Step 3 is a skin.")
	assert_eq(FragmentRules.extra_turns(5, balance), 3)
	assert_eq(FragmentRules.extra_turns(6, balance), 4, "3 + 4 = 7 turns at the top.")
	assert_eq(FragmentRules.extra_turns(99, balance), 4)
