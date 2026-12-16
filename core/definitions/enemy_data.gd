# The definition of an enemy type. Many enemies in a battle can share one EnemyData.
class_name EnemyData
extends Resource

@export var id: StringName = &""
@export var name_key: String = ""
@export var element: Element.Type = Element.Type.NONE
@export var stats: Stats
# Elements this enemy resists ON TOP of what its own element resists.
# NONE in the list = it also resists plain hits with no element (the
# basic attack). Used for armoured creatures and bosses: the Blackfrost
# brute of Brenna resists NONE, EARTH and WIND, so only Nemo's Primordial
# hits it fully.
@export var resisted_elements: Array[Element.Type] = []
# Size of the guard bar. When it reaches zero the guard is broken: the
# enemy shows a BREACH ("VARCO" in Italian), loses its next turn and takes
# more damage. In the code this state is still called "staggered".
@export var max_guard: int = 3
@export var skills: Array[SkillData] = []
# Experience shared by the party when this enemy is beaten.
@export var experience: int = 0
# Scales (money) the party finds when this enemy is beaten.
@export var scales: int = 0
