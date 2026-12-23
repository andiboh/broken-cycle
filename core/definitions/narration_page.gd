# One page of a narration: a still picture with some text under it (or, for
# a chapter title, big text alone in the middle of the screen).
class_name NarrationPage
extends Resource

# Asset id of the illustration. Empty = black screen.
@export var picture_id: StringName = &""
# Localization key of the text.
@export var text_key: String = ""
# true = a title card: the text is big and golden, in the middle.
@export var is_title: bool = false
