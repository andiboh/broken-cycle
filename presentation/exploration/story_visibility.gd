# Shows or hides its PARENT depending on the story, when the map opens.
# Put it under anything visible that only exists at some point of the
# story: the night darkness of Brenna and its lanterns' light disappear
# the morning after the feast.
#
#   appears_if_flag = &"brenna_dawn" -> the parent is shown only after it
#   gone_if_flag    = &"brenna_dawn" -> the parent is hidden after it
#
# Characters and things you can touch have their own appears_if_flag /
# gone_if_flag (FieldNpc, FieldInteractable): this node is for the rest.
class_name StoryVisibility
extends Node

@export var appears_if_flag: StringName = &""
@export var gone_if_flag: StringName = &""


func _ready() -> void:
	var item := get_parent() as CanvasItem
	if item != null:
		item.visible = should_show(Game.state)


func should_show(state: GameState) -> bool:
	if appears_if_flag != &"" and not state.has_flag(appears_if_flag):
		return false
	if gone_if_flag != &"" and state.has_flag(gone_if_flag):
		return false
	return true
