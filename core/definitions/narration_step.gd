# Leaves the map for a narration (the end of the chapter).
#
# Like GoToLocationStep, the screen goes dark with this step but the map is
# left only when the cutscene ENDS, so its flag_on_finish is already set.
# Put it last.
class_name NarrationStep
extends CutsceneStep

@export var narration: NarrationData
@export var fade_seconds: float = 1.5
