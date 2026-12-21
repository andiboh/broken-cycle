# One member goes on ALONE (a shrine trial: only the chosen one may enter),
# or, with an empty member_id, the party is together again.
#
# The player then walks with that member: the map swaps the leader's look
# and, if take_place_of is set, puts the player where that actor stands
# (the actor who walked to the shrine's threshold) and hides the actor.
# Battles in the meantime are fought by that member alone (BattleParty).
class_name SoloStep
extends CutsceneStep

# The member who goes on alone. Empty = back to the whole party.
@export var member_id: StringName = &""
# Optional: an actor on the map whose place the player takes.
@export var take_place_of: StringName = &""
