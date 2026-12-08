# The elements of the world and which one beats which.
#
# Two triangles, each element beats the next one:
#   Water > Fire > Ice > Water
#   Lightning > Wind > Earth > Lightning
# PRIMORDIAL (Nemo) and ANTI (Ilvar) sit outside both triangles.
#
# This file only says WHO beats WHOM. How much extra damage that means
# is a battle rule and lives with the battle logic.
class_name Element
extends RefCounted

# Data files store elements as numbers (0, 1, 2...), so NEVER reorder or
# remove entries: only add new ones at the end.
enum Type {
	NONE,
	WATER,
	FIRE,
	ICE,
	LIGHTNING,
	WIND,
	EARTH,
	PRIMORDIAL,
	ANTI,
}

# For each element, the one it is strong against.
const _STRONG_AGAINST := {
	Type.WATER: Type.FIRE,
	Type.FIRE: Type.ICE,
	Type.ICE: Type.WATER,
	Type.LIGHTNING: Type.WIND,
	Type.WIND: Type.EARTH,
	Type.EARTH: Type.LIGHTNING,
}


static func is_strong_against(attacker: Type, defender: Type) -> bool:
	return _STRONG_AGAINST.get(attacker, Type.NONE) == defender and defender != Type.NONE


static func is_weak_against(attacker: Type, defender: Type) -> bool:
	return is_strong_against(defender, attacker)
