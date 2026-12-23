# A piece of furniture: a picture that stands on its base line (position = the
# middle of its feet, so that the map can sort who is in front) and, if solid,
# blocks the way with its lower part. The size comes from the picture itself:
# a bigger bed needs no new collision shape.
class_name FieldFurniture
extends FieldProp

# How much of a tall picture touches the floor (the rest is height).
const MAX_DEPTH := 28.0

@export var is_solid: bool = true


func _ready() -> void:
	super()
	var size := texture.get_size()
	centered = false
	offset = Vector2(-floorf(size.x / 2.0), -size.y)
	if is_solid:
		_add_body(Vector2(size.x, minf(size.y * 0.6, MAX_DEPTH)))


func _add_body(footprint: Vector2) -> void:
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = footprint
	shape.position.y = -footprint.y / 2.0
	var body := StaticBody2D.new()
	body.add_child(shape)
	add_child(body)
