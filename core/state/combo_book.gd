# The Combo Book: the secret combos the player has already pulled off.
#
# The first time a secret sequence lands in battle, its id is written here
# (and saved). The pause menu shows the book: discovered combos with their
# steps, the others as "???".
class_name ComboBook
extends RefCounted

var _discovered: Array[StringName] = []


# Writes a combo in the book. Returns true the FIRST time only.
func discover(combo_id: StringName) -> bool:
	if _discovered.has(combo_id):
		return false
	_discovered.append(combo_id)
	return true


func has(combo_id: StringName) -> bool:
	return _discovered.has(combo_id)


func discovered() -> Array[StringName]:
	return _discovered.duplicate()


func to_list() -> Array:
	var result: Array = []
	for combo_id in _discovered:
		result.append(String(combo_id))
	return result


static func from_list(data: Array) -> ComboBook:
	var book := ComboBook.new()
	for combo_id in data:
		book.discover(StringName(combo_id))
	return book
