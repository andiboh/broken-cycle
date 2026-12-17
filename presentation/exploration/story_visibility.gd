# Shows or hides its PARENT depending on the story: when the map opens, and
# again whenever a flag changes (a chest opened during a scene shows its
# open lid at once, without leaving the map). Put it under anything visible that only exists at some point of the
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
	_refresh()
	# The state is the one of this map: loading a save reopens the map,
	# so connecting once here is enough.
	Game.state.flag_changed.connect(_on_flag_changed)


func _on_flag_changed(flag: StringName, _value: Variant) -> void:
	if flag == appears_if_flag or flag == gone_if_flag:
		_refresh()


func _refresh() -> void:
	var item := get_parent() as CanvasItem
	if item != null:
		item.visible = should_show(Game.state)


func should_show(state: GameState) -> bool:
	if appears_if_flag != &"" and not state.has_flag(appears_if_flag):
		return false
	if gone_if_flag != &"" and state.has_flag(gone_if_flag):
		return false
	return true
