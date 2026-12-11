# The definition of an enemy type. Many enemies in a battle can share one EnemyData.
class_name EnemyData
extends Resource

@export var id: StringName = &""
@export var name_key: String = ""
@export var element: Element.Type = Element.Type.NONE
@export var stats: Stats
# Size of the guard bar. When it reaches zero the enemy is STAGGERED.
@export var max_guard: int = 3
@export var skills: Array[SkillData] = []
# Experience shared by the party when this enemy is beaten.
@export var experience: int = 0
# Scales (money) the party finds when this enemy is beaten.
@export var scales: int = 0
