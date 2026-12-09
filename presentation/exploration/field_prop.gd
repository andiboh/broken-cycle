# A simple picture on the map (a spring, a sign...), looked up by asset id
# like every other image, so real art only touches the asset catalog.
class_name FieldProp
extends Sprite2D

@export var sprite_id: StringName = &"placeholder"


func _ready() -> void:
	texture = AssetRegistry.get_asset(sprite_id) as Texture2D
