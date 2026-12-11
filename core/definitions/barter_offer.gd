# One trade offered by a merchant: give some items, receive another.
#     3 Corrupted Fang -> 1 Potion
# Some merchants trade materials instead of buying them (decided with
# Andrea, 11 Dec 2026).
class_name BarterOffer
extends Resource

@export var give_item: ItemData
@export var give_count: int = 1
@export var receive_item: ItemData
@export var receive_count: int = 1
