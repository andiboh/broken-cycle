# Tests for the bridge between the playthrough and battles: who fights,
# and HP that carry over from one fight to the next.
extends GutTest

var state: GameState
var database: GameDatabase
var encounter: BattleSetup


func before_each() -> void:
	state = GameState.new()
	state.add_member(&"nemo")
	database = GameDatabase.load_from()
	encounter = BattleSetup.new()
	encounter.enemies.append(database.get_enemy(&"corrupted_beast"))


func test_empty_party_means_the_current_team() -> void:
	var setup := BattleParty.prepare(encounter, state, database)
	assert_eq(setup.party.size(), 1)
	assert_eq(setup.party[0].id, &"nemo")
	assert_true(encounter.party.is_empty(), "The data file is not changed.")


func test_a_fixed_party_is_kept() -> void:
	var fixed: BattleSetup = load("res://data/battles/test_battle.tres")
	assert_eq(BattleParty.prepare(fixed, state, database), fixed)


func test_hp_carry_over_after_a_win() -> void:
	var battle := Battle.new(BattleParty.prepare(encounter, state, database))
	var nemo := battle.find(&"nemo")
	nemo.hp = 50
	BattleParty.store_hp(battle, state)
	assert_eq(state.find_member(&"nemo").current_hp, 50)

	var next := Battle.new(BattleParty.prepare(encounter, state, database))
	BattleParty.apply_hp(next, state)
	assert_eq(next.find(&"nemo").hp, 50)


func test_full_hp_is_stored_as_full() -> void:
	var battle := Battle.new(BattleParty.prepare(encounter, state, database))
	BattleParty.store_hp(battle, state)
	assert_eq(state.find_member(&"nemo").current_hp, -1)


func test_knocked_out_members_get_up_with_1_hp() -> void:
	var battle := Battle.new(BattleParty.prepare(encounter, state, database))
	battle.find(&"nemo").hp = 0
	BattleParty.store_hp(battle, state)
	assert_eq(state.find_member(&"nemo").current_hp, 1)


func test_heal_party_restores_everyone() -> void:
	state.find_member(&"nemo").current_hp = 12
	state.heal_party()
	assert_eq(state.find_member(&"nemo").current_hp, -1)


# --- Levels and experience (PR 14) ----------------------------------------

func test_the_team_fights_at_its_level() -> void:
	state.find_member(&"nemo").level = 5
	var setup := BattleParty.prepare(encounter, state, database)
	var expected := Progression.stats_at_level(database.get_character(&"nemo"), 5)
	assert_eq(setup.party[0].base_stats.max_hp, expected.max_hp)


func _won_battle() -> Battle:
	var battle := Battle.new(BattleParty.prepare(encounter, state, database))
	for enemy in battle.alive_on_team(Combatant.Team.ENEMY):
		enemy.hp = 0
	return battle


func test_experience_is_the_sum_of_the_enemies() -> void:
	encounter.enemies.append(database.get_enemy(&"corrupted_beast"))
	var expected := database.get_enemy(&"corrupted_beast").experience * 2
	assert_eq(BattleParty.experience_reward(_won_battle(), database), expected)


func test_fighters_get_everything_the_bench_75_percent() -> void:
	state.add_member(&"bram")
	state.add_member(&"lin")
	var fighters: Array[StringName] = [&"nemo", &"bram"]
	state.set_active(fighters)
	var battle := _won_battle()
	battle.find(&"bram").hp = 0  # knocked out still counts as fighting
	var total := BattleParty.experience_reward(battle, database)
	BattleParty.award_experience(battle, state, database)
	assert_eq(state.find_member(&"nemo").experience, total)
	assert_eq(state.find_member(&"bram").experience, total)
	assert_eq(state.find_member(&"lin").experience, int(total * 0.75))


func test_report_tells_who_levelled_up() -> void:
	state.find_member(&"nemo").experience = Progression.experience_to_next_level(1) - 1
	var report := BattleParty.award_experience(_won_battle(), state, database)
	assert_eq(report[0].id, &"nemo")
	assert_eq(report[0].levels_gained, 1)
	assert_eq(report[0].level, 2)


# --- Bench and transformation bar (PR 19) ------------------------------------

func test_members_not_in_the_team_wait_on_the_bench() -> void:
	state.add_member(&"bram")
	state.add_member(&"lin")
	state.set_active([&"lin", &"nemo"] as Array[StringName])
	var setup := BattleParty.prepare(encounter, state, database)
	assert_eq(setup.party.size(), 2)
	assert_eq(setup.party[0].id, &"lin", "The order of the active team.")
	assert_eq(setup.bench.size(), 1)
	assert_eq(setup.bench[0].id, &"bram")


func test_bench_members_bring_their_wounds() -> void:
	state.add_member(&"bram")
	state.add_member(&"lin")
	state.set_active([&"nemo", &"lin"] as Array[StringName])
	state.find_member(&"bram").current_hp = 20
	var battle := Battle.new(BattleParty.prepare(encounter, state, database))
	BattleParty.apply_hp(battle, state)
	assert_eq(battle.bench[0].hp, 20)


func test_lin_form_is_locked_until_the_shrine() -> void:
	state.add_member(&"lin")
	var battle := Battle.new(BattleParty.prepare(encounter, state, database))
	assert_false(battle.find(&"lin").has_transformation())
	state.find_member(&"lin").shrine_level = 1
	battle = Battle.new(BattleParty.prepare(encounter, state, database))
	assert_true(battle.find(&"lin").has_transformation())


func test_the_transformation_bar_carries_over() -> void:
	state.add_member(&"lin")
	var lin_state := state.find_member(&"lin")
	lin_state.shrine_level = 1
	lin_state.transformation_charge = 40
	var battle := Battle.new(BattleParty.prepare(encounter, state, database))
	var lin := battle.find(&"lin")
	assert_eq(lin.transformation_charge, 40)
	lin.transformation_charge = 75
	BattleParty.store_transformation(battle, state)
	assert_eq(lin_state.transformation_charge, 75)


# Only the fragments the member OFFERED count, not the ones in the bag.
func test_offered_fragments_reach_the_battle() -> void:
	state.add_member(&"lin")
	state.transformation_fragments = 3
	state.find_member(&"lin").offered_fragments = 2
	var battle := Battle.new(BattleParty.prepare(encounter, state, database))
	assert_eq(battle.find(&"lin").offered_fragments, 2)


# A member walking alone (a shrine trial) fights alone: nobody else in the
# field and nobody on the bench to swap in.
func test_a_member_alone_fights_alone() -> void:
	state.add_member(&"bram")
	state.add_member(&"lin")
	assert_true(state.set_solo(&"lin"))
	var setup := BattleParty.prepare(encounter, state, database)
	assert_eq(setup.party.size(), 1)
	assert_eq(setup.party[0].id, &"lin")
	assert_true(setup.bench.is_empty(), "No one to swap in.")
	state.set_solo(&"")
	assert_eq(BattleParty.prepare(encounter, state, database).party.size(), 3, "Together again.")
