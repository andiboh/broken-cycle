# Takes the party to another map at the end of a scene (the night passes
# and Nemo wakes up in Bram's house; the shrine's light carries Lin away).
#
# The screen goes dark at once with this step, but the trip itself happens
# when the cutscene ENDS, so the scene's flag_on_finish is already set (and
# saved by the automatic save of the new place). Put it last, or keep after
# it only steps that make sense in the dark (a flag, a gift).
class_name GoToLocationStep
extends CutsceneStep

# The place to go (a key of Game.LOCATION_SCENES, e.g. &"village").
@export var location_id: StringName = &""
# Where to appear there: the entry_id of a MapEntry on that map.
@export var entry_id: StringName = &""
@export var fade_seconds: float = 0.8
