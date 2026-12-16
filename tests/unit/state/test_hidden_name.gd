# Names given by the story: Nemo is "???" until Bram names him in Brenna.
extends GutTest


func _nemo() -> CharacterData:
	var data := CharacterData.new()
	data.id = &"nemo"
	data.name_key = "CHAR_NEMO_NAME"
	data.hidden_name_key = "CHAR_UNKNOWN_NAME"
	data.name_revealed_flag = &"nemo_named"
	return data


func test_the_name_is_hidden_until_the_flag() -> void:
	var state := GameState.new()
	assert_eq(_nemo().name_key_for(state), "CHAR_UNKNOWN_NAME")
	state.set_flag(&"nemo_named")
	assert_eq(_nemo().name_key_for(state), "CHAR_NEMO_NAME")


func test_characters_without_a_hidden_name_always_show_theirs() -> void:
	var lin := CharacterData.new()
	lin.name_key = "CHAR_LIN_NAME"
	assert_eq(lin.name_key_for(GameState.new()), "CHAR_LIN_NAME")


func test_the_real_nemo_starts_nameless() -> void:
	var nemo: CharacterData = load("res://data/characters/nemo.tres")
	assert_eq(nemo.name_key_for(GameState.new()), "CHAR_UNKNOWN_NAME")


func test_in_battle_nemo_is_nameless_before_brenna() -> void:
	var state := GameState.new()
	state.add_member(&"nemo")
	var setup := BattleParty.prepare(BattleSetup.new(), state, GameDatabase.load_from())
	assert_eq(setup.party[0].name_key, "CHAR_UNKNOWN_NAME")
	state.set_flag(&"nemo_named")
	setup = BattleParty.prepare(BattleSetup.new(), state, GameDatabase.load_from())
	assert_eq(setup.party[0].name_key, "CHAR_NEMO_NAME")
