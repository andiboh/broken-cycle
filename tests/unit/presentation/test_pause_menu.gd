# Smoke tests for the pause menu: it opens and closes, every page builds,
# and the pages really change the game through the logic (a potion heals,
# a slot is saved). The real Game autoload is used, so its state and save
# folder are swapped for test ones and put back afterwards.
extends GutTest

const PauseMenuFile := preload("res://presentation/menu/pause_menu.tscn")
const TEST_SAVES := "user://test_menu_saves"

var menu: PauseMenu
var _saved_state: GameState
var _saved_saves: SaveSystem


func before_each() -> void:
	_saved_state = Game.state
	_saved_saves = Game.saves
	Game.saves = SaveSystem.new(TEST_SAVES)
	for slot in Game.MANUAL_SLOTS:
		Game.saves.delete_save(slot)
	Game.state = GameState.new()
	for id in [&"nemo", &"bram", &"lin"]:
		Game.state.add_member(id)
	Game.state.location = &"test_field"
	Game.state.inventory.add(&"potion", 2)
	Game.state.inventory.add(&"lin_wind_blade_rare")
	menu = PauseMenuFile.instantiate()
	add_child_autofree(menu)


func after_each() -> void:
	for slot in Game.MANUAL_SLOTS:
		Game.saves.delete_save(slot)
	Game.state = _saved_state
	Game.saves = _saved_saves


func test_closed_until_opened() -> void:
	assert_false(menu.is_open())
	menu.open()
	assert_true(menu.is_open())
	watch_signals(menu)
	menu.close()
	assert_false(menu.is_open())
	assert_signal_emitted(menu, "closed")


func test_every_page_builds_buttons() -> void:
	menu.open()
	for page in menu._pages:
		menu.show_page(page, true)
		assert_true(page.visible, "%s is shown." % page.title_key())
		assert_gt(page._buttons().size(), 0, "%s has something to press." % page.title_key())


func test_back_goes_from_page_to_list_then_closes() -> void:
	menu.open()
	menu.show_page(menu._pages[0], true)
	assert_true(menu._focus_is_in_page())
	menu.go_back()
	assert_false(menu._focus_is_in_page(), "Back on the left list.")
	assert_true(menu.is_open())
	menu.go_back()
	assert_false(menu.is_open())


func test_potion_heals_from_the_items_page() -> void:
	Game.state.find_member(&"lin").current_hp = 10
	menu.open()
	var page: ItemsPage = menu._pages[0]
	page._on_item_pressed(Game.database.get_item(&"potion"))
	page._on_ally_pressed(&"lin")
	assert_gt(Game.state.find_member(&"lin").current_hp, 10)
	assert_eq(Game.state.inventory.count(&"potion"), 1)


func test_equip_from_the_equipment_page() -> void:
	menu.open()
	var page: EquipmentPage = menu._pages[1]
	page.selected_member = &"lin"
	menu.show_page(page, true)
	page._on_slot_pressed(EquipmentData.Slot.WEAPON)
	page._on_item_pressed(Game.database.get_item(&"lin_wind_blade_rare"))
	assert_eq(Game.state.find_member(&"lin").equipment.get(EquipmentData.Slot.WEAPON), &"lin_wind_blade_rare")


func test_save_page_saves_and_asks_before_overwriting() -> void:
	menu.open(Vector2(48, 64))
	var page: SavePage = menu._pages[5]
	menu.show_page(page, true)
	page._on_slot_pressed(1)
	assert_true(Game.saves.has_save(1))
	assert_eq(Game.saves.load_game(1).field_position, Vector2(48, 64), "The player's spot is saved.")
	# Slot 1 is now in use: the first press only asks.
	Game.state.location = &"somewhere_else"
	page._on_slot_pressed(1)
	assert_eq(Game.saves.read_summary(1).location, &"test_field", "Not overwritten yet.")
	page._on_slot_pressed(1)
	assert_eq(Game.saves.read_summary(1).location, &"somewhere_else")


func _page_texts(page: MenuPage) -> Array[String]:
	var texts: Array[String] = []
	for button in page._buttons():
		texts.append(button.text)
	return texts


func test_combo_book_shows_unknown_then_discovered_combos() -> void:
	menu.open()
	var page: SkillsPage = menu._pages[2]
	page.selected_member = &"lin"
	menu.show_page(page, true)
	page._show_book()
	assert_has(_page_texts(page), tr("UI_COMBO_UNKNOWN"), "Not pulled off yet: ???")
	Game.state.combo_book.discover(&"lin_twin_gale")
	page.refresh()
	var found := false
	for text in _page_texts(page):
		if text.begins_with(tr("COMBO_LIN_TWIN_GALE_NAME")):
			found = true
	assert_true(found, "Once discovered, the name and the steps are shown.")


func test_back_from_the_combo_book_returns_to_the_tree() -> void:
	menu.open()
	var page: SkillsPage = menu._pages[2]
	menu.show_page(page, true)
	page._show_book()
	assert_true(page.go_back(), "The page handles Back by itself.")
	assert_has(_page_texts(page), tr("UI_COMBO_BOOK"), "Back on the tree, with its Combo Book button.")
