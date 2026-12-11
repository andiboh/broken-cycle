# Anything that can sit in the party's bag: a potion, a sword, a key, a
# material. One data file per item, in data/items/<category>/.
#
# Consumables and equipment have their own scripts (ConsumableData,
# EquipmentData) that add what they need. Key items and materials are
# plain ItemData: all they need is a name, a description and a price.
#
# Rules (decided with Andrea, 11 Dec 2026):
#   - one shared bag, no weight, at most 99 of each item (see Inventory),
#   - key items can't be sold or thrown away,
#   - items sell for half their price (see Shop).
class_name ItemData
extends Resource

# The four pockets of the bag.
enum Category { CONSUMABLE, EQUIPMENT, KEY_ITEM, MATERIAL }

# Logical id, unique among items. Saves remember items by this id.
@export var id: StringName = &""
@export var name_key: String = ""
# The description is also how the game "talks" to the player: a material
# meant to be sold says so, one needed for a quest says so, and the rare
# ones for the Mythic set hint that you should keep them.
@export var description_key: String = ""
@export var category: Category = Category.MATERIAL
# What a shop asks for it, in Scales. Selling gives half (see Shop).
# 0 = no shop sells it and it is worth nothing.
@export var price: int = 0


func is_key_item() -> bool:
	return category == Category.KEY_ITEM


# Key items move the story forward: they can never leave the bag.
func can_be_sold() -> bool:
	return not is_key_item() and price > 0


func can_be_discarded() -> bool:
	return not is_key_item()
