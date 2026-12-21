# How a new game begins: who is in the party and where the player starts.
# Kept as data so the opening can change without touching code.
class_name NewGameData
extends Resource

@export var starting_party: Array[StringName] = []
@export var starting_location: StringName = &""
# Scales in the purse at the start.
@export var starting_scales: int = 0
# Items in the bag at the start. One entry = one item.
@export var starting_items: Array[ItemData] = []
# Told before the first map opens. Null = straight to the map.
@export var prologue: NarrationData
