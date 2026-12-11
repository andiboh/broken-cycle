# The ring drawn in the first-time hint: "put your thumb here".
# It looks like the joystick itself, so the player recognises it later.
extends Control

@export var radius: float = 28.0


func _draw() -> void:
	var center := size / 2.0
	draw_circle(center, radius, Color(0, 0, 0, 0.25))
	draw_arc(center, radius, 0.0, TAU, 32, Color(1, 1, 1, 0.6), 2.0)
	draw_circle(center, radius * 0.45, Color(1, 1, 1, 0.5))
