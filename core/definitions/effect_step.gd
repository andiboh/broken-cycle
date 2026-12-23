# A light effect on a character: a burst of sparks of one colour and a
# short glow on the character. Used for the signs of the chosen lighting
# up, the shell fragment pulsing in Nemo's bag, the power waking up...
#
# Only a picture: it changes nothing in the story. The colour comes from
# the data, so the same step serves every element.
class_name EffectStep
extends CutsceneStep

@export var actor_id: StringName = &""
@export var color: Color = Color(1, 0.9, 0.6)
# How long the glow lasts.
@export var seconds: float = 0.8
# The glow stays at its brightest for this long before fading, with sparks
# rising all the while and a light around the character. 0 = a quick pulse.
@export var hold_seconds: float = 0.0
# How many sparks (a small pulse: 6; a big burst: 40).
@export var sparks: int = 16
# true = the scene goes on at once, while the effect plays (two characters
# lighting up together).
@export var run_in_parallel: bool = false
