# How much each stat grows at every level up, for one character.
#
# Stats grow in a straight line (decided with Andrea, 11 Dec 2026):
#     stat at level L = base stat + growth x (L - 1)
# Growth can have decimals: +1.6 attack per level means +8 after five
# levels. Speed grows very little on purpose: it decides how often you act
# on the turn timeline, so it must stay close between characters.
class_name StatGrowth
extends Resource

@export var max_hp: float = 0.0
@export var attack: float = 0.0
@export var defense: float = 0.0
@export var magic: float = 0.0
@export var resistance: float = 0.0
@export var speed: float = 0.0
