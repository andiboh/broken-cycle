# Tests for the shared bag and the Scales.
extends GutTest

var bag: Inventory


func before_each() -> void:
	bag = Inventory.new()


func test_add_and_count() -> void:
	assert_eq(bag.add(&"potion", 3), 3)
	assert_eq(bag.count(&"potion"), 3)
	assert_true(bag.has(&"potion", 3))
	assert_false(bag.has(&"potion", 4))
	assert_eq(bag.count(&"ether"), 0)


func test_at_most_99_of_each_item() -> void:
	bag.add(&"potion", 97)
	assert_eq(bag.add(&"potion", 5), 2, "Only 2 more fit.")
	assert_eq(bag.count(&"potion"), Inventory.max_stack())
	assert_eq(bag.add(&"potion"), 0)
	assert_eq(bag.add(&"corrupted_fang", 99), 99, "The limit is per item, not for the whole bag.")


func test_remove_is_all_or_nothing() -> void:
	bag.add(&"potion", 2)
	assert_false(bag.remove(&"potion", 3))
	assert_eq(bag.count(&"potion"), 2)
	assert_true(bag.remove(&"potion", 2))
	assert_false(bag.item_ids().has(&"potion"), "An empty stack leaves the bag.")


func test_items_keep_the_order_they_were_found() -> void:
	bag.add(&"b")
	bag.add(&"a")
	bag.add(&"b")
	assert_eq(bag.item_ids(), [&"b", &"a"] as Array[StringName])


func test_key_items_cannot_be_discarded() -> void:
	var key := ItemData.new()
	key.id = &"old_key"
	key.category = ItemData.Category.KEY_ITEM
	bag.add(key.id)
	assert_false(bag.discard(key))
	assert_eq(bag.count(key.id), 1)
	var fang := ItemData.new()
	fang.id = &"fang"
	bag.add(fang.id)
	assert_true(bag.discard(fang))


func test_items_by_category() -> void:
	var db := GameDatabase.load_from()
	bag.add(&"potion")
	bag.add(&"corrupted_fang")
	bag.add(&"lin_wind_blade_common")
	assert_eq(bag.ids_in_category(ItemData.Category.CONSUMABLE, db), [&"potion"] as Array[StringName])
	assert_eq(bag.ids_in_category(ItemData.Category.MATERIAL, db), [&"corrupted_fang"] as Array[StringName])
	assert_eq(bag.ids_in_category(ItemData.Category.EQUIPMENT, db), [&"lin_wind_blade_common"] as Array[StringName])
	assert_true(bag.ids_in_category(ItemData.Category.KEY_ITEM, db).is_empty())


func test_scales() -> void:
	watch_signals(bag)
	bag.add_scales(50)
	assert_signal_emitted_with_parameters(bag, "scales_changed", [50])
	assert_false(bag.spend_scales(60), "Not enough Scales.")
	assert_eq(bag.scales, 50)
	assert_true(bag.spend_scales(20))
	assert_eq(bag.scales, 30)


func test_copy_is_independent() -> void:
	bag.add(&"potion", 2)
	var other := bag.copy()
	other.remove(&"potion")
	assert_eq(bag.count(&"potion"), 2)
	assert_eq(other.count(&"potion"), 1)


func test_round_trip_through_json() -> void:
	bag.add(&"potion", 4)
	bag.add(&"corrupted_fang", 2)
	bag.add_scales(123)
	var data: Dictionary = JSON.parse_string(JSON.stringify(bag.to_dict()))
	var loaded := Inventory.from_dict(data)
	assert_eq(loaded.scales, 123)
	assert_eq(loaded.count(&"potion"), 4)
	assert_eq(loaded.item_ids(), [&"potion", &"corrupted_fang"] as Array[StringName])
