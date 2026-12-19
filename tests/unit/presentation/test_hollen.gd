# Chapter I, fourth segment: the town of Hollen, past the hills.
# This first step checks the map itself: the road in and out, the closed
# road east, the townsfolk and the monument scene (the first clue about
# Nemo's past). The real Game autoload is used, with saves and scene
# changes sent to harmless places.
extends GutTest

const HollenFile := preload("res://presentation/exploration/maps/hollen.tscn")

var _saved_state: GameState
var _saved_saves: SaveSystem


func before_each() -> void:
	_saved_state = Game.state
	_saved_saves = Game.saves
	Game.state = GameState.from_new_game(load(Game.NEW_GAME_PATH))
	# On the road with Bram and Lin, the open area behind them.
	for flag in [&"cave_awakened", &"brenna_arrived", &"met_brothers", &"brenna_attack_done",
			&"nemo_named", &"brenna_dawn", &"brothers_joined", &"seen_woods_intro"]:
		Game.state.set_flag(flag)
	Game.saves = SaveSystem.new("user://test_saves")
	Game.saves.delete_save(Game.AUTOSAVE_SLOT)
	Game.scene_changes_enabled = false
	Game.requested_scene = ""
	Game.clear_arrival()


func after_each() -> void:
	Game.scene_changes_enabled = true
	Game.requested_scene = ""
	Game.clear_arrival()
	Game.saves.delete_save(Game.AUTOSAVE_SLOT)
	Game.saves = _saved_saves
	Game.state = _saved_state


func _open() -> Node2D:
	var map: Node2D = HollenFile.instantiate()
	add_child_autofree(map)
	return map


# The monument scene starts by itself when the player walks into the
# square: most tests are about other things, so they skip it.
func _open_after_monument() -> Node2D:
	Game.state.set_flag(&"seen_hollen_monument")
	var map := _open()
	await wait_frames(2)
	return map


# Plays the running cutscene to the end, closing each dialogue as it opens.
func _play_cutscene(map: Node2D, timeout: float = 30.0) -> void:
	await wait_until(func():
		if map.dialogue_runner.is_running():
			map.dialogue_runner.advance()
		return not map.cutscene_runner.is_running(), timeout)


func test_hollen_is_a_known_place_without_random_encounters() -> void:
	assert_true(Game.LOCATION_SCENES.has(&"hollen"))
	var map := await _open_after_monument()
	assert_eq(map.location_id, &"hollen")
	assert_null(map.encounters, "No monsters inside the town.")


func test_the_west_road_leads_back_to_the_hills() -> void:
	var map := await _open_after_monument()
	map.exits_ready = true
	var exit: MapExit = map.get_node("ExitWest")
	exit.player_entered.emit(exit)
	await wait_until(func(): return Game.requested_scene != "", 2.0)
	assert_eq(Game.requested_scene, Game.LOCATION_SCENES[&"hollen_hills"])
	assert_eq(Game.arrival_entry, &"to_town")


# The road east goes on into the Whispering Tunnel, open from the start.
func test_the_road_east_leads_into_the_tunnel() -> void:
	var map := await _open_after_monument()
	map.exits_ready = true
	var east: MapExit = map.get_node("ExitEast")
	assert_true(east.is_open(Game.state))
	east.player_entered.emit(east)
	await wait_until(func(): return Game.requested_scene != "", 2.0)
	assert_eq(Game.requested_scene, Game.LOCATION_SCENES[&"whispering_tunnel_1"])
	assert_eq(Game.arrival_entry, &"from_hollen")


func test_every_arrival_spot_exists() -> void:
	var map := await _open_after_monument()
	for entry_id in [&"from_hills", &"from_east"]:
		assert_not_null(map.find_entry(entry_id), "entry %s" % entry_id)


func test_arriving_from_the_hills_writes_the_autosave() -> void:
	Game.state.set_flag(&"seen_hollen_monument")
	Game.arrival_entry = &"from_hills"
	var map := _open()
	await wait_frames(2)
	assert_eq(map.player.position, map.find_entry(&"from_hills").position)
	assert_true(Game.saves.has_save(Game.AUTOSAVE_SLOT), "New place, new autosave.")
	assert_eq(Game.state.location, &"hollen")


func test_the_townsfolk_have_something_to_say() -> void:
	var map := await _open_after_monument()
	for npc_name in ["Guard", "OldMan", "Woman"]:
		var npc: FieldNpc = map.get_node(npc_name)
		assert_true(npc.is_present(), npc_name)
		assert_false(npc.dialogues.is_empty(), npc_name)


func test_bram_and_lin_only_show_up_in_scenes() -> void:
	var map := await _open_after_monument()
	assert_false(map.get_node("BramTown").is_present())
	assert_false(map.get_node("LinTown").is_present())


# --- The monument: the first clue about Nemo's past -------------------------

func test_walking_into_the_square_plays_the_monument_scene_once() -> void:
	var map := _open()
	await wait_frames(2)
	var trigger: CutsceneTrigger = map.get_node("MonumentTrigger")
	map.play_cutscene(trigger.cutscene)
	assert_true(map.cutscene_runner.is_running())
	assert_eq(map.cutscene_runner.cutscene.id, &"hollen_monument")
	await _play_cutscene(map)
	assert_true(Game.state.has_flag(&"seen_hollen_monument"))
	assert_false(map.get_node("BramTown").is_present(), "Bram walks off with the scene.")
	assert_false(map.get_node("LinTown").is_present(), "Lin too.")
	assert_false(trigger.cutscene.is_available(Game.state), "Only the first time.")


func test_the_monument_can_be_looked_at_again_later() -> void:
	var map := await _open_after_monument()
	var monument: FieldInteractable = map.get_node("Monument")
	for i in 2:
		map.examine(monument)
		await _play_cutscene(map)
		assert_true(monument.is_present())


func test_the_shop_signs_can_be_read() -> void:
	var map := await _open_after_monument()
	for sign_name in ["SignStore", "SignSmithy", "SignInn"]:
		map.examine(map.get_node(sign_name))
		await _play_cutscene(map)
		assert_false(map.cutscene_runner.is_running(), sign_name)


# --- The store and the smithy ------------------------------------------------

func test_talking_to_a_merchant_opens_the_shop_and_the_scene_waits() -> void:
	var map := await _open_after_monument()
	for npc_name in ["Storekeeper", "Smith"]:
		map.talk_to(map.get_node(npc_name))
		assert_true(map.cutscene_runner.is_running(), npc_name)
		# The greeting first...
		await wait_until(func(): return map.dialogue_runner.is_running(), 2.0)
		map.dialogue_runner.advance()
		# ...then the shop, and the scene waits for the player to leave.
		var director: CutsceneDirector = map.get_node("%CutsceneDirector")
		await wait_until(func(): return director.shop_screen != null and director.shop_screen.is_open(), 2.0)
		assert_true(map.cutscene_runner.is_running(), "Still in the scene while shopping.")
		director.shop_screen.close()
		await wait_frames(2)
		assert_false(map.cutscene_runner.is_running(), "Leaving the shop ends the scene.")


# --- The inn -------------------------------------------------------------------

# Talks to the innkeeper, closes the greeting and answers the question.
func _ask_the_innkeeper(map: Node2D, yes: bool) -> CutsceneDirector:
	map.talk_to(map.get_node("Innkeeper"))
	await wait_until(func(): return map.dialogue_runner.is_running(), 2.0)
	map.dialogue_runner.advance()
	var director: CutsceneDirector = map.get_node("%CutsceneDirector")
	await wait_until(func(): return director.choice_prompt != null and director.choice_prompt.is_open(), 2.0)
	director.choice_prompt._answer(yes)
	return director


func test_a_night_at_the_inn_heals_the_party_for_twenty_scales() -> void:
	var map := await _open_after_monument()
	Game.state.inventory.add_scales(50 - Game.state.inventory.scales)
	for member in Game.state.members:
		member.current_hp = 1
	await _ask_the_innkeeper(map, true)
	await _play_cutscene(map, 10.0)
	assert_eq(Game.state.inventory.scales, 30)
	for member in Game.state.members:
		assert_eq(member.current_hp, -1, "%s back to full." % member.id)
	assert_true(Game.state.has_flag(&"rested_hollen_inn"))


func test_saying_no_costs_nothing() -> void:
	var map := await _open_after_monument()
	var before := Game.state.inventory.scales
	await _ask_the_innkeeper(map, false)
	await wait_until(func(): return not map.cutscene_runner.is_running(), 2.0)
	assert_false(map.cutscene_runner.is_running())
	assert_eq(Game.state.inventory.scales, before)
	assert_false(Game.state.has_flag(&"rested_hollen_inn"))


func test_without_scales_the_innkeeper_says_so() -> void:
	var map := await _open_after_monument()
	Game.state.inventory.spend_scales(Game.state.inventory.scales)
	var director := await _ask_the_innkeeper(map, true)
	await wait_until(func(): return director.choice_prompt.is_open(), 2.0)
	assert_eq(director.choice_prompt._label.text, tr("UI_SHOP_NOT_ENOUGH_SCALES"))
	director.choice_prompt._answer(true)
	await wait_until(func(): return not map.cutscene_runner.is_running(), 2.0)
	assert_false(Game.state.has_flag(&"rested_hollen_inn"))


# The first night, Bram and Lin talk in the dark; never again after that.
func test_the_first_night_has_a_scene_and_only_the_first() -> void:
	var map := await _open_after_monument()
	Game.state.inventory.add_scales(100)
	await _ask_the_innkeeper(map, true)
	await wait_until(func(): return map.dialogue_runner.is_running(), 6.0)
	assert_eq(map.dialogue_runner.dialogue.id, &"dlg_hollen_inn_night")
	await _play_cutscene(map, 10.0)
	assert_true(Game.state.has_flag(&"seen_hollen_inn_night"))
	assert_false(map.get_node("%CutsceneDirector").screen_fade.is_covering(), "Morning: the picture is back.")

	await _ask_the_innkeeper(map, true)
	var saw_the_night := false
	var start := Time.get_ticks_msec()
	while map.cutscene_runner.is_running() and Time.get_ticks_msec() - start < 8000:
		if map.dialogue_runner.is_running():
			saw_the_night = true
			map.dialogue_runner.advance()
		await wait_frames(1)
	assert_false(saw_the_night, "Second night: just sleep.")
