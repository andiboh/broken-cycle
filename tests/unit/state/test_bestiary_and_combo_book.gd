# The bestiary (weaknesses found) and the Combo Book are part of the save.
extends GutTest


func test_bestiary_remembers_per_enemy_type() -> void:
	var bestiary := Bestiary.new()
	bestiary.record(&"beast", Element.Type.WIND, BattleRules.Matchup.WEAK)
	assert_eq(bestiary.known_matchup(&"beast", Element.Type.WIND), BattleRules.Matchup.WEAK)
	assert_false(bestiary.is_known(&"wolf", Element.Type.WIND))


func test_hits_without_element_are_not_written() -> void:
	var bestiary := Bestiary.new()
	bestiary.record(&"beast", Element.Type.NONE, BattleRules.Matchup.NEUTRAL)
	assert_eq(bestiary.to_dict(), {})


func test_bestiary_survives_a_save() -> void:
	var bestiary := Bestiary.new()
	bestiary.record(&"beast", Element.Type.WIND, BattleRules.Matchup.WEAK)
	bestiary.record(&"beast", Element.Type.FIRE, BattleRules.Matchup.NEUTRAL)
	var data := bestiary.to_dict()
	assert_eq(data, {"beast": {"WIND": "WEAK", "FIRE": "NEUTRAL"}}, "Saved by name, not by number.")
	var loaded := Bestiary.from_dict(JSON.parse_string(JSON.stringify(data)))
	assert_eq(loaded.known_matchup(&"beast", Element.Type.WIND), BattleRules.Matchup.WEAK)
	assert_eq(loaded.known_matchup(&"beast", Element.Type.FIRE), BattleRules.Matchup.NEUTRAL)


func test_combo_book_says_new_only_once() -> void:
	var book := ComboBook.new()
	assert_true(book.discover(&"lin_twin_gale"))
	assert_false(book.discover(&"lin_twin_gale"))
	assert_true(book.has(&"lin_twin_gale"))


func test_game_state_saves_both() -> void:
	var state := GameState.new()
	state.bestiary.record(&"corrupted_beast", Element.Type.WIND, BattleRules.Matchup.WEAK)
	state.combo_book.discover(&"lin_twin_gale")
	var loaded := GameState.from_dict(JSON.parse_string(JSON.stringify(state.to_dict())))
	assert_eq(loaded.bestiary.known_matchup(&"corrupted_beast", Element.Type.WIND), BattleRules.Matchup.WEAK)
	assert_true(loaded.combo_book.has(&"lin_twin_gale"))


func test_an_old_save_without_them_still_loads() -> void:
	var loaded := GameState.from_dict({"save_version": 3})
	assert_eq(loaded.bestiary.to_dict(), {})
	assert_true(loaded.combo_book.discovered().is_empty())
