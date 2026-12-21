# Tests for GameState: flags, party, and turning the state into data and back.
extends GutTest

var state: GameState


func before_each() -> void:
	state = GameState.new()


# --- Flags ---------------------------------------------------------------

func test_unknown_flag_returns_default() -> void:
	assert_false(state.has_flag(&"met_bram"))
	assert_eq(state.get_flag(&"met_bram"), false)
	assert_eq(state.get_flag(&"village_phase", 0), 0)


func test_set_flag_stores_and_announces() -> void:
	watch_signals(state)
	state.set_flag(&"met_bram")
	state.set_flag(&"village_phase", 2)
	assert_true(state.get_flag(&"met_bram"))
	assert_eq(state.get_flag(&"village_phase"), 2)
	assert_signal_emitted_with_parameters(state, "flag_changed", [&"village_phase", 2])


# --- Party ---------------------------------------------------------------

func test_new_members_fight_until_the_team_is_full() -> void:
	for id in [&"nemo", &"bram", &"lin", &"fourth"]:
		state.add_member(id)
	assert_eq(state.members.size(), 4)
	assert_eq(state.active_ids, [&"nemo", &"bram", &"lin"] as Array[StringName])


func test_adding_the_same_member_twice_does_nothing() -> void:
	state.add_member(&"bram")
	state.add_member(&"bram")
	assert_eq(state.members.size(), 1)


func test_set_active_accepts_a_valid_team() -> void:
	for id in [&"nemo", &"bram", &"lin", &"fourth"]:
		state.add_member(id)
	assert_true(state.set_active([&"fourth", &"nemo"] as Array[StringName]))
	assert_eq(state.active_ids, [&"fourth", &"nemo"] as Array[StringName])


func test_set_active_refuses_invalid_teams() -> void:
	for id in [&"nemo", &"bram", &"lin", &"fourth"]:
		state.add_member(id)
	var before := state.active_ids.duplicate()
	assert_false(state.set_active([] as Array[StringName]), "empty")
	assert_false(state.set_active([&"nemo", &"bram", &"lin", &"fourth"] as Array[StringName]), "too many")
	assert_false(state.set_active([&"nemo", &"stranger"] as Array[StringName]), "not in party")
	assert_false(state.set_active([&"nemo", &"nemo"] as Array[StringName]), "duplicate")
	assert_eq(state.active_ids, before)


func test_new_game_follows_the_data_file() -> void:
	var data := NewGameData.new()
	data.starting_party = [&"nemo"]
	data.starting_location = &"nameless_cave"
	var fresh := GameState.from_new_game(data)
	assert_eq(fresh.active_ids, [&"nemo"] as Array[StringName])
	assert_eq(fresh.location, &"nameless_cave")


func test_real_new_game_starts_with_nemo_alone() -> void:
	var fresh := GameState.from_new_game(load("res://data/new_game.tres"))
	assert_eq(fresh.active_ids, [&"nemo"] as Array[StringName])
	assert_not_null(GameDatabase.load_from().get_character(&"nemo"))


# --- To data and back ----------------------------------------------------

func test_round_trip_keeps_everything() -> void:
	state.add_member(&"nemo")
	state.add_member(&"bram")
	state.find_member(&"bram").level = 4
	state.find_member(&"bram").experience = 120
	state.find_member(&"bram").current_hp = 77
	state.set_flag(&"met_bram")
	state.set_flag(&"village_phase", 2)
	state.location = &"village"
	state.play_time_seconds = 61.5

	# Through real JSON text, as on disk.
	var text := JSON.stringify(state.to_dict())
	var copy := GameState.from_dict(JSON.parse_string(text))

	assert_eq(copy.active_ids, state.active_ids)
	assert_eq(copy.find_member(&"bram").level, 4)
	assert_eq(copy.find_member(&"bram").experience, 120)
	assert_eq(copy.find_member(&"bram").current_hp, 77)
	assert_true(copy.get_flag(&"met_bram"))
	assert_eq(int(copy.get_flag(&"village_phase")), 2)
	assert_eq(copy.location, &"village")
	assert_almost_eq(copy.play_time_seconds, 61.5, 0.001)


func test_round_trip_keeps_the_field_position() -> void:
	state.field_position = Vector2(120, 88)
	state.has_field_position = true
	var copy := GameState.from_dict(JSON.parse_string(JSON.stringify(state.to_dict())))
	assert_true(copy.has_field_position)
	assert_eq(copy.field_position, Vector2(120, 88))


func test_no_field_position_stays_empty() -> void:
	var copy := GameState.from_dict(JSON.parse_string(JSON.stringify(state.to_dict())))
	assert_false(copy.has_field_position)


func test_missing_fields_get_defaults() -> void:
	var copy := GameState.from_dict({})
	assert_eq(copy.members.size(), 0)
	assert_eq(copy.location, &"")
	assert_eq(copy.play_time_seconds, 0.0)


func test_round_trip_keeps_growth() -> void:
	var state := GameState.new()
	state.add_member(&"lin")
	var lin := state.find_member(&"lin")
	lin.level = 7
	lin.experience = 33
	lin.unlocked_nodes.append(&"lin_combo_light_blade")
	lin.shrine_level = 1
	lin.transformation_charge = 65
	var copy := GameState.from_dict(JSON.parse_string(JSON.stringify(state.to_dict())))
	var loaded := copy.find_member(&"lin")
	assert_eq(loaded.transformation_charge, 65, "The transformation bar is saved.")
	assert_eq(loaded.level, 7)
	assert_eq(loaded.experience, 33)
	assert_eq(loaded.unlocked_nodes, [&"lin_combo_light_blade"] as Array[StringName])
	assert_eq(loaded.shrine_level, 1)


func test_old_saves_without_a_tree_still_load() -> void:
	# A version 1 save has no unlocked_nodes and no shrine_level.
	var old := {"save_version": 1, "members": [{"id": "nemo", "level": 3, "experience": 5, "current_hp": -1}]}
	var member := GameState.from_dict(old).find_member(&"nemo")
	assert_eq(member.level, 3)
	assert_true(member.unlocked_nodes.is_empty())
	assert_eq(member.shrine_level, 0)
	assert_eq(member.transformation_charge, 0)


func test_real_new_game_starts_with_potions_and_scales() -> void:
	var fresh := GameState.from_new_game(load("res://data/new_game.tres"))
	assert_eq(fresh.inventory.count(&"potion"), 3)
	assert_eq(fresh.inventory.scales, 50)


func test_round_trip_keeps_the_bag_and_fragments() -> void:
	state.add_member(&"lin")
	state.inventory.add(&"potion", 5)
	state.inventory.add(&"pulsing_stone")
	state.inventory.add_scales(321)
	state.transformation_fragments = 2
	state.pure_fragments = 1
	state.find_member(&"lin").offered_fragments = 3
	state.find_member(&"lin").equipment[EquipmentData.Slot.WEAPON] = &"lin_wind_blade_epic"
	var copy := GameState.from_dict(JSON.parse_string(JSON.stringify(state.to_dict())))
	assert_eq(copy.inventory.count(&"potion"), 5)
	assert_eq(copy.inventory.count(&"pulsing_stone"), 1)
	assert_eq(copy.inventory.scales, 321)
	assert_eq(copy.transformation_fragments, 2)
	assert_eq(copy.pure_fragments, 1)
	assert_eq(copy.find_member(&"lin").offered_fragments, 3)
	assert_eq(copy.find_member(&"lin").equipment[EquipmentData.Slot.WEAPON], &"lin_wind_blade_epic")


func test_old_saves_without_a_bag_still_load() -> void:
	# A version 2 save has no inventory, fragments or equipment.
	var old := {"save_version": 2, "members": [{"id": "nemo", "level": 3}]}
	var copy := GameState.from_dict(old)
	assert_eq(copy.inventory.scales, 0)
	assert_true(copy.inventory.item_ids().is_empty())
	assert_eq(copy.transformation_fragments, 0)
	assert_true(copy.find_member(&"nemo").equipment.is_empty())


# --- Squad menu --------------------------------------------------------------

func _party_of_four() -> GameState:
	var state := GameState.new()
	for id in [&"nemo", &"bram", &"lin", &"fourth"]:
		state.add_member(id)
	return state


func test_toggle_moves_a_fighter_to_the_bench_and_back() -> void:
	var state := _party_of_four()
	assert_true(state.toggle_active(&"bram"))
	assert_false(state.active_ids.has(&"bram"))
	assert_true(state.toggle_active(&"fourth"))
	assert_true(state.toggle_active(&"fourth") and state.toggle_active(&"bram"))
	assert_true(state.active_ids.has(&"bram"))


func test_toggle_refuses_a_fourth_fighter() -> void:
	var state := _party_of_four()
	assert_false(state.toggle_active(&"fourth"), "Only 3 fight at the same time.")
	assert_eq(state.active_ids.size(), 3)


func test_toggle_refuses_to_bench_the_last_fighter() -> void:
	var state := GameState.new()
	state.add_member(&"nemo")
	assert_false(state.toggle_active(&"nemo"), "Someone must always fight.")
	assert_eq(state.active_ids, [&"nemo"] as Array[StringName])


func test_summary_for_the_save_screens() -> void:
	var state := _party_of_four()
	state.location = &"test_field"
	state.play_time_seconds = 125.0
	state.find_member(&"nemo").level = 4
	var summary := state.summary()
	assert_eq(summary.location, &"test_field")
	assert_eq(summary.leader_id, &"nemo")
	assert_eq(summary.leader_level, 4)
	assert_eq(summary.member_count, 4)
	assert_eq(summary.play_time_seconds, 125.0)


# --- Walking alone (shrine trials) ----------------------------------------------

func test_nemo_leads_unless_someone_walks_alone() -> void:
	var state := GameState.new()
	state.add_member(&"nemo")
	state.add_member(&"lin")
	assert_eq(state.field_leader(), &"nemo")
	assert_true(state.set_solo(&"lin"))
	assert_eq(state.field_leader(), &"lin")
	assert_true(state.set_solo(&""))
	assert_eq(state.field_leader(), &"nemo")


func test_only_a_member_can_walk_alone() -> void:
	var state := GameState.new()
	state.add_member(&"nemo")
	assert_false(state.set_solo(&"lin"), "Lin has not joined yet.")
	assert_eq(state.solo_member_id, &"")


func test_walking_alone_is_saved() -> void:
	var state := GameState.new()
	state.add_member(&"nemo")
	state.add_member(&"lin")
	state.set_solo(&"lin")
	var loaded := GameState.from_dict(JSON.parse_string(JSON.stringify(state.to_dict())))
	assert_eq(loaded.solo_member_id, &"lin")
	assert_eq(GameState.from_dict({"save_version": 5}).solo_member_id, &"", "Old saves: together.")
