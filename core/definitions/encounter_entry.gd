# One possible fight in an encounter table, with how likely it is.
class_name EncounterEntry
extends Resource

@export var battle: BattleSetup
# Relative chance: an entry with weight 2 shows up twice as often as one with weight 1.
@export var weight: int = 1
