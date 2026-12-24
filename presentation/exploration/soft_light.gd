# Makes a round, soft light for the maps (a glint, a sign that lights up).
# The picture of the light is a gradient drawn by Godot: no image file needed.
class_name SoftLight
extends RefCounted

const TEXTURE_SIZE := 128


static func make(radius: float, color: Color) -> PointLight2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1, 1, 1, 0))
	var circle := GradientTexture2D.new()
	circle.gradient = gradient
	circle.fill = GradientTexture2D.FILL_RADIAL
	circle.fill_from = Vector2(0.5, 0.5)
	circle.fill_to = Vector2(1.0, 0.5)
	circle.width = TEXTURE_SIZE
	circle.height = TEXTURE_SIZE
	var light := PointLight2D.new()
	light.texture = circle
	light.texture_scale = radius * 2.0 / TEXTURE_SIZE
	light.color = color
	return light
