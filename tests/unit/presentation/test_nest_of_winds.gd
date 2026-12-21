# Chapter I, sixth segment: the Nest of Winds, Lin's shrine on top of the
# ridge. This first step checks the map: the way up from the tunnel, the
# arrival scene where Lin goes on alone while Nemo and Bram wait at the
# threshold, and the way back that stays closed during the trial.
extends GutTest

const NestFile := preload("res://presentation/exploration/maps/nest_of_winds.tscn")

var _saved_state: GameState
var _saved_saves: SaveSystem


func before_each() -> void:
	_saved_state = Game.state
	_saved_saves = Game.saves
	Game.state = GameState.from_new_game(load(Game.NEW_GAME_PATH))
	Game.state.add_member(&"bram")
	Game.state.add_member(&"lin")
	for flag in [&"brothers_joined", &"seen_tunnel_intro", &"beat_stormfang_wolf"]:
		Game.state.set_flag(flag)
	Game.saves = SaveSystem.new("user://test_saves")
	Game.saves.delete_save(Game.AUTOSAVE_SLOT)
	Game.scene_changes_enabled = false
	Game.requested_scene = ""
	Game.clear_arrival()


func after_each() -> void:
	Game.pending_battle = null
	Game.clear_paused_cutscene()
	Game.scene_changes_enabled = true
	Game.requested_scene = ""
	Game.clear_arrival()
	Game.saves.delete_save(Game.AUTOSAVE_SLOT)
	Game.saves = _saved_saves
	Game.state = _saved_state


func _open() -> Node2D:
	var map: Node2D = NestFile.instantiate()
	add_child_autofree(map)
	await wait_frames(2)
	return map


func _play_cutscene(map: Node2D, timeout: float = 30.0) -> void:
	await wait_until(func():
		if map.dialogue_runner.is_running():
			map.dialogue_runner.advance()
		return not map.cutscene_runner.is_running() or Game.pending_battle != null, timeout)


func _walk_through(map: Node2D, exit_name: String) -> String:
	map.exits_ready = true
	var exit: MapExit = map.get_node(exit_name)
	exit.player_entered.emit(exit)
	await wait_until(func(): return Game.requested_scene != "", 2.0)
	return Game.requested_scene


func test_the_nest_is_a_known_place() -> void:
	Game.state.set_flag(&"lin_trial_started")
	assert_true(Game.LOCATION_SCENES.has(&"nest_of_winds"))
	var map: Node2D = await _open()
	assert_eq(map.location_id, &"nest_of_winds")
	assert_not_null(map.find_entry(&"from_tunnel"))


func test_arriving_lin_goes_on_alone() -> void:
	Game.arrival_entry = &"from_tunnel"
	var map: Node2D = await _open()
	assert_true(map.cutscene_runner.is_running(), "The arrival plays by itself.")
	assert_eq(map.cutscene_runner.cutscene.id, &"nest_arrival")
	await _play_cutscene(map)
	assert_true(Game.state.has_flag(&"lin_trial_started"))
	assert_eq(Game.state.solo_member_id, &"lin")
	assert_eq(map.player.actor_id, &"lin", "The player walks with Lin.")
	assert_eq(map.player.position, map.get_node("LinArrival").position, "Lin's place at the threshold.")
	assert_false(map.get_node("LinArrival").is_present())
	assert_false(map.get_node("BramArrival").is_present())
	assert_true(map.get_node("NemoWaiting").is_present(), "Nemo waits.")
	assert_true(map.get_node("BramWaiting").is_present(), "Bram waits.")
	assert_true(map.player.can_move)


func test_the_arrival_plays_once() -> void:
	Game.state.set_flag(&"lin_trial_started")
	Game.state.set_solo(&"lin")
	var map: Node2D = await _open()
	assert_false(map.cutscene_runner.is_running())
	assert_eq(map.player.actor_id, &"lin", "Loading a save in the trial: still Lin alone.")


func test_no_way_back_during_the_trial() -> void:
	Game.state.set_flag(&"lin_trial_started")
	Game.state.set_solo(&"lin")
	var map: Node2D = await _open()
	var south: MapExit = map.get_node("ExitSouth")
	assert_false(south.is_open(Game.state))
	map.exits_ready = true
	south.player_entered.emit(south)
	assert_eq(map.cutscene_runner.cutscene.id, &"nest_trial_not_done")
	await _play_cutscene(map)
	assert_eq(Game.requested_scene, "", "Lin stays.")


func test_together_the_way_back_leads_to_the_tunnel() -> void:
	Game.state.set_flag(&"lin_trial_started")
	var map: Node2D = await _open()
	assert_eq(await _walk_through(map, "ExitSouth"), Game.LOCATION_SCENES[&"whispering_tunnel_hall"])
	assert_eq(Game.arrival_entry, &"from_shrine")


func test_the_ones_waiting_talk() -> void:
	Game.state.set_flag(&"lin_trial_started")
	Game.state.set_solo(&"lin")
	var map: Node2D = await _open()
	for name in ["NemoWaiting", "BramWaiting"]:
		var npc: FieldNpc = map.get_node(name)
		assert_not_null(npc.get_dialogue(Game.state), name)


# --- The trial --------------------------------------------------------------------

const TRIAL := "res://data/battles/chapter_1/nest_trial_echo.tres"


# Lin alone in the trial, at the level he has around here.
func _lin_alone(level: int) -> void:
	Game.state.set_flag(&"lin_trial_started")
	Game.state.set_solo(&"lin")
	Game.state.find_member(&"lin").level = level
	# The fragment the Stormfang Wolf left in the bag.
	Game.state.transformation_fragments = 1


# Plays the battle simply: Lin attacks, and uses Double Strike when he can.
func _fight_pending_battle() -> Battle:
	var setup := BattleParty.prepare(Game.pending_battle, Game.state, Game.database)
	var battle := Battle.new(setup)
	battle.start()
	var guard := 0
	while not battle.is_over() and guard < 500:
		guard += 1
		if battle.is_party_turn():
			var actor := battle.current_actor()
			var skill: SkillData = actor.skills[0]
			for s in actor.skills:
				if s.id == &"lin_double_strike" and battle.can_use_skill(s):
					skill = s
			battle.use_skill(skill, battle.alive_on_team(Combatant.Team.ENEMY)[0])
		else:
			battle.run_enemy_turn()
	return battle


func test_the_trial_lin_against_his_echo() -> void:
	_lin_alone(8)
	var map: Node2D = await _open()
	var trigger: CutsceneTrigger = map.get_node("TrialTrigger")
	map.play_cutscene(trigger.cutscene)
	assert_eq(map.cutscene_runner.cutscene.id, &"nest_trial")
	await _play_cutscene(map)
	assert_true(map.get_node("WindDragon").is_present(), "The dragon shows itself as a shape of wind.")
	assert_eq(Game.pending_battle.resource_path, TRIAL)
	assert_true(Game.can_retry(), "A story battle: Retry on Game Over.")
	var setup := BattleParty.prepare(Game.pending_battle, Game.state, Game.database)
	assert_eq(setup.party.size(), 1, "Lin fights alone.")
	assert_eq(setup.party[0].id, &"lin")
	assert_true(setup.bench.is_empty())

	var battle := _fight_pending_battle()
	assert_eq(battle.result, Battle.Result.VICTORY)
	Game.reward_victory(battle)
	Game.finish_battle(battle)
	var again: Node2D = await _open()
	assert_true(again.cutscene_runner.is_running(), "The scene goes on after the battle.")
	await _play_cutscene(again)
	assert_true(Game.state.has_flag(&"lin_trial_won"))
	assert_false(again.get_node("LinEcho").is_present(), "The echo is gone.")
	assert_false(again.get_node("WindDragon").is_present(), "The dragon fades back into the wind.")
	assert_false(trigger.cutscene.is_available(Game.state), "Only once.")

	# The offering: the Wolf's fragment gives birth to the Wind Form.
	var lin := Game.state.find_member(&"lin")
	assert_eq(Game.state.transformation_fragments, 0, "The fragment left the bag.")
	assert_eq(lin.offered_fragments, 1)
	assert_eq(lin.shrine_level, 1, "The Wind Form is unlocked.")
	var sheet := Progression.current_character(Game.database.get_character(&"lin"), lin, Game.database)
	sheet.offered_fragments = lin.offered_fragments
	assert_eq(BattleRules.form_turns(Combatant.from_character(sheet)), 3, "The form is born with 3 turns.")

	# The reunion at the threshold: Nemo leads again, the party is together.
	assert_eq(Game.state.solo_member_id, &"")
	assert_eq(again.player.actor_id, &"nemo")
	assert_true(Game.state.has_flag(&"lin_trial_done"))
	for waiting in ["NemoWaiting", "BramWaiting", "LinBack"]:
		assert_false(again.get_node(waiting).is_present(), "%s walks with the player now." % waiting)
	Game.requested_scene = ""
	assert_eq(await _walk_through(again, "ExitSouth"), Game.LOCATION_SCENES[&"whispering_tunnel_hall"], "The way back is open.")


# The echo fights like Lin: same element, his Double Strike.
func test_the_echo_is_lin_s_own_wind() -> void:
	var echo: EnemyData = load("res://data/enemies/echo_of_the_mark.tres")
	var lin: CharacterData = Game.database.get_character(&"lin")
	assert_eq(echo.element, lin.element)
	assert_eq(echo.skills[0].name_key, lin.skills[1].name_key, "His Double Strike.")


# A fair trial: Lin wins it at the level he has here, but not with no effort
# (the echo is not a pushover at a much lower level).
func test_the_trial_is_fair() -> void:
	for level in [7, 9]:
		Game.pending_battle = load(TRIAL)
		_lin_alone(level)
		assert_eq(_fight_pending_battle().result, Battle.Result.VICTORY, "Level %d" % level)
	Game.pending_battle = load(TRIAL)
	_lin_alone(2)
	assert_ne(_fight_pending_battle().result, Battle.Result.VICTORY, "Too weak at level 2.")
