# Inn: paying for a night's sleep. Plain logic, no screens.
#
# Rule (decided with Andrea, 18 Dec 2026): sleeping at an inn costs Scales
# and brings the whole party back to full HP, the members who are not
# fighting too. Like Shop, it is "all or nothing": without enough Scales
# nothing changes.
class_name Inn
extends RefCounted


static func can_rest(state: GameState, price: int) -> bool:
	return price >= 0 and state.inventory.scales >= price


# Pays and heals. Returns false (and changes nothing) if the party can't pay.
static func rest(state: GameState, price: int) -> bool:
	if not can_rest(state, price):
		return false
	state.inventory.spend_scales(price)
	state.heal_party()
	return true
