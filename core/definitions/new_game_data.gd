# How a new game begins: who is in the party and where the player starts.
# Kept as data so the opening can change without touching code.
class_name NewGameData
extends Resource

@export var starting_party: Array[StringName] = []
@export var starting_location: StringName = &""
