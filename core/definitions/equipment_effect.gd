# One special effect of a piece of equipment.
#
# Rarity changes mostly the EFFECTS (decided with Andrea, 11 Dec 2026):
#   common     no effect
#   uncommon   1 small effect
#   rare       2 effects
#   epic       2 better effects
#   legendary  1 unique effect tied to the game's mechanics
#
# For now only one kind of effect really works (STAT_PERCENT). TAG effects
# are names that future systems will look for, like the skill tree's
# effect tags: the data can already describe them.
class_name EquipmentEffect
extends Resource

enum Kind {
	# Raises a stat by a percentage: stat = "speed", value = 3 -> +3% speed.
	STAT_PERCENT,
	# A named passive effect that another system checks with
	# EquipmentRules.has_effect (e.g. the transformation, when it exists).
	TAG,
}

@export var kind: Kind = Kind.STAT_PERCENT
# For STAT_PERCENT: "max_hp", "attack", "defense", "magic", "resistance"
# or "speed".
@export var stat: StringName = &""
# For TAG: the effect's name, for example &"soul_charge_up".
@export var tag: StringName = &""
# How strong the effect is (a percentage for STAT_PERCENT).
@export var value: int = 0
# What the menu shows, for example "Speed +3%".
@export var description_key: String = ""
