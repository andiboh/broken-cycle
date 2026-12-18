# What the shop's pages have in common: they are pause menu pages
# (MenuPage gives the buttons, lists and hint line) that also know the
# shop, and tell the window when the Scales change.
class_name ShopPage
extends MenuPage

signal scales_changed

var shop: ShopData


# The text shown in the hint line for an item: its description, and for
# equipment also what it gives and who can wear it.
func item_hint(item: ItemData) -> String:
	var text := tr(item.description_key)
	if item is EquipmentData:
		text += "\n" + UiText.equipment_summary(item, database)
	return text
