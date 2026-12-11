# Bestiary: what the player has learned about each kind of enemy.
#
# Decided with Andrea (12 Dec 2026): the ELEMENT of an enemy is always
# visible, but its weaknesses and resistances are discovered by hitting
# it, and then stay written down, also in the save file.
#
#     bestiary.record(&"corrupted_beast", Element.Type.WIND, BattleRules.Matchup.WEAK)
#     bestiary.known_matchup(&"corrupted_beast", Element.Type.WIND)  # -> WEAK
#     bestiary.known_matchup(&"corrupted_beast", Element.Type.FIRE)  # -> -1 (never tried)
#
# Notes are kept per enemy TYPE (corrupted_beast), not per single beast:
# what you learn about one beast is true for all of them.
class_name Bestiary
extends RefCounted

const UNKNOWN := -1

# enemy id -> {attack element -> what happened}
var _notes: Dictionary[StringName, Dictionary] = {}


func record(enemy_id: StringName, element: Element.Type, result: BattleRules.Matchup) -> void:
	# A hit without element teaches nothing.
	if element == Element.Type.NONE:
		return
	if not _notes.has(enemy_id):
		_notes[enemy_id] = {}
	_notes[enemy_id][element] = result


# The matchup seen so far, or UNKNOWN if this element was never tried.
func known_matchup(enemy_id: StringName, element: Element.Type) -> int:
	return _notes.get(enemy_id, {}).get(element, UNKNOWN)


func is_known(enemy_id: StringName, element: Element.Type) -> bool:
	return known_matchup(enemy_id, element) != UNKNOWN


# Saved with NAMES ("WIND": "WEAK"), not numbers, so adding an element or a
# matchup later can't scramble old saves.
func to_dict() -> Dictionary:
	var result := {}
	for enemy_id in _notes:
		var entry := {}
		for element in _notes[enemy_id]:
			entry[Element.Type.find_key(element)] = BattleRules.Matchup.find_key(_notes[enemy_id][element])
		result[String(enemy_id)] = entry
	return result


static func from_dict(data: Dictionary) -> Bestiary:
	var bestiary := Bestiary.new()
	for enemy_id in data:
		var entry: Dictionary = data[enemy_id]
		for element_name in entry:
			var matchup_name: String = entry[element_name]
			if Element.Type.has(element_name) and BattleRules.Matchup.has(matchup_name):
				bestiary.record(StringName(enemy_id), Element.Type[element_name], BattleRules.Matchup[matchup_name])
	return bestiary
