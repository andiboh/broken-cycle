# The shop window: the lists it shows and what pressing a row does.
# Buying and selling themselves are Shop's rules (tests/unit/inventory/
# test_shop.gd); here we check that the window calls them and shows it.
extends GutTest

const ShopScreenScene := preload("res://presentation/shop/shop_screen.tscn")

var db: GameDatabase
var state: GameState
var screen: ShopScreen


func before_each() -> void:
	db = GameDatabase.load_from()
	state = GameState.new()
	for id in [&"nemo", &"bram", &"lin"]:
		state.add_member(id)
	screen = ShopScreenScene.instantiate()
	add_child_autofree(screen)


func _buttons_with(text: String) -> Array[Button]:
	var found: Array[Button] = []
	for node in screen.current_page().find_children("*", "Button", true, false):
		if node.text.contains(text) and not node.is_queued_for_deletion():
			found.append(node)
	return found


func test_the_store_sells_potions_and_repellents_and_buys_nothing() -> void:
	screen.open(load("res://data/shops/hollen_store.tres"), state, db)
	assert_true(screen.is_open())
	assert_true(screen.current_page() is BuyPage)
	assert_eq(_buttons_with(tr("ITEM_POTION_NAME")).size(), 1)
	assert_eq(_buttons_with(tr("ITEM_REPELLENT_NAME")).size(), 1)
	assert_eq(screen._pages.size(), 1, "No Sell page: this merchant buys nothing.")


func test_pressing_a_row_buys_one() -> void:
	state.inventory.add_scales(100)
	screen.open(load("res://data/shops/hollen_store.tres"), state, db)
	_buttons_with(tr("ITEM_REPELLENT_NAME"))[0].pressed.emit()
	assert_eq(state.inventory.count(&"repellent"), 1)
	assert_eq(state.inventory.scales, 60)
	assert_eq(screen._scales_label.text, tr("UI_SCALES_AMOUNT") % 60, "The Scales on screen follow.")


func test_without_enough_scales_nothing_is_bought() -> void:
	state.inventory.add_scales(10)
	screen.open(load("res://data/shops/hollen_store.tres"), state, db)
	_buttons_with(tr("ITEM_POTION_NAME"))[0].pressed.emit()
	assert_eq(state.inventory.count(&"potion"), 0)
	assert_eq(state.inventory.scales, 10)
	assert_eq(screen._hint_label.text, tr("UI_SHOP_NOT_ENOUGH_SCALES"))


func test_the_smithy_sells_the_first_equipment() -> void:
	screen.open(load("res://data/shops/hollen_smithy.tres"), state, db)
	for item_id in [&"nemo_traveler_sword_common", &"bram_oak_mace_common", &"lin_wind_dagger_common",
			&"leather_jerkin_common", &"copper_amulet_uncommon"]:
		assert_eq(_buttons_with(tr(db.get_item(item_id).name_key)).size(), 1, String(item_id))


func test_the_smithy_buys_materials_but_never_key_items() -> void:
	state.inventory.add(&"corrupted_fang", 3)
	state.inventory.add(&"shell_fragment")
	screen.open(load("res://data/shops/hollen_smithy.tres"), state, db)
	screen.show_page(screen._pages[1], true)
	assert_true(screen.current_page() is SellPage)
	assert_eq(_buttons_with(tr("ITEM_SHELL_FRAGMENT_NAME")).size(), 0, "Key items never show up.")
	var fang: ItemData = db.get_item(&"corrupted_fang")
	_buttons_with(tr(fang.name_key))[0].pressed.emit()
	assert_eq(state.inventory.count(&"corrupted_fang"), 2)
	assert_eq(state.inventory.scales, Shop.sell_price(fang))


func test_leaving_closes_the_window_and_says_so() -> void:
	screen.open(load("res://data/shops/hollen_store.tres"), state, db)
	watch_signals(screen)
	screen.close()
	assert_false(screen.is_open())
	assert_signal_emitted(screen, "closed")
