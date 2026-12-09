# A cutscene: steps played in order (move, wait, talk, set a flag...).
# Story conditions come from StoryConditions: with blocked_by_flag and
# flag_on_finish set to the same flag, the scene plays only once.
class_name CutsceneData
extends StoryConditions

@export var id: StringName = &""
@export var steps: Array[CutsceneStep] = []
