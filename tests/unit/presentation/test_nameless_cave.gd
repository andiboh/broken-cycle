# Chapter I, first map: the cave where Nemo wakes up.
# The real Game autoload is used, with saves and scene changes sent to
# harmless places, and everything put back after each test.
extends GutTest

const CaveFile := preload("res://presentation/exploration/maps/nameless_cave.tscn")
const AWAKENED := &"cave_awakened"
const GOT_FRAGMENT := &"got_shell_fragment"

var _saved_state: GameState
var _saved_saves: SaveSystem


func before_each() -> void:
	_saved_state = Game.state
	_saved_saves = Game.saves
	Game.state = GameState.from_new_game(load(Game.NEW_GAME_PATH))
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


func _open_cave() -> Node2D:
	var cave: Node2D = CaveFile.instantiate()
	add_child_autofree(cave)
	return cave


# Plays the running cutscene to the end, closing each dialogue as it opens.
func _finish_cutscene(map: Node2D, timeout: float = 20.0) -> void:
	await wait_until(func():
		if map.dialogue_runner.is_running():
			map.dialogue_runner.advance()
		return not map.cutscene_runner.is_running(), timeout)


func test_a_new_game_starts_in_the_cave() -> void:
	assert_eq(Game.state.location, &"nameless_cave")
	assert_eq(Game.LOCATION_SCENES[&"nameless_cave"], CaveFile.resource_path)


func test_waking_up_plays_once_in_the_dark() -> void:
	var cave := _open_cave()
	await wait_frames(2)
	assert_true(cave.cutscene_runner.is_running(), "The map opens with the awakening.")
	assert_eq(cave.cutscene_runner.cutscene.id, &"cave_awakening")
	assert_true(cave.get_node("%CutsceneDirector").screen_fade.is_covering(), "It starts in the dark.")
	assert_false(cave.player.can_move)
	await _finish_cutscene(cave)
	assert_true(Game.state.has_flag(AWAKENED))
	assert_true(cave.player.can_move)
	var again := _open_cave()
	await wait_frames(2)
	assert_false(again.cutscene_runner.is_running(), "Only once.")


func test_the_fragment_is_a_key_item() -> void:
	var item := Game.database.get_item(&"shell_fragment")
	assert_not_null(item)
	assert_true(item.is_key_item())
	assert_false(item.can_be_sold())


func test_examining_the_glint_gives_the_fragment() -> void:
	Game.state.set_flag(AWAKENED)
	var cave := _open_cave()
	var glint: FieldInteractable = cave.get_node("ShellFragment")
	cave.examine(glint)
	await _finish_cutscene(cave)
	assert_eq(Game.state.inventory.count(&"shell_fragment"), 1)
	assert_true(Game.state.has_flag(GOT_FRAGMENT))
	assert_false(glint.is_present(), "The glint is gone.")
	cave.examine(glint)
	assert_false(cave.cutscene_runner.is_running(), "Nothing more to find.")
	assert_eq(Game.state.inventory.count(&"shell_fragment"), 1)


func test_once_taken_the_glint_stays_gone() -> void:
	Game.state.set_flag(AWAKENED)
	Game.state.set_flag(GOT_FRAGMENT)
	var cave := _open_cave()
	assert_false(cave.get_node("ShellFragment").is_present())


func test_the_interact_button_finds_the_glint_when_close() -> void:
	Game.state.set_flag(AWAKENED)
	var cave := _open_cave()
	var glint: FieldInteractable = cave.get_node("ShellFragment")
	cave.player.position = glint.position
	await wait_physics_frames(3)
	assert_eq(cave._interactable_in_reach(), glint)
	cave.player.position = cave.get_node("%Spawn").position + Vector2(-100, 0)
	await wait_physics_frames(3)
	assert_null(cave._interactable_in_reach())


func test_the_way_out_is_closed_until_the_fragment_is_taken() -> void:
	Game.state.set_flag(AWAKENED)
	var cave := _open_cave()
	cave.exits_ready = true
	var exit: MapExit = cave.get_node("ExitToOutside")
	exit.player_entered.emit(exit)
	assert_false(cave.is_leaving)
	assert_true(cave.cutscene_runner.is_running(), "Nemo says something glints back there.")
	assert_eq(cave.cutscene_runner.cutscene.id, &"cave_exit_blocked")
	await _finish_cutscene(cave)
	Game.state.set_flag(GOT_FRAGMENT)
	exit.player_entered.emit(exit)
	assert_true(cave.is_leaving)


# --- Every link between maps leads somewhere real ------------------------------

func test_every_exit_leads_to_a_real_entry() -> void:
	var checked := 0
	for location in Game.LOCATION_SCENES:
		var map: Node = load(Game.LOCATION_SCENES[location]).instantiate()
		for exit in map.find_children("*", "MapExit", true, false):
			# A road to a place not built yet (the town after Hollen Hills):
			# allowed only if it stays closed, with a scene that says so.
			if exit.target_location == &"":
				assert_ne(exit.required_flag, &"", "%s: a road to nowhere must stay closed." % exit.name)
				assert_not_null(exit.closed_cutscene, "%s: needs a scene to explain." % exit.name)
				continue
			assert_true(Game.LOCATION_SCENES.has(exit.target_location),
				"%s: unknown place '%s'" % [exit.name, exit.target_location])
			var target: Node = load(Game.LOCATION_SCENES[exit.target_location]).instantiate()
			var ids := target.find_children("*", "MapEntry", true, false).map(func(e): return e.entry_id)
			assert_has(ids, exit.target_entry, "%s -> %s" % [location, exit.target_location])
			target.free()
			checked += 1
		map.free()
	assert_gt(checked, 3, "The test maps and the cave are linked.")
