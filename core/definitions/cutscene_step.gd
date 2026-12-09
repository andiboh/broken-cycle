# One step of a cutscene. This base class does nothing by itself: the real
# steps (MoveStep, WaitStep, DialogueStep, SetFlagStep) extend it.
# In the Inspector, when you add a step to a cutscene, you pick which kind.
class_name CutsceneStep
extends Resource
