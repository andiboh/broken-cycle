# The numbers that describe how strong a fighter is.
# Used by both party members and enemies.
class_name Stats
extends Resource

@export var max_hp: int = 100
@export var attack: int = 10   # physical damage dealt
@export var defense: int = 10  # physical damage taken is reduced by this
@export var magic: int = 10    # elemental / magical damage dealt
@export var resistance: int = 10  # magical damage taken is reduced by this
@export var speed: int = 10    # higher speed acts earlier on the turn timeline
