# Chapter I, third segment: the open area between Brenna and the next town.
# Two maps (Brenna Woods, Hollen Hills) linked in a chain, both with the
# random encounters of the open area. The real Game autoload is used, with
# saves and scene changes sent to harmless places.
extends GutTest

const BrennaFile := preload("res://presentation/exploration/maps/brenna.tscn")
const WoodsFile := preload("res://presentation/exploration/maps/brenna_woods.tscn")
const HillsFile := preload("res://presentation/exploration/maps/hollen_hills.tscn")
const OPEN_ZONE := "res://data/encounters/open_zone.tres"

var _saved_state: GameState
var _saved_saves: SaveSystem


func before_each() -> void:
	_saved_state = Game.state
	_saved_saves = Game.saves
	Game.state = GameState.from_new_game(load(Game.NEW_GAME_PATH))
	# The morning after the attack: the road east of Brenna is open.
	for flag in [&"cave_awakened", &"brenna_arrived", &"met_brothers", &"brenna_attack_done",
			&"nemo_named", &"brenna_dawn", &"brothers_joined"]:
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
	return map


# Walks into an exit and returns where the game was asked to go.
func _walk_through(map: Node2D, exit_name: String) -> String:
	map.exits_ready = true
	var exit: MapExit = map.get_node(exit_name)
	exit.player_entered.emit(exit)
	await wait_until(func(): return Game.requested_scene != "", 2.0)
	return Game.requested_scene


func test_both_maps_are_known_places() -> void:
	assert_true(Game.LOCATION_SCENES.has(&"brenna_woods"))
	assert_true(Game.LOCATION_SCENES.has(&"hollen_hills"))
	assert_eq(_open(WoodsFile).location_id, &"brenna_woods")
	assert_eq(_open(HillsFile).location_id, &"hollen_hills")


func test_both_maps_use_the_open_area_encounters() -> void:
	for file in [WoodsFile, HillsFile]:
		var map := _open(file)
		assert_eq(map.encounters.resource_path, OPEN_ZONE)


func test_the_road_east_of_brenna_leads_to_the_woods() -> void:
	var brenna := _open(BrennaFile)
	await wait_frames(2)
	assert_eq(await _walk_through(brenna, "ExitEast"), Game.LOCATION_SCENES[&"brenna_woods"])
	assert_eq(Game.arrival_entry, &"from_brenna")


func test_the_woods_lead_back_to_brenna_and_on_to_the_hills() -> void:
	var woods := _open(WoodsFile)
	await wait_frames(2)
	assert_eq(await _walk_through(woods, "ExitWest"), Game.LOCATION_SCENES[&"brenna"])
	assert_eq(Game.arrival_entry, &"from_woods")

	Game.requested_scene = ""
	var woods_again := _open(WoodsFile)
	await wait_frames(2)
	assert_eq(await _walk_through(woods_again, "ExitEast"), Game.LOCATION_SCENES[&"hollen_hills"])
	assert_eq(Game.arrival_entry, &"from_woods")


func test_the_hills_lead_back_to_the_woods() -> void:
	var hills := _open(HillsFile)
	await wait_frames(2)
	assert_eq(await _walk_through(hills, "ExitWest"), Game.LOCATION_SCENES[&"brenna_woods"])
	assert_eq(Game.arrival_entry, &"from_hills")


# The town does not exist yet: the road east stops with a short scene.
func test_the_road_to_the_town_is_closed_for_now() -> void:
	var hills := _open(HillsFile)
	await wait_frames(2)
	var east: MapExit = hills.get_node("ExitEast")
	assert_false(east.is_open(Game.state))
	assert_not_null(east.closed_cutscene)


# Every exit that leads to these maps finds its arrival spot there, and
# every arrival spot is where the exits say.
func test_every_arrival_spot_exists() -> void:
	var expected := {
		BrennaFile: [&"from_woods"],
		WoodsFile: [&"from_brenna", &"from_hills"],
		HillsFile: [&"from_woods"],
	}
	for file in expected:
		var map := _open(file)
		for entry_id in expected[file]:
			assert_not_null(map.find_entry(entry_id), "%s: entry %s" % [map.location_id, entry_id])


func test_arriving_in_the_woods_writes_the_autosave() -> void:
	Game.arrival_entry = &"from_brenna"
	var woods := _open(WoodsFile)
	await wait_frames(2)
	var entry: MapEntry = woods.find_entry(&"from_brenna")
	assert_eq(woods.player.position, entry.position)
	assert_true(Game.saves.has_save(Game.AUTOSAVE_SLOT), "New place, new autosave.")
	assert_eq(Game.state.location, &"brenna_woods")
