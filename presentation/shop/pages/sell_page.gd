# Sell page: everything in the bag that can be sold, at half price, one
# per press. Key items never show up (they can't leave the bag).
class_name SellPage
extends ShopPage

# The pockets of the bag, in the same order as the pause menu.
const CATEGORY_ORDER: Array[ItemData.Category] = [
	ItemData.Category.CONSUMABLE,
	ItemData.Category.EQUIPMENT,
	ItemData.Category.MATERIAL,
]


func title_key() -> String:
	return "UI_SELL"


func refresh() -> void:
	clear()
	var list := add_scroll_list()
	var anything := false
	for category in CATEGORY_ORDER:
		var ids := state.inventory.ids_in_category(category, database)
		var sellable: Array[ItemData] = []
		for item_id in ids:
			var item := database.get_item(item_id)
			if item != null and item.can_be_sold():
				sellable.append(item)
		if sellable.is_empty():
			continue
		anything = true
		add_label(list, tr("ITEM_CATEGORY_" + ItemData.Category.find_key(category)), Color(1, 0.85, 0.45))
		for item in sellable:
			var text := tr("UI_SHOP_SELL_ROW") % [tr(item.name_key), state.inventory.count(item.id), Shop.sell_price(item)]
			add_button(list, text, _on_item_pressed.bind(item), item_hint(item))
	if not anything:
		add_label(list, tr("UI_SHOP_NOTHING_TO_SELL"))


func _on_item_pressed(item: ItemData) -> void:
	var message := tr("UI_NOT_USABLE_HERE")
	if Shop.sell(shop, state.inventory, item):
		message = tr("UI_SHOP_SOLD") % [tr(item.name_key), Shop.sell_price(item)]
		scales_changed.emit()
	refresh_with_message(message)
