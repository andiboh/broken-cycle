# Inventory: the party's shared bag and purse.
#
#   - one bag for everyone, no weight limit,
#   - at most max_stack() (99, in the balance file) of each item,
#   - Scales are the money.
# (Decided with Andrea, 11 Dec 2026.)
#
# The bag only stores item ids and how many there are. What an item IS
# (name, price, category) is read from its data file through the
# GameDatabase, so the save file stays small and data changes don't break
# old saves.
#
#     var bag := Inventory.new()
#     bag.add(&"potion", 3)       # -> 3 (how many really went in)
#     bag.remove(&"potion")       # -> true
#     bag.count(&"potion")        # -> 2
#     bag.add_scales(50)
class_name Inventory
extends RefCounted

# How many of one item fit in the bag (99, from the balance file).
static func max_stack() -> int:
	return GameBalance.current().max_stack

signal items_changed
signal scales_changed(scales: int)

# Item id -> how many. A Dictionary keeps the order items were first
# picked up, so the menu can show them in that order.
var _counts: Dictionary[StringName, int] = {}
var scales: int = 0


func count(item_id: StringName) -> int:
	return _counts.get(item_id, 0)


func has(item_id: StringName, amount: int = 1) -> bool:
	return count(item_id) >= amount


# Every item id in the bag, in the order they were picked up.
func item_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(_counts.keys())
	return ids


# How many more of this item fit before reaching 99.
func room_for(item_id: StringName) -> int:
	return max_stack() - count(item_id)


# Adds up to `amount` items. Anything above 99 is lost, so the function
# returns how many really went in (the shop uses it to refuse a purchase
# that doesn't fit).
func add(item_id: StringName, amount: int = 1) -> int:
	if item_id == &"" or amount <= 0:
		return 0
	var added := mini(amount, room_for(item_id))
	if added > 0:
		_counts[item_id] = count(item_id) + added
		items_changed.emit()
	return added


# Takes `amount` items out. All or nothing: returns false (and changes
# nothing) if there aren't enough.
func remove(item_id: StringName, amount: int = 1) -> bool:
	if amount <= 0 or not has(item_id, amount):
		return false
	_counts[item_id] -= amount
	if _counts[item_id] == 0:
		_counts.erase(item_id)
	items_changed.emit()
	return true


# Throwing items away. Key items refuse: the story needs them.
func discard(item: ItemData, amount: int = 1) -> bool:
	if item == null or not item.can_be_discarded():
		return false
	return remove(item.id, amount)


# The ids of the items in one pocket of the bag (for the menu tabs).
func ids_in_category(category: ItemData.Category, database: GameDatabase) -> Array[StringName]:
	var ids: Array[StringName] = []
	for item_id in _counts:
		var item := database.get_item(item_id)
		if item != null and item.category == category:
			ids.append(item_id)
	return ids


# --- Scales ----------------------------------------------------------------

func add_scales(amount: int) -> void:
	if amount <= 0:
		return
	scales += amount
	scales_changed.emit(scales)


# All or nothing: false (and nothing spent) if the purse is too light.
func spend_scales(amount: int) -> bool:
	if amount < 0 or amount > scales:
		return false
	scales -= amount
	scales_changed.emit(scales)
	return true


# A separate bag with the same contents (the battle works on a copy).
func copy() -> Inventory:
	return Inventory.from_dict(to_dict())


# --- Saving ------------------------------------------------------------------

# A list (not a dictionary) so the order of the bag survives the JSON file.
func to_dict() -> Dictionary:
	var item_list: Array = []
	for item_id in _counts:
		item_list.append({"id": String(item_id), "count": _counts[item_id]})
	return {"scales": scales, "items": item_list}


static func from_dict(data: Dictionary) -> Inventory:
	var bag := Inventory.new()
	bag.scales = maxi(int(data.get("scales", 0)), 0)
	for entry in data.get("items", []):
		# add() also enforces the 99 limit on hand-edited saves.
		bag.add(StringName(entry.get("id", "")), int(entry.get("count", 0)))
	return bag
