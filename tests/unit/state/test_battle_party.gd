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
