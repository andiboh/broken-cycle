# A companion joins the party (Bram and Lin after the attack on the
# village). They start fighting if there is room among the 3.
class_name JoinPartyStep
extends CutsceneStep

# The id of the character, the same as their CharacterData (e.g. &"bram").
@export var member_id: StringName = &""
