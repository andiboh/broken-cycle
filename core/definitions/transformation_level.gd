# One level of a dragon form: what the form gives after one more shrine trial.
#
# Level 1 = first trial passed, level 2 = second trial... (decided with
# Andrea: the shrine decides the POWER of the form, the Soul branch of the
# skill tree decides its STYLE).
class_name TransformationLevel
extends Resource

# Added to the character's stats while transformed. Stats here are a
# BONUS, not the final value: +6 attack, +4 speed...
@export var bonus: Stats
# The skills of the form. While transformed these REPLACE the normal ones
# (put a basic attack in the list too, or the form has no plain Attack).
@export var skills: Array[SkillData] = []
# Turns added to the base duration (GameBalance.transformation_base_turns).
@export var extra_turns: int = 0
