# Chapter I, fifth segment: the Whispering Tunnel, the only way from Hollen
# to the Wind shrine. This first step checks the maps: the links between
# them, the scene at the entrance and the walls of black frost that only
# Nemo's power can melt. The real Game autoload is used, with saves and
# scene changes sent to harmless places.
extends GutTest

const Tunnel1File := preload("res://presentation/exploration/maps/whispering_tunnel_1.tscn")
const Tunnel2File := preload("res://presentation/exploration/maps/whispering_tunnel_2.tscn")
const HallFile := preload("res://presentation/exploration/maps/whispering_tunnel_hall.tscn")

var _saved_state: GameState
var _saved_saves: SaveSystem


func before_each() -> void:
	_saved_state = Game.state
	_saved_saves = Game.saves
	Game.state = GameState.from_new_game(load(Game.NEW_GAME_PATH))
	# On the road with Bram and Lin, Hollen behind them.
	for flag in [&"cave_awakened", &"brenna_arrived", &"met_brothers", &"brenna_attack_done",
			&"nemo_named", &"brenna_dawn", &"brothers_joined", &"seen_woods_intro",
			&"seen_hollen_monument"]:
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


func _open(file: PackedScene) -> Node2D:
	var map: Node2D = file.instantiate()
	add_child_autofree(map)
	await wait_frames(2)
	return map


# Plays the running cutscene to the end, closing each dialogue as it opens.
func _play_cutscene(map: Node2D, timeout: float = 30.0) -> void:
	await wait_until(func():
		if map.dialogue_runner.is_running():
			map.dialogue_runner.advance()
		return not map.cutscene_runner.is_running(), timeout)


func _walk_through(map: Node2D, exit_name: String) -> String:
	map.exits_ready = true
	var exit: MapExit = map.get_node(exit_name)
	exit.player_entered.emit(exit)
	await wait_until(func(): return Game.requested_scene != "", 2.0)
	return Game.requested_scene


func test_the_three_maps_are_known_places() -> void:
	var files := {&"whispering_tunnel_1": Tunnel1File, &"whispering_tunnel_2": Tunnel2File,
			&"whispering_tunnel_hall": HallFile}
	Game.state.set_flag(&"seen_tunnel_intro")
	for location in files:
		assert_true(Game.LOCATION_SCENES.has(location), String(location))
		var map: Node2D = await _open(files[location])
		assert_eq(map.location_id, location)


# --- Links ---------------------------------------------------------------------

func test_the_tunnel_leads_back_to_hollen() -> void:
	Game.state.set_flag(&"seen_tunnel_intro")
	var map: Node2D = await _open(Tunnel1File)
	assert_eq(await _walk_through(map, "ExitWest"), Game.LOCATION_SCENES[&"hollen"])
	assert_eq(Game.arrival_entry, &"from_east")


func test_the_first_stretch_leads_deeper() -> void:
	Game.state.set_flag(&"seen_tunnel_intro")
	var map: Node2D = await _open(Tunnel1File)
	assert_eq(await _walk_through(map, "ExitNorth"), Game.LOCATION_SCENES[&"whispering_tunnel_2"])
	assert_eq(Game.arrival_entry, &"from_entrance")


func test_the_second_stretch_goes_back_and_on_to_the_hall() -> void:
	var map: Node2D = await _open(Tunnel2File)
	assert_eq(await _walk_through(map, "ExitSouth"), Game.LOCATION_SCENES[&"whispering_tunnel_1"])
	assert_eq(Game.arrival_entry, &"from_deeper")
	Game.requested_scene = ""
	Game.clear_arrival()
	var again: Node2D = await _open(Tunnel2File)
	assert_eq(await _walk_through(again, "ExitEast"), Game.LOCATION_SCENES[&"whispering_tunnel_hall"])
	assert_eq(Game.arrival_entry, &"from_tunnel")


func test_the_hall_leads_back() -> void:
	var map: Node2D = await _open(HallFile)
	assert_eq(await _walk_through(map, "ExitWest"), Game.LOCATION_SCENES[&"whispering_tunnel_2"])
	assert_eq(Game.arrival_entry, &"from_hall")


# The way up to the shrine is not built yet: it stops with a short scene.
func test_the_way_to_the_shrine_is_closed_for_now() -> void:
	var map: Node2D = await _open(HallFile)
	var north: MapExit = map.get_node("ExitNorth")
	assert_false(north.is_open(Game.state))
	assert_not_null(north.closed_cutscene)


func test_every_arrival_spot_exists() -> void:
	Game.state.set_flag(&"seen_tunnel_intro")
	var spots := {Tunnel1File: [&"from_hollen", &"from_deeper"],
			Tunnel2File: [&"from_entrance", &"from_hall"],
			HallFile: [&"from_tunnel", &"from_shrine"]}
	for file in spots:
		var map: Node2D = await _open(file)
		for entry_id in spots[file]:
			assert_not_null(map.find_entry(entry_id), "entry %s" % entry_id)


func test_arriving_from_hollen_writes_the_autosave() -> void:
	Game.state.set_flag(&"seen_tunnel_intro")
	Game.arrival_entry = &"from_hollen"
	var map: Node2D = await _open(Tunnel1File)
	assert_eq(map.player.position, map.find_entry(&"from_hollen").position)
	assert_true(Game.saves.has_save(Game.AUTOSAVE_SLOT), "New place, new autosave.")
	assert_eq(Game.state.location, &"whispering_tunnel_1")


func test_creatures_roam_the_tunnel_but_not_the_hall() -> void:
	Game.state.set_flag(&"seen_tunnel_intro")
	var table: EncounterTable = load("res://data/encounters/whispering_tunnel.tres")
	for file in [Tunnel1File, Tunnel2File]:
		var map: Node2D = await _open(file)
		assert_eq(map.encounters, table, "Both stretches share the tunnel's table.")
	var hall: Node2D = await _open(HallFile)
	assert_null(hall.encounters, "The hall is the boss's: no random fights there.")


# --- The entrance --------------------------------------------------------------

func test_the_entrance_scene_plays_once() -> void:
	var map: Node2D = await _open(Tunnel1File)
	assert_true(map.cutscene_runner.is_running(), "Lin feels the wind as soon as they walk in.")
	assert_eq(map.cutscene_runner.cutscene.id, &"tunnel_intro")
	await _play_cutscene(map)
	assert_true(Game.state.has_flag(&"seen_tunnel_intro"))
	assert_false(map.get_node("LinIntro").is_present(), "Lin walks off with the scene.")
	assert_false(map.get_node("BramIntro").is_present(), "Bram too.")


# --- Walls of black frost --------------------------------------------------------

func test_a_frost_wall_blocks_the_way_until_nemo_melts_it() -> void:
	Game.state.set_flag(&"seen_tunnel_intro")
	var map: Node2D = await _open(Tunnel1File)
	var wall: FieldInteractable = map.get_node("FrostWall")
	assert_true(wall.is_present())
	assert_eq(wall.get_node("Body").process_mode, Node.PROCESS_MODE_INHERIT, "It blocks the corridor.")
	map.examine(wall)
	assert_eq(map.cutscene_runner.cutscene.id, &"tunnel_frost_wall_1")
	await _play_cutscene(map)
	assert_true(Game.state.has_flag(&"melted_frost_wall_1"))
	assert_false(wall.is_present(), "Melted: the way is open.")
	assert_false(map.get_node("BramWall").is_present())
	assert_false(map.get_node("LinWall").is_present())


func test_a_melted_wall_stays_melted() -> void:
	Game.state.set_flag(&"seen_tunnel_intro")
	Game.state.set_flag(&"melted_frost_wall_1")
	var map: Node2D = await _open(Tunnel1File)
	assert_false(map.get_node("FrostWall").is_present())


func test_the_second_wall_melts_too() -> void:
	var map: Node2D = await _open(Tunnel2File)
	var wall: FieldInteractable = map.get_node("FrostWall")
	map.examine(wall)
	assert_eq(map.cutscene_runner.cutscene.id, &"tunnel_frost_wall_2")
	await _play_cutscene(map)
	assert_true(Game.state.has_flag(&"melted_frost_wall_2"))
	assert_false(wall.is_present())
