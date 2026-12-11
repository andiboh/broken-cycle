# One shop: what it sells and which trades it offers.
# A merchant on a map will point at one of these files.
class_name ShopData
extends Resource

@export var id: StringName = &""
@export var name_key: String = ""
# Sold for their price in Scales, as many as the player wants.
@export var items_for_sale: Array[ItemData] = []
# Material trades. Empty = this merchant does not barter.
@export var barter_offers: Array[BarterOffer] = []
# Does this merchant buy things from the player?
@export var buys_items: bool = true
