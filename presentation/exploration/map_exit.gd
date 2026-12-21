# An invisible zone that leads to another map: the end of a road, a door,
# the mouth of a cave. Walking into it is enough (no button), as in the
# classic Final Fantasy games, so it works the same with keys, a pad or a
# finger on the touch joystick.
#
# The map listens to `player_entered` and does the trip (fade, then Game).
class_name MapExit
extends Area2D

signal player_entered(exit: MapExit)

# Where it leads: a key of Game.LOCATION_SCENES and a MapEntry there.
@export var target_location: StringName = &""
@export var target_entry: StringName = &""
# Empty = always open. Otherwise the exit works only once the story has
# set this flag (you can't leave the village before the attack is over).
@export var required_flag: StringName = &""
# true = closed while a member walks alone (a shrine trial): the chosen
# one can't leave the others waiting at the threshold.
@export var closed_while_alone: bool = false
# Played when the player walks in while the exit is closed (a line that
# says why, and a step back). Empty = the closed exit just does nothing.
@export var closed_cutscene: CutsceneData


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func is_open(state: GameState) -> bool:
	if closed_while_alone and state.solo_member_id != &"":
		return false
	return required_flag == &"" or state.has_flag(required_flag)


func _on_body_entered(body: Node2D) -> void:
	if body is FieldPlayer:
		player_entered.emit(self)
