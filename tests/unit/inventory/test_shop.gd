# Tests for buying, selling and bartering.
extends GutTest

var db: GameDatabase
var shop: ShopData
var bag: Inventory
var potion: ItemData
var fang: ItemData


func before_each() -> void:
	db = GameDatabase.load_from()
	shop = load("res://data/shops/test_shop.tres")
	bag = Inventory.new()
	potion = db.get_item(&"potion")
	fang = db.get_item(&"corrupted_fang")


func test_buy_spends_scales() -> void:
	bag.add_scales(100)
	assert_true(Shop.buy(shop, bag, potion, 2))
	assert_eq(bag.scales, 100 - potion.price * 2)
	assert_eq(bag.count(&"potion"), 2)


func test_cannot_buy_without_enough_scales() -> void:
	bag.add_scales(potion.price - 1)
	assert_false(Shop.buy(shop, bag, potion))
	assert_eq(bag.scales, potion.price - 1)
	assert_eq(bag.count(&"potion"), 0)


func test_cannot_buy_what_the_shop_does_not_sell() -> void:
	bag.add_scales(1000)
	assert_false(Shop.buy(shop, bag, fang))


func test_cannot_buy_past_99() -> void:
	bag.add_scales(10000)
	bag.add(&"potion", 98)
	assert_false(Shop.buy(shop, bag, potion, 2))
	assert_eq(bag.scales, 10000, "No Scales lost.")
	assert_true(Shop.buy(shop, bag, potion, 1))


func test_sell_gives_half_the_price() -> void:
	var blade: EquipmentData = db.get_item(&"lin_wind_blade_common")
	bag.add(blade.id)
	assert_true(Shop.sell(shop, bag, blade))
	assert_eq(bag.scales, blade.price / 2)
	assert_eq(Shop.sell_price(fang), fang.price / 2)


func test_key_items_cannot_be_sold() -> void:
	var key := ItemData.new()
	key.id = &"old_key"
	key.category = ItemData.Category.KEY_ITEM
	key.price = 100
	bag.add(key.id)
	assert_false(Shop.sell(shop, bag, key))
	assert_eq(bag.count(key.id), 1)


func test_cannot_sell_what_you_do_not_have() -> void:
	assert_false(Shop.sell(shop, bag, fang))
	bag.add(fang.id)
	assert_false(Shop.sell(shop, bag, fang, 2))


func test_mythic_materials_can_be_sold_but_say_not_to() -> void:
	# Decided with Andrea: they can be sold, the description only warns.
	var stone := db.get_item(&"pulsing_stone")
	assert_true(stone.can_be_sold())
	TranslationServer.set_locale("it")
	assert_eq(tr(stone.description_key), "Pulsa di un'energia antica. Separarsene sembra un errore.")


func test_barter() -> void:
	var offer: BarterOffer = shop.barter_offers[0]
	bag.add(&"corrupted_fang", 2)
	assert_false(Shop.barter(shop, bag, offer), "3 fangs are needed.")
	bag.add(&"corrupted_fang")
	assert_true(Shop.barter(shop, bag, offer))
	assert_eq(bag.count(&"corrupted_fang"), 0)
	assert_eq(bag.count(&"potion"), 1)


func test_barter_refused_when_the_bag_is_full() -> void:
	var offer: BarterOffer = shop.barter_offers[0]
	bag.add(&"corrupted_fang", 3)
	bag.add(&"potion", 99)
	assert_false(Shop.barter(shop, bag, offer))
	assert_eq(bag.count(&"corrupted_fang"), 3, "Nothing given away.")
