# A named spot where the player appears when arriving on a map
# ("from_cave", "village_gate"...). Exits and GoToLocationStep name it by
# entry_id, so the data never stores coordinates of another map.
#
# Keep it OUT of any MapExit (a couple of tiles away), so that arriving
# never sends you straight back.
class_name MapEntry
extends Marker2D

@export var entry_id: StringName = &""
# Which way the player looks on arrival (usually away from the door).
@export var facing: FaceStep.Direction = FaceStep.Direction.DOWN
