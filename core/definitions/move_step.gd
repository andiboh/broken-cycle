# Moves a character on the map by a distance, in a straight line.
# It ignores walls: in a cutscene the designer decides where people go.
class_name MoveStep
extends CutsceneStep

# Who moves: the actor_id of a character on the map (e.g. &"nemo").
@export var actor_id: StringName = &""
# How far, in pixels. One tile = 16 px: Vector2(0, -32) = two tiles up.
@export var offset: Vector2 = Vector2.ZERO
# Pixels per second (the player walks at 80).
@export var speed: float = 60.0
# true = the next step starts right away, while this one is still walking
# (two people walking together). false = wait until the walk ends.
@export var run_in_parallel: bool = false
