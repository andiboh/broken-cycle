# One node of a character's skill tree: something you buy with skill points.
#
# A node can give any mix of three rewards:
#   - a stat bonus (flat "+2 speed" or percent "+5% attack"),
#   - a new skill to use in battle,
#   - a passive "effect tag", a name that another system will look for
#     (for example the transformation, which does not exist yet).
class_name SkillTreeNode
extends Resource

# The four branches, the same for every character (decided 11 Dec 2026).
# Each character "colours" them with their own nodes.
enum Branch { COMBO, MAGIC, SUPPORT, SOUL }

# Unique inside its tree: the save file remembers unlocked nodes by id.
@export var id: StringName = &""
@export var name_key: String = ""
@export var description_key: String = ""
@export var branch: Branch = Branch.COMBO
# Skill points needed. Deeper nodes cost more: 1, 2, 3 or 5.
@export var cost: int = 1
# The node that must be unlocked first. Empty = first node of its branch.
@export var requires: StringName = &""
# Some Soul nodes stay locked until the character passes the matching
# trial in their shrine (shrine level = transformation level).
# 0 = no shrine needed.
@export var required_shrine_level: int = 0

@export_group("Rewards")
# Name of the stat to raise: "max_hp", "attack", "defense", "magic",
# "resistance" or "speed". Empty = no stat bonus.
@export var stat: StringName = &""
@export var flat_bonus: int = 0
# Percent bonus, applied after the flat bonuses: 5 means +5%.
@export var percent_bonus: int = 0
# A new skill for the battle menu. Null = none.
@export var unlocks_skill: SkillData
# A passive effect that other systems check by name, for example
# &"soul_charge_on_stagger". Empty = none.
@export var effect: StringName = &""
