# VirtualStick: the maths of the touch joystick, with no graphics at all.
#
# The joystick on the screen (presentation/touch/touch_joystick.gd) only
# knows WHERE the thumb first touched (the origin) and where it is now.
# This class turns those two points into what the game understands:
# the strength of each "move_*" action of the Input Map.
#
#     origin (40, 300), finger (54, 300), radius 28
#       -> direction (0.5, 0)        half way to the right
#       -> move_right 0.5, the others 0
#
# Keeping it here, as plain logic, means it can be tested without a screen
# or a finger (see tests/unit/input/test_virtual_stick.gd).
class_name VirtualStick
extends RefCounted

# The four Input Map actions the stick drives: the same ones the keyboard,
# the D-pad and the controller's left stick drive.
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]


# The direction the thumb is pushing, as a vector of length 0..1.
#   - `radius`: how far (in pixels) the thumb must move for full speed.
#     Further than that still counts as 1 (full speed), never more.
#   - `dead_zone`: a fraction of the radius (0.2 = the first 20%) where the
#     stick does nothing, so a thumb resting still doesn't make Nemo drift.
static func direction(origin: Vector2, finger: Vector2, radius: float, dead_zone: float) -> Vector2:
	if radius <= 0.0:
		return Vector2.ZERO
	var offset := (finger - origin) / radius
	if offset.length() <= dead_zone:
		return Vector2.ZERO
	# limit_length keeps the direction but cuts the length at 1.
	return offset.limit_length(1.0)


# The strength of each move action for a direction. A direction pointing
# up-right gives some move_up and some move_right, exactly like a
# controller stick pushed diagonally.
static func action_strengths(stick_direction: Vector2) -> Dictionary[StringName, float]:
	return {
		&"move_left": maxf(-stick_direction.x, 0.0),
		&"move_right": maxf(stick_direction.x, 0.0),
		&"move_up": maxf(-stick_direction.y, 0.0),
		&"move_down": maxf(stick_direction.y, 0.0),
	}


# Where the knob is drawn: under the finger, but never outside the ring.
static func knob_offset(origin: Vector2, finger: Vector2, radius: float) -> Vector2:
	return (finger - origin).limit_length(radius)


# The joystick appears only where the left thumb rests: the left half of
# the screen. The right half is for the Interact and Menu buttons.
static func is_in_stick_zone(point: Vector2, screen_size: Vector2) -> bool:
	return point.x < screen_size.x / 2.0
