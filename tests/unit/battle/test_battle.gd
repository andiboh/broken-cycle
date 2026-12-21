# Tests for a whole battle, played turn by turn with no graphics at all.
extends GutTest

const H := preload("res://tests/unit/battle/battle_test_helpers.gd")


func before_each() -> void:
	GameBalance.use(GameBalance.new())


func after_all() -> void:
	GameBalance.use(null)


func _party(members: Array[CharacterData]) -> Array[CharacterData]:
	return members


func _enemies(foes: Array[EnemyData]) -> Array[EnemyData]:
	return foes


# Plays the battle until it ends: party members always attack the first
# enemy still standing, enemies use their AI. Gives up after max_turns.
func _auto_play(battle: Battle, max_turns: int = 200) -> void:
	for i in max_turns:
		if battle.is_over():
			return
		if battle.is_party_turn():
			var actor := battle.current_actor()
			var target := battle.alive_on_team(Combatant.Team.ENEMY)[0]
			battle.use_skill(actor.skills[0], target)
		else:
			battle.run_enemy_turn()


func test_start_announces_the_first_turn() -> void:
	var battle := Battle.new(H.setup(
		_party([H.hero(&"lin", 100, 10, 20)]),
		_enemies([H.foe(&"beast", 100, 10, 10)])))
	watch_signals(battle)
	battle.start()
	assert_signal_emitted(battle, "battle_started")
	assert_signal_emitted_with_parameters(battle, "turn_started", [battle.find(&"lin")])
	assert_signal_emitted(battle, "timeline_changed")


func test_enemies_of_the_same_type_get_different_ids() -> void:
	var beast := H.foe(&"beast", 100, 10, 10)
	var battle := Battle.new(H.setup(_party([H.hero(&"lin", 100, 10, 20)]), _enemies([beast, beast])))
	assert_not_null(battle.find(&"beast_1"))
	assert_not_null(battle.find(&"beast_2"))


func test_attack_deals_damage() -> void:
	var battle := Battle.new(H.setup(
		_party([H.hero(&"bram", 100, 10, 20)]),
		_enemies([H.foe(&"beast", 100, 10, 10)])))
	battle.start()
	var beast := battle.find(&"beast_1")
	watch_signals(battle)
	battle.use_skill(battle.current_actor().skills[0], beast)
	assert_eq(beast.hp, 80) # power 10 + attack 10, no defense
	assert_signal_emitted_with_parameters(battle, "damage_dealt", [beast, 20])


func test_cannot_attack_an_ally() -> void:
	var battle := Battle.new(H.setup(
		_party([H.hero(&"bram", 100, 10, 20), H.hero(&"lin", 100, 10, 5)]),
		_enemies([H.foe(&"beast", 100, 10, 10)])))
	battle.start()
	var lin := battle.find(&"lin")
	assert_false(battle.use_skill(battle.current_actor().skills[0], lin))
	assert_eq(lin.hp, 100)


func test_breaking_the_guard_staggers_the_enemy() -> void:
	var battle := Battle.new(H.setup(
		_party([H.hero(&"lin", 1000, 1, 100)]), # very fast: many turns in a row
		_enemies([H.foe(&"beast", 1000, 1, 1, 2)]))) # guard of 2
	battle.start()
	var beast := battle.find(&"beast_1")
	watch_signals(battle)
	battle.use_skill(battle.current_actor().skills[0], beast)
	assert_false(beast.is_staggered)
	battle.use_skill(battle.current_actor().skills[0], beast)
	assert_true(beast.is_staggered)
	assert_eq(beast.guard, 0)
	assert_signal_emitted_with_parameters(battle, "staggered", [beast])


func test_staggered_enemy_loses_its_next_turn_and_recovers() -> void:
	var battle := Battle.new(H.setup(
		_party([H.hero(&"lin", 1000, 1, 10)]),
		_enemies([H.foe(&"beast", 1000, 1, 10, 1)])))
	battle.start()
	var lin := battle.find(&"lin")
	var beast := battle.find(&"beast_1")
	watch_signals(battle)
	battle.use_skill(lin.skills[0], beast) # guard 1 -> 0: staggered
	# Same speed, so the beast would act now: instead it recovers and Lin goes again.
	assert_eq(battle.current_actor(), lin)
	assert_false(beast.is_staggered)
	assert_eq(beast.guard, beast.max_guard)
	assert_signal_emitted_with_parameters(battle, "recovered", [beast])


func test_party_wins_when_all_enemies_fall() -> void:
	var battle := Battle.new(H.setup(
		_party([H.hero(&"bram", 100, 50, 20)]),
		_enemies([H.foe(&"beast", 50, 1, 10)])))
	watch_signals(battle)
	battle.start()
	_auto_play(battle)
	assert_eq(battle.result, Battle.Result.VICTORY)
	assert_signal_emitted_with_parameters(battle, "battle_ended", [Battle.Result.VICTORY])
	assert_signal_emitted(battle, "combatant_defeated")


func test_party_loses_when_everyone_falls() -> void:
	var battle := Battle.new(H.setup(
		_party([H.hero(&"lin", 10, 1, 5)]),
		_enemies([H.foe(&"beast", 1000, 50, 20)])))
	battle.start()
	_auto_play(battle)
	assert_eq(battle.result, Battle.Result.DEFEAT)


func test_fallen_fighters_leave_the_timeline() -> void:
	var battle := Battle.new(H.setup(
		_party([H.hero(&"bram", 100, 50, 20)]),
		_enemies([H.foe(&"weak", 10, 1, 10), H.foe(&"strong", 1000, 1, 10)])))
	battle.start()
	var weak := battle.find(&"weak_1")
	battle.use_skill(battle.current_actor().skills[0], weak)
	assert_false(weak.is_alive())
	assert_false(battle.upcoming_turns(10).has(weak))


func test_no_actions_after_the_battle_ends() -> void:
	var battle := Battle.new(H.setup(
		_party([H.hero(&"bram", 100, 50, 20)]),
		_enemies([H.foe(&"beast", 10, 1, 10)])))
	battle.start()
	var beast := battle.find(&"beast_1")
	battle.use_skill(battle.current_actor().skills[0], beast)
	assert_true(battle.is_over())
	assert_false(battle.use_skill(beast.skills[0], beast))


# --- Scripted defeat (the fight against Vesh at the end of the demo) -----

func _vesh_battle() -> Battle:
	var setup := H.setup(
		_party([H.hero(&"nemo", 100, 10, 10), H.hero(&"bram", 100, 10, 10), H.hero(&"lin", 100, 10, 10)]),
		_enemies([H.foe(&"vesh", 300, 80, 30)]))
	setup.is_scripted_defeat = true
	setup.survivor_ids = [&"nemo"]
	return Battle.new(setup)


func test_scripted_defeat_ends_when_only_nemo_stands() -> void:
	var battle := _vesh_battle()
	watch_signals(battle)
	battle.start()
	_auto_play(battle)
	assert_eq(battle.result, Battle.Result.SCRIPTED_END)
	assert_signal_emitted_with_parameters(battle, "battle_ended", [Battle.Result.SCRIPTED_END])
	assert_true(battle.find(&"nemo").is_alive(), "Nemo must still be standing.")
	assert_false(battle.find(&"bram").is_alive())
	assert_false(battle.find(&"lin").is_alive())


func test_scripted_defeat_is_never_a_game_over() -> void:
	var battle := _vesh_battle()
	battle.start()
	_auto_play(battle)
	assert_ne(battle.result, Battle.Result.DEFEAT)


# Vesh's storm grows at every turn he takes, so the fight always ends.
func test_enemy_damage_can_grow_turn_after_turn() -> void:
	var setup := H.setup(_party([H.hero(&"nemo", 1000, 10, 10)]), _enemies([H.foe(&"vesh", 300, 80, 10)]))
	setup.enemy_damage_growth = 0.5
	var battle := Battle.new(setup)
	var hits: Array[int] = []
	battle.damage_dealt.connect(func(target: Combatant, amount: int):
		if target.team == Combatant.Team.PARTY:
			hits.append(amount))
	battle.start()
	while hits.size() < 3:
		if battle.is_party_turn():
			battle.use_skill(battle.current_actor().skills[0], battle.find(&"vesh_1"))
		else:
			battle.run_enemy_turn()
	assert_eq(hits, [90, 135, 180] as Array[int])


func test_scripted_defeat_cannot_be_won() -> void:
	var battle := _vesh_battle()
	var vesh := battle.find(&"vesh_1")
	vesh.hp = 1 # even at 1 HP...
	battle.start()
	_auto_play(battle)
	assert_eq(vesh.hp, 1, "...Vesh can't be defeated.")
	assert_eq(battle.result, Battle.Result.SCRIPTED_END)
