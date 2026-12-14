# Moves the camera, to show something that is happening away from the
# player (the creatures arriving, a door opening...).
#
#   target_actor_id = &"bram"      -> the camera glides to Bram
#   target_actor_id = &""          -> the camera glides back to the player
#                                     and follows them again
# `offset` is added to the target: Vector2(0, -48) = three tiles above it.
class_name CameraStep
extends CutsceneStep

@export var target_actor_id: StringName = &""
@export var offset: Vector2 = Vector2.ZERO
# How long the glide lasts. 0 = jump there at once.
@export var seconds: float = 1.0
