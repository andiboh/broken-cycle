# Chapter I, the last fight: Vesh at the Nest of Winds. The party must lose,
# Nemo's power stops Vesh, and the chapter ends.
extends GutTest

const NestFile := preload("res://presentation/exploration/maps/nest_of_winds.tscn")
const VESH_BATTLE := "res://data/battles/chapter_1/nest_vesh.tres"
const PARTY: Array[StringName] = [&"nemo", &"bram", &"lin"]

var _saved_state: GameState
var _saved_saves: SaveSystem
# How many times Lin took his form in the last _fight().
var _lin_transformations: int


func before_each() -> void:
	_saved_state = Game.state
	_saved_saves = Game.saves
	Game.state = GameState.from_new_game(load(Game.NEW_GAME_PATH))
	Game.state.add_member(&"bram")
	Game.state.add_member(&"lin")
	for flag in [&"nemo_named", &"brothers_joined", &"beat_stormfang_wolf", &"lin_trial_started",
			&"lin_trial_won", &"lin_trial_done"]:
		Game.state.set_flag(flag)
	# The form is born at the shrine, right before Vesh: its bar is full.
	Game.state.transformation_fragments = 1
	FragmentRules.offer(Game.state, &"lin")
	_set_level(8)
	Game.saves = SaveSystem.new("user://test_vesh_saves")
	Game.saves.delete_save(Game.AUTOSAVE_SLOT)
	Game.scene_changes_enabled = false
	Game.requested_scene = ""
	Game.clear_arrival()


func after_each() -> void:
	Game.pending_battle = null
	Game.pending_narration = null
	Game.clear_paused_cutscene()
	Game.scene_changes_enabled = true
	Game.requested_scene = ""
	Game.clear_arrival()
	Game.saves.delete_save(Game.AUTOSAVE_SLOT)
	Game.saves = _saved_saves
	Game.state = _saved_state


func _set_level(level: int) -> void:
	for id in PARTY:
		Game.state.find_member(id).level = level


func _open() -> Node2D:
	var map: Node2D = NestFile.instantiate()
	add_child_autofree(map)
	await wait_frames(2)
	return map


func _play_cutscene(map: Node2D) -> void:
	await wait_until(func():
		if map.dialogue_runner.is_running():
			map.dialogue_runner.advance()
		return not map.cutscene_runner.is_running() or Game.pending_battle != null, 30.0)


# Plays the battle to its end. `careful` = everyone only defends, with
# Bram's Stone Shield always up: the longest the party can hold out.
func _fight(careful: bool = false) -> Battle:
	var battle := Battle.new(BattleParty.prepare(load(VESH_BATTLE), Game.state, Game.database))
	_lin_transformations = 0
	battle.transformed.connect(func(member: Combatant):
		if member.data_id == &"lin":
			_lin_transformations += 1)
	battle.start()
	var turns := 0
	while not battle.is_over() and turns < 400:
		turns += 1
		if not battle.is_party_turn():
			battle.run_enemy_turn()
			continue
		var actor := battle.current_actor()
		if careful:
			if actor.data_id == &"bram":
				battle.use_skill(actor.skills[1], null)
			else:
				battle.defend()
			continue
		battle.transform()
		var skill: SkillData = actor.skills[0]
		for s in actor.skills:
			if not s.targets_allies() and battle.can_use_skill(s):
				skill = s
		battle.use_skill(skill, battle.alive_on_team(Combatant.Team.ENEMY)[0])
	return battle


func test_vesh_waits_for_lin_s_trial() -> void:
	var map: Node2D = await _open()
	var scene: CutsceneData = map.get_node("VeshTrigger").cutscene
	assert_true(scene.is_available(Game.state))
	assert_false(scene.is_available(GameState.new()), "Not before the trial.")
	assert_false(map.get_node("Vesh").is_present(), "Nobody sees him coming.")


# The player can't walk around him: the zone goes from side to side.
func test_the_zone_covers_the_whole_way_down() -> void:
	var map: Node2D = await _open()
	var trigger: CutsceneTrigger = map.get_node("VeshTrigger")
	var shape: RectangleShape2D = trigger.get_node("Shape").shape
	assert_lte(trigger.position.x - shape.size.x / 2.0, 32.0)
	assert_gte(trigger.position.x + shape.size.x / 2.0, 608.0)


func test_the_whole_scene_to_the_end_of_the_chapter() -> void:
	var map: Node2D = await _open()
	map.play_cutscene(map.get_node("VeshTrigger").cutscene)
	await _play_cutscene(map)
	assert_true(map.get_node("Vesh").is_present())
	assert_eq(Game.pending_battle.resource_path, VESH_BATTLE)

	var battle := _fight()
	assert_eq(battle.result, Battle.Result.SCRIPTED_END, "Never a Game Over.")
	assert_true(battle.find(&"nemo").is_alive(), "Only Nemo stands.")
	assert_eq(battle.alive_on_team(Combatant.Team.PARTY).size(), 1)
	assert_eq(BattleParty.award_loot(battle, Game.state, Game.database).scales, 0, "No reward for losing.")
	Game.finish_battle(battle)

	var again: Node2D = await _open()
	assert_true(again.cutscene_runner.is_running(), "The scene goes on after the battle.")
	assert_true(again.get_node("Vesh").is_present())
	await _play_cutscene(again)
	assert_false(again.get_node("Vesh").is_present(), "Vesh is forced to leave.")
	assert_true(Game.state.has_flag(&"vesh_retreated"))
	for id in PARTY:
		assert_eq(Game.state.find_member(id).current_hp, -1, "%s is back on their feet." % id)
	assert_eq(Game.requested_scene, Game.NARRATION_SCENE)
	assert_eq(Game.pending_narration.id, &"chapter_1_end")
	assert_false(again.player.can_move, "The map is about to go.")

	# The automatic save remembers the end of the chapter.
	var saved := Game.saves.load_game(Game.AUTOSAVE_SLOT)
	assert_true(saved.has_flag(&"vesh_retreated"))
	assert_eq(saved.location, &"nest_of_winds")


# The party loses, but not in one blow: there is time to fight. And it
# loses even when it only defends (a fight that never ends would trap the
# player). Vesh must not look beaten before the scene either.
func test_the_fight_is_lost_at_any_level_of_the_demo() -> void:
	for level in [5, 8, 11, 14, 20]:
		_set_level(level)
		var battle := _fight()
		assert_gt(_lin_transformations, 0, "Level %d: the player sees the new form." % level)
		var vesh := battle.find(&"vesh_1")
		gut.p("Level %d: %d turns, Vesh %d HP left" % [level, battle.find(&"nemo").last_turn, vesh.hp])
		assert_eq(battle.result, Battle.Result.SCRIPTED_END, "Level %d" % level)
		# Level 20 is far beyond the demo: there it's enough that it ends.
		if level <= 14:
			assert_gt(vesh.hp, vesh.stats.max_hp / 5, "Level %d: Vesh is still strong." % level)
		assert_gt(battle.find(&"nemo").last_turn, 8, "Level %d: at least two rounds." % level)
		var careful := _fight(true)
		gut.p("  only defending: %d turns" % careful.find(&"nemo").last_turn)
		assert_eq(careful.result, Battle.Result.SCRIPTED_END, "Level %d, only defending" % level)
