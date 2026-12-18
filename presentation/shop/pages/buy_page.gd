# Buy page: what the merchant sells, one per press.
#
#   Potion · 30 Scales (in bag: 3)   --press-->  Shop.buy -> one more
#
# One per press keeps it simple on a phone: to buy five, tap five times.
class_name BuyPage
extends ShopPage


func title_key() -> String:
	return "UI_BUY"


func refresh() -> void:
	clear()
	var list := add_scroll_list()
	for item in shop.items_for_sale:
		var text := tr("UI_SHOP_BUY_ROW") % [_name(item), item.price, state.inventory.count(item.id)]
		var button := add_button(list, text, _on_item_pressed.bind(item), item_hint(item))
		# Too expensive: still shown, but greyed, so the player knows it exists.
		if state.inventory.scales < item.price:
			button.modulate = Color(1, 1, 1, 0.5)


func _name(item: ItemData) -> String:
	if item is EquipmentData:
		return tr("UI_ITEM_RARITY") % [tr(item.name_key), tr("RARITY_" + EquipmentData.Rarity.find_key((item as EquipmentData).rarity))]
	return tr(item.name_key)


func _on_item_pressed(item: ItemData) -> void:
	var message: String
	if Shop.buy(shop, state.inventory, item):
		message = tr("UI_SHOP_BOUGHT") % [tr(item.name_key), state.inventory.count(item.id)]
		scales_changed.emit()
	elif state.inventory.scales < item.price:
		message = tr("UI_SHOP_NOT_ENOUGH_SCALES")
	else:
		message = tr("UI_SHOP_BAG_FULL") % tr(item.name_key)
	refresh_with_message(message)
