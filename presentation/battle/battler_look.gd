# How a monster looks in battle: one picture with its frames side by side.
# (The heroes use the bigger battler sheets, with one row per pose.)
class_name BattlerLook
extends Resource

@export var picture: Texture2D
# Frames in the picture, left to right. The monster loops through them.
@export var frame_count: int = 3
# Monster packs usually paint the shadow in the picture already.
@export var has_painted_shadow: bool = true
# Which way the picture looks. Enemies must look right.
@export var looks_right: bool = true


func frame_size() -> Vector2:
	return Vector2(picture.get_width() / float(frame_count), picture.get_height())


# One single frame, for example for the turn order.
func frame(index: int) -> AtlasTexture:
	var one := AtlasTexture.new()
	one.atlas = picture
	one.region = Rect2(Vector2(frame_size().x * index, 0), frame_size())
	return one
