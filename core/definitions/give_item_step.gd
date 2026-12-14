# Puts items and/or Scales in the bag (a gift from a villager, a reward
# at the end of a scene). Usually followed by a dialogue that tells the
# player what they got.
class_name GiveItemStep
extends CutsceneStep

# Empty = no item, only Scales.
@export var item_id: StringName = &""
@export var amount: int = 1
@export var scales: int = 0
