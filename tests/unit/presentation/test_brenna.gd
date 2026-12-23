# Chapter I, second segment: Brenna, the village of Bram and Lin.
# The night of the Awakening, the soft gate of the square, the two battles
# of the attack, the night in the brothers' house and the morning after.
# The real Game autoload is used, with saves and scene changes sent to
# harmless places, and everything put back after each test.
extends GutTest

const BrennaFile := preload("res://presentation/exploration/maps/brenna.tscn")
const HouseFile := preload("res://presentation/exploration/maps/brenna_brothers_house.tscn")
const CaveFile := preload("res://presentation/exploration/maps/nameless_cave.tscn")
const AMBUSH := "res://data/battles/chapter_1/brenna_feast_ambush.tres"
const BRUTE := "res://data/battles/chapter_1/brenna_blackfrost_brute.tres"

var _saved_state: GameState
var _saved_saves: SaveSystem


func before_each() -> void:
	_saved_state = Game.state
	_saved_saves = Game.saves
	Game.state = GameState.from_new_game(load(Game.NEW_GAME_PATH))
	# Coming out of the cave, fragment in the bag.
	Game.state.set_flag(&"cave_awakened")
	Game.state.set_flag(&"got_shell_fragment")
	Game.state.location = &"brenna"
	Game.saves = SaveSystem.new("user://test_saves")
	Game.saves.delete_save(Game.AUTOSAVE_SLOT)
	Game.scene_changes_enabled = false
	Game.requested_scene = ""
	Game.pending_battle = null
	Game.clear_paused_cutscene()
	Game.clear_arrival()


func after_each() -> void:
	Game.scene_changes_enabled = true
	Game.requested_scene = ""
	Game.pending_battle = null
	Game.clear_paused_cutscene()
	Game.clear_arrival()
	Game.saves.delete_save(Game.AUTOSAVE_SLOT)
	Game.saves = _saved_saves
	Game.state = _saved_state


func _open(file: PackedScene) -> Node2D:
	var map: Node2D = file.instantiate()
	add_child_autofree(map)
	return map


# Plays the running cutscene to the end (or to a battle), closing each
# dialogue as it opens.
func _play_cutscene(map: Node2D, timeout: float = 30.0) -> void:
	await wait_until(func():
		if map.dialogue_runner.is_running():
			map.dialogue_runner.advance()
		return not map.cutscene_runner.is_running() or Game.pending_battle != null, timeout)


# Plays the battle that a cutscene asked for, simply: Nemo uses his spark
# when he has the combo points, everyone else attacks. Then back to the map.
func _win_pending_battle() -> Battle:
	var setup := BattleParty.prepare(Game.pending_battle, Game.state, Game.database)
	var battle := Battle.new(setup)
	battle.start()
	var guard := 0
	while not battle.is_over() and guard < 300:
		guard += 1
		if battle.is_party_turn():
			var actor := battle.current_actor()
			var skill: SkillData = actor.skills[0]
			for s in actor.skills:
				if s.id == &"nemo_primordial_spark" and battle.can_use_skill(s):
					skill = s
			battle.use_skill(skill, battle.alive_on_team(Combatant.Team.ENEMY)[0])
		else:
			battle.run_enemy_turn()
	Game.reward_victory(battle)
	Game.finish_battle(battle)
	return battle


func _flags(names: Array) -> void:
	for flag in names:
		Game.state.set_flag(flag)


func _node(map: Node, name: String) -> Node:
	return map.get_node(name)


func test_brenna_is_a_place_of_the_game() -> void:
	assert_eq(Game.LOCATION_SCENES[&"brenna"], BrennaFile.resource_path)
	assert_eq(Game.LOCATION_SCENES[&"brenna_brothers_house"], HouseFile.resource_path)


func test_the_cave_leads_to_brenna_through_the_meadow() -> void:
	var cave := _open(CaveFile)
	var exit: MapExit = cave.get_node("ExitToOutside")
	assert_eq(exit.target_location, &"cave_meadow")
	var brenna := _open(BrennaFile)
	assert_not_null(brenna.find_entry(&"from_meadow"), "Brenna has the arrival spot of the meadow.")


func test_arriving_a_villager_points_to_the_square_once() -> void:
	var brenna := _open(BrennaFile)
	await wait_frames(2)
	assert_eq(brenna.cutscene_runner.cutscene.id, &"brenna_arrival")
	await _play_cutscene(brenna)
	assert_true(Game.state.has_flag(&"brenna_arrived"))
	var again := _open(BrennaFile)
	await wait_frames(2)
	assert_false(again.cutscene_runner.is_running(), "Only once.")


func test_the_square_waits_for_the_brothers() -> void:
	_flags([&"brenna_arrived"])
	var brenna := _open(BrennaFile)
	await wait_frames(2)
	var feast: CutsceneTrigger = _node(brenna, "FeastTrigger")
	var not_yet: CutsceneTrigger = _node(brenna, "SquareNotYetTrigger")
	assert_false(feast.cutscene.is_available(Game.state), "No feast before meeting Bram and Lin.")
	brenna.play_cutscene(not_yet.cutscene)
	await _play_cutscene(brenna)
	assert_false(Game.state.has_flag(&"brenna_attack_done"))
	assert_true(not_yet.cutscene.is_available(Game.state), "It says it again next time.")


func test_meeting_the_brothers_opens_the_square() -> void:
	_flags([&"brenna_arrived"])
	var brenna := _open(BrennaFile)
	await wait_frames(2)
	var bram: FieldNpc = _node(brenna, "BramHome")
	var lin_square: FieldNpc = _node(brenna, "LinSquare")
	assert_true(bram.is_present())
	assert_false(lin_square.is_present(), "In the square only after the meeting.")
	brenna.play_cutscene(_node(brenna, "MeetBrothersTrigger").cutscene)
	await _play_cutscene(brenna)
	assert_true(Game.state.has_flag(&"met_brothers"))
	assert_false(bram.is_present(), "They went to the square.")
	assert_true(_node(brenna, "FeastTrigger").cutscene.is_available(Game.state))
	assert_false(_node(brenna, "SquareNotYetTrigger").cutscene.is_available(Game.state))
	var reopened := _open(BrennaFile)
	await wait_frames(2)
	assert_true(_node(reopened, "LinSquare").is_present())
	assert_false(_node(reopened, "BramHome").is_present())


func test_the_feast_two_battles_and_the_trip_to_the_house() -> void:
	_flags([&"brenna_arrived", &"met_brothers"])
	var brenna := _open(BrennaFile)
	await wait_frames(2)
	brenna.play_cutscene(_node(brenna, "FeastTrigger").cutscene)
	await _play_cutscene(brenna)

	# First battle: only Bram and Lin, Nemo watches.
	assert_eq(Game.pending_battle.resource_path, AMBUSH)
	assert_eq(Game.requested_scene, Game.BATTLE_SCENE)
	assert_eq(Game.state.members.size(), 1, "Bram and Lin are not in the party yet.")
	var first := _win_pending_battle()
	assert_eq(first.result, Battle.Result.VICTORY)
	assert_eq(Game.requested_scene, BrennaFile.resource_path, "Back to the square.")

	var square := _open(BrennaFile)
	await wait_frames(2)
	assert_true(square.cutscene_runner.is_running(), "The feast goes on after the battle.")
	assert_false(_node(square, "Crawler1").is_present(), "The crawlers are gone.")
	await _play_cutscene(square)

	# Second battle: Nemo with the brothers, against the brute.
	assert_eq(Game.pending_battle.resource_path, BRUTE)
	assert_true(Game.state.has_member(&"bram"))
	assert_true(Game.state.has_member(&"lin"))
	var second := _win_pending_battle()
	assert_eq(second.result, Battle.Result.VICTORY, "Played simply, the battle can be won.")

	var after := _open(BrennaFile)
	await wait_frames(2)
	var scales_before := Game.state.inventory.scales
	await _play_cutscene(after)
	assert_true(Game.state.has_flag(&"brenna_attack_done"))
	assert_eq(Game.state.inventory.scales, scales_before + 30, "The chief's thanks.")
	assert_eq(Game.requested_scene, HouseFile.resource_path, "The night at the brothers' house.")
	assert_eq(Game.arrival_entry, &"fireside")


func test_the_night_gives_nemo_his_name_and_the_morning_comes() -> void:
	_flags([&"brenna_arrived", &"met_brothers", &"brenna_attack_done"])
	Game.state.add_member(&"bram")
	Game.state.add_member(&"lin")
	var nemo := Game.database.get_character(&"nemo")
	assert_eq(nemo.name_key_for(Game.state), "CHAR_UNKNOWN_NAME")
	Game.arrival_entry = &"fireside"
	var house := _open(HouseFile)
	await wait_frames(2)
	assert_eq(house.cutscene_runner.cutscene.id, &"brenna_night_name")
	await _play_cutscene(house)
	assert_eq(nemo.name_key_for(Game.state), "CHAR_NEMO_NAME", "Bram gave him the name.")
	assert_true(Game.state.has_flag(&"brenna_dawn"))
	assert_true(Game.state.has_flag(&"brothers_joined"))
	assert_false(_node(house, "BramHouse").is_present())
	var door: MapExit = _node(house, "DoorOut")
	assert_true(door.is_open(Game.state))


func test_the_morning_in_brenna() -> void:
	_flags([&"brenna_arrived", &"met_brothers", &"brenna_attack_done", &"nemo_named", &"brenna_dawn"])
	var brenna := _open(BrennaFile)
	await wait_frames(2)
	assert_false(brenna.cutscene_runner.is_running())
	assert_false(_node(brenna, "Night").visible, "Daylight.")
	assert_false(_node(brenna, "Lights").visible)
	assert_false(_node(brenna, "LinSquare").is_present())
	var east: MapExit = _node(brenna, "ExitEast")
	assert_true(east.is_open(Game.state), "The road is open.")
	var chief: FieldNpc = _node(brenna, "Chief")
	assert_eq(chief.get_dialogue(Game.state).id, &"dlg_brenna_chief_morning")


func test_before_the_morning_the_road_is_closed() -> void:
	var brenna := _open(BrennaFile)
	await wait_frames(2)
	var east: MapExit = _node(brenna, "ExitEast")
	assert_false(east.is_open(Game.state))
	assert_not_null(east.closed_cutscene)
	assert_true(_node(brenna, "Night").visible, "It's night.")


func test_the_hidden_potions() -> void:
	_flags([&"brenna_arrived"])
	var brenna := _open(BrennaFile)
	await wait_frames(2)
	var before := Game.state.inventory.count(&"potion")
	for name in ["Potion1", "Potion2"]:
		var glint: FieldInteractable = _node(brenna, name)
		brenna.examine(glint)
		await _play_cutscene(brenna)
		assert_false(glint.is_present())
	assert_eq(Game.state.inventory.count(&"potion"), before + 2)


func test_the_battles_teach_the_basics() -> void:
	var ambush: BattleSetup = load(AMBUSH)
	assert_eq(ambush.party.size(), 2, "Bram and Lin alone.")
	assert_false(ambush.tips.is_empty())
	var brute_battle: BattleSetup = load(BRUTE)
	assert_true(brute_battle.party.is_empty(), "The current team: Nemo, Bram and Lin.")
	var ids: Array[StringName] = []
	for tip in brute_battle.tips:
		ids.append(tip.id)
		assert_ne(tr(tip.rule_key), tip.rule_key, "Every rule has a text.")
	assert_has(ids, &"b2_breach")
	var brute: EnemyData = brute_battle.enemies[0]
	assert_has(brute.resisted_elements, Element.Type.NONE)
	assert_has(brute.resisted_elements, Element.Type.EARTH)
	assert_has(brute.resisted_elements, Element.Type.WIND)


func test_nemo_knows_the_primordial_spark_from_the_start() -> void:
	var nemo := Game.database.get_character(&"nemo")
	var ids: Array[StringName] = []
	for skill in nemo.skills:
		ids.append(skill.id)
	assert_has(ids, &"nemo_primordial_spark")
