# One action a fighter can use in battle: a basic attack, a spell, a technique.
class_name SkillData
extends Resource

enum Kind { PHYSICAL, MAGICAL }
enum Target { SINGLE_ENEMY, ALL_ENEMIES, SELF, SINGLE_ALLY, ALL_ALLIES }

# Logical id, unique among skills. Code refers to skills by this id.
@export var id: StringName = &""
# Keys into the localization file, not the visible text itself.
@export var name_key: String = ""
@export var description_key: String = ""

@export var kind: Kind = Kind.PHYSICAL
@export var target: Target = Target.SINGLE_ENEMY
@export var element: Element.Type = Element.Type.NONE
# How hard the skill hits before stats are applied.
@export var power: int = 10
# How much of an enemy's guard bar this skill breaks.
@export var guard_damage: int = 1
