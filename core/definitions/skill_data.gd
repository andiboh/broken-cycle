# One action a fighter can use in battle: a basic attack, a spell, a technique.
class_name SkillData
extends Resource

enum Kind { PHYSICAL, MAGICAL }
enum Target { SINGLE_ENEMY, ALL_ENEMIES, SELF, SINGLE_ALLY, ALL_ALLIES }
# What kind of action this is. Some battle bars care about it:
#   BASIC_ATTACK    the plain Attack command: charges the transformation a little
#   TECHNIQUE       any other attack (Combo branch, form techniques...)
#   SUPPORT         buffs and help for allies: charges the squad bar
#   PAIR_TECHNIQUE  a technique done by two companions: charges the squad bar more
enum Category { TECHNIQUE, BASIC_ATTACK, SUPPORT, PAIR_TECHNIQUE }
# What a skill does to the allies it targets (attacks on enemies always hit):
#   NONE          nothing of its own yet
#   PARTY_SHIELD  every target takes less damage until the user's next turn
#                 (Bram's Stone Shield; how much is in the balance file)
enum Effect { NONE, PARTY_SHIELD }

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
@export var category: Category = Category.TECHNIQUE
@export var effect: Effect = Effect.NONE


# True for skills used on the party (support, healing), false for attacks.
func targets_allies() -> bool:
	return target in [Target.SELF, Target.SINGLE_ALLY, Target.ALL_ALLIES]
