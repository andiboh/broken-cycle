# Smoke test for the title screen: the buttons are there, "Load" can't be
# pressed without saves, and the load list shows the four slots.
extends GutTest

const TitleFile := preload("res://presentation/title/title_screen.tscn")
const TEST_SAVES := "user://test_title_saves"

var _saved_saves: SaveSystem


func before_each() -> void:
	_saved_saves = Game.saves
	Game.saves = SaveSystem.new(TEST_SAVES)
	for slot in [0, 1, 2, 3]:
		Game.saves.delete_save(slot)


func after_each() -> void:
	for slot in [0, 1, 2, 3]:
		Game.saves.delete_save(slot)
	Game.saves = _saved_saves


func _open() -> Control:
	var title: Control = TitleFile.instantiate()
	add_child_autofree(title)
	return title


func test_load_is_disabled_without_saves() -> void:
	var title := _open()
	assert_true(title.get_node("%LoadButton").disabled)
	assert_false(title.get_node("%NewGameButton").disabled)


func test_load_list_shows_every_slot() -> void:
	var state := GameState.new()
	state.add_member(&"nemo")
	state.location = &"test_field"
	Game.saves.save_game(state, 2)
	var title := _open()
	assert_false(title.get_node("%LoadButton").disabled)
	title.show_load_list()
	var buttons: Array[Node] = title.get_node("%SlotList").get_children()
	assert_eq(buttons.size(), 4, "Automatic slot + 3 manual slots.")
	assert_true(buttons[0].disabled, "The empty automatic slot can't be loaded.")
	assert_false(buttons[2].disabled, "Slot 2 has a save.")
