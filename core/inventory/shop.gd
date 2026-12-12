# Shop: buying, selling and bartering. Plain logic, no menus.
#
# Rules (decided with Andrea, 11 Dec 2026):
#   - things are paid in Scales,
#   - selling gives back half the price (rounded down),
#   - key items can't be sold,
#   - some merchants trade materials (BarterOffer).
#
# Every function is "all or nothing": if something is missing (Scales,
# room in the bag, items to give) it returns false and changes nothing.
class_name Shop
extends RefCounted

# The divisor (2 = half price) is in the balance file (GameBalance).
static func sell_price(item: ItemData) -> int:
	return item.price / maxi(GameBalance.current().sell_price_divisor, 1)


static func can_buy(shop: ShopData, inventory: Inventory, item: ItemData, amount: int = 1) -> bool:
	return (amount > 0
		and shop.items_for_sale.has(item)
		and inventory.scales >= item.price * amount
		and inventory.room_for(item.id) >= amount)


static func buy(shop: ShopData, inventory: Inventory, item: ItemData, amount: int = 1) -> bool:
	if not can_buy(shop, inventory, item, amount):
		return false
	inventory.spend_scales(item.price * amount)
	inventory.add(item.id, amount)
	return true


static func can_sell(shop: ShopData, inventory: Inventory, item: ItemData, amount: int = 1) -> bool:
	return shop.buys_items and amount > 0 and item.can_be_sold() and inventory.has(item.id, amount)


static func sell(shop: ShopData, inventory: Inventory, item: ItemData, amount: int = 1) -> bool:
	if not can_sell(shop, inventory, item, amount):
		return false
	inventory.remove(item.id, amount)
	inventory.add_scales(sell_price(item) * amount)
	return true


static func can_barter(shop: ShopData, inventory: Inventory, offer: BarterOffer) -> bool:
	if not shop.barter_offers.has(offer):
		return false
	if not inventory.has(offer.give_item.id, offer.give_count):
		return false
	# The items given away free their place first if they are the same item.
	var room := inventory.room_for(offer.receive_item.id)
	if offer.give_item.id == offer.receive_item.id:
		room += offer.give_count
	return room >= offer.receive_count


static func barter(shop: ShopData, inventory: Inventory, offer: BarterOffer) -> bool:
	if not can_barter(shop, inventory, offer):
		return false
	inventory.remove(offer.give_item.id, offer.give_count)
	inventory.add(offer.receive_item.id, offer.receive_count)
	return true
