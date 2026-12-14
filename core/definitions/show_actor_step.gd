# Makes a character on the map appear or disappear (the creatures that burst
# into the feast, a companion who leaves the scene).
# A hidden character can't be seen, touched or talked to.
#
# This only lasts while the map is open. To make it last (the character is
# gone for good), also set a story flag and use the character's
# appears_if_flag / gone_if_flag on the map.
class_name ShowActorStep
extends CutsceneStep

@export var actor_id: StringName = &""
@export var visible: bool = true
