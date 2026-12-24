# What changed after Andrea's first playthrough (23 Dec 2026): the meadow
# between the cave and Brenna, the potion in the brothers' house, the way
# into a fight, the healing effect, smaller stones, and saves made before
# these changes that must still open.
extends GutTest

const MeadowFile := preload("res://presentation/exploration/maps/cave_meadow.tscn")
const HouseFile := preload("res://presentation/exploration/maps/brenna_brothers_house.tscn")
const BrennaFile := preload("res://presentation/exploration/maps/brenna.tscn")
const HillsFile := preload("res://presentation/exploration/maps/hollen_hills.tscn")
const BattleFile := preload("res://presentation/battle/battle_scene.tscn")
const BOAR := "res://data/battles/open_zone/boar.tres"

var _saved_state: GameState
var _saved_saves: SaveSystem


func before_each() -> void:
	_saved_state = Game.state
	_saved_saves = Game.saves
	Game.state = GameState.from_new_game(load(Game.NEW_GAME_PATH))
	for flag in [&"cave_awakened", &"got_shell_fragment", &"brenna_arrived"]:
		Game.state.set_flag(flag)
	Game.saves = SaveSystem.new("user://test_saves")
	Game.scene_changes_enabled = false
	Game.requested_scene = ""
	Game.pending_battle = null
	Game.clear_arrival()


func after_each() -> void:
	Game.scene_changes_enabled = true
	Game.requested_scene = ""
	Game.pending_battle = null
	Game.clear_arrival()
	for slot in [0, 1]:
		Game.saves.delete_save(slot)
	Game.saves = _saved_saves
	Game.state = _saved_state


func _open(file: PackedScene) -> Node2D:
	var map: Node2D = file.instantiate()
	add_child_autofree(map)
	return map


func _walk_through(map: Node2D, exit_name: String) -> void:
	Game.requested_scene = ""
	map.exits_ready = true
	var exit: MapExit = map.get_node(exit_name)
	exit.player_entered.emit(exit)
	await wait_until(func(): return Game.requested_scene != "", 2.0)


func test_the_meadow_joins_the_cave_and_brenna_without_fights() -> void:
	var meadow := _open(MeadowFile)
	assert_null(meadow.encounters, "Nobody attacks here.")
	await _walk_through(meadow, "ExitToBrenna")
	assert_eq(Game.requested_scene, Game.LOCATION_SCENES[&"brenna"])
	assert_eq(Game.arrival_entry, &"from_meadow")
	var back := _open(MeadowFile)
	await _walk_through(back, "ExitToCave")
	assert_eq(Game.requested_scene, Game.LOCATION_SCENES[&"nameless_cave"])


# Really walks the meadow with the arrow keys, from the cave to the village.
func test_the_road_across_the_meadow_is_free() -> void:
	Game.arrival_entry = &"from_cave"
	var meadow := _open(MeadowFile)
	await wait_physics_frames(2)
	for leg in [[&"move_down", 13.5 * 16, Vector2.DOWN], [&"move_right", 23.5 * 16, Vector2.RIGHT],
			[&"move_up", 11.5 * 16, Vector2.UP]]:
		Input.action_press(leg[0])
		await wait_until(func(): return (meadow.player.position * leg[2]).dot(Vector2.ONE) >= (leg[1] if leg[2] != Vector2.UP else -leg[1]), 6.0)
		Input.action_release(leg[0])
	Input.action_press(&"move_right")
	await wait_until(func(): return Game.requested_scene != "", 6.0)
	Input.action_release(&"move_right")
	assert_eq(Game.requested_scene, Game.LOCATION_SCENES[&"brenna"])


func test_the_cupboard_of_the_brothers_holds_one_potion() -> void:
	for flag in [&"brenna_attack_done", &"nemo_named", &"brenna_dawn", &"brothers_joined"]:
		Game.state.set_flag(flag)
	var house := _open(HouseFile)
	var potions := Game.state.inventory.count(&"potion")
	house.player.position = Vector2(278, 114)
	await wait_physics_frames(3)
	var found: FieldInteractable = house._interactable_in_reach()
	assert_eq(found, house.get_node("HousePotion"), "Close enough from in front of the cupboard.")
	house.examine(found)
	await wait_until(func():
		if house.dialogue_runner.is_running():
			house.dialogue_runner.advance()
		return not house.cutscene_runner.is_running(), 5.0)
	assert_eq(Game.state.inventory.count(&"potion"), potions + 1)
	assert_false(found.is_present(), "Only once.")


func test_a_random_fight_starts_after_the_transition() -> void:
	var hills := _open(HillsFile)
	hills._enter_random_battle(load(BOAR))
	assert_null(Game.pending_battle, "The picture breaks up first.")
	assert_false(hills.player.can_move)
	hills.open_pause_menu()
	assert_false(hills.get_node("%PauseMenu").is_open(), "No saving on the way into a fight.")
	await wait_until(func(): return Game.pending_battle != null, 3.0)
	assert_eq(Game.requested_scene, Game.BATTLE_SCENE)


func test_healing_shows_a_green_number() -> void:
	Game.pending_battle = load(BOAR)
	var scene: Control = BattleFile.instantiate()
	add_child_autofree(scene)
	var view: BattlerView = scene._views[scene.battle.party_members()[0]]
	var texts := func(): return view.get_children().filter(func(c): return c is Label).map(func(l): return l.text)
	view.show_heal(0)
	assert_does_not_have(texts.call(), "+0", "Nothing healed, nothing to show.")
	view.show_heal(12)
	assert_has(texts.call(), "+12")


# Everyone on the map is drawn from the back to the front, or Nemo would
# walk over the heads of the villagers.
func test_every_place_sorts_who_is_in_front() -> void:
	for location in Game.LOCATION_SCENES:
		if String(location).begins_with("test_"):
			continue
		var map: Node2D = load(Game.LOCATION_SCENES[location]).instantiate()
		assert_true(map.y_sort_enabled, String(location))
		map.free()


func test_a_small_stone_blocks_less_than_its_tile() -> void:
	var tiles: TileSet = load("res://assets/tilesets/field_tiles.tres")
	for x in [1, 2, 3, 4]:
		var data := (tiles.get_source(1) as TileSetAtlasSource).get_tile_data(Vector2i(x, 10), 0)
		var box := Rect2(data.get_collision_polygon_points(0, 0)[0], Vector2.ZERO)
		for point in data.get_collision_polygon_points(0, 0):
			box = box.expand(point)
		assert_lte(box.size.x, 10.0)
		assert_lte(box.size.y, 6.0)


# The reveal of Nemo's power belongs to the story: no text says it before.
func test_no_text_gives_the_primordial_away() -> void:
	var text := FileAccess.get_file_as_string("res://data/localization/text.csv")
	for line in text.split("\n"):
		var shown := line.substr(line.find(",") + 1).to_lower()
		assert_false(shown.contains("primordial"), line)


# A save made in Brenna before the meadow existed.
func test_an_older_save_still_opens_where_it_was() -> void:
	var spot := Vector2(300, 240)
	var old := Game.state.to_dict()
	old["location"] = "brenna"
	old["field_position"] = {"x": spot.x, "y": spot.y}
	DirAccess.make_dir_recursive_absolute("user://test_saves")
	var file := FileAccess.open(Game.saves.slot_path(1), FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	assert_true(Game.continue_from(1))
	assert_eq(Game.requested_scene, BrennaFile.resource_path)
	assert_eq(_open(BrennaFile).player.position, spot)
