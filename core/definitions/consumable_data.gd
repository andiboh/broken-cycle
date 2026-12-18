# An item that is used up: potions, and later antidotes, repellents...
#
# Using one in battle costs the turn (decided with Andrea, 11 Dec 2026).
class_name ConsumableData
extends ItemData

# HP given back to one ally. 0 = this item does not heal.
@export var heal_hp: int = 0
# Steps of protection from random encounters (a repellent). 0 = none.
# Used on the map for the whole party, never in battle. Scripted battles
# and creatures placed on the map are never stopped by it.
@export var repel_steps: int = 0


func _init() -> void:
	category = Category.CONSUMABLE


# Only items that actually do something in battle appear in the battle
# menu. For now that means healing.
func usable_in_battle() -> bool:
	return heal_hp > 0


func is_repellent() -> bool:
	return repel_steps > 0
