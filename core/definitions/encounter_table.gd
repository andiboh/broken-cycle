# The random encounters of one area (a field, a dungeon floor...).
#
# After each fight the game picks how many steps the player can walk before
# the next one: a random number between min_steps and max_steps.
# This avoids two fights in a row and endless walks with no fight at all.
class_name EncounterTable
extends Resource

@export var entries: Array[EncounterEntry] = []
@export var min_steps: int = 12
@export var max_steps: int = 24
