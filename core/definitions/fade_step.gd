# Fades the screen to a color (usually black) or back from it.
# Two FadeSteps around other steps make a "cut": time passes, or people
# move while the player can't see them.
#   to_black = true  -> the screen goes dark
#   to_black = false -> the picture comes back
class_name FadeStep
extends CutsceneStep

@export var to_black: bool = true
# How long the fade lasts. 0 = at once (for example to START a scene in
# the dark).
@export var seconds: float = 0.8
# Black by default; white works well for a flash of magic.
@export var color: Color = Color.BLACK
