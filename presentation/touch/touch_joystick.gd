# The moving (floating) joystick for phones and tablets.
#
# It is invisible until the left thumb touches the LEFT half of the screen.
# Then it appears right under the thumb: a ring where the thumb landed and
# a knob that follows it. Lifting the thumb makes it disappear again.
#
# It doesn't move Nemo by itself. It presses the same Input Map actions as
# the keyboard and the controller (move_left, move_right, move_up,
# move_down), with a strength from 0 to 1. FieldPlayer reads those actions
# with Input.get_vector() and never knows a finger was involved.
#
# The maths (thumb position -> action strengths) is in VirtualStick
# (core/input/), where it is tested without a screen.
class_name TouchJoystick
extends Node2D

# Emitted the first time the thumb actually pushes the stick.
signal used

const RING_COLOR := Color(1, 1, 1, 0.45)
const RING_FILL := Color(0, 0, 0, 0.25)
const KNOB_COLOR := Color(1, 1, 1, 0.7)

# How far (in screen pixels, 640x360) the thumb moves for full speed.
@export var radius: float = 28.0
# The first part of the ring (0.2 = 20%) does nothing: a resting thumb
# that trembles a little doesn't make the character drift.
@export var dead_zone: float = 0.2

# Off during dialogues, cutscenes and the pause menu (TouchControls sets it).
var active: bool = true: set = set_active

# Which finger is driving the stick. -1 = none. Phones can track many
# fingers at once; each touch has an index, and we follow only ours.
var _touch_index: int = -1
var _origin: Vector2
var _finger: Vector2
var _was_used: bool = false


func set_active(value: bool) -> void:
	active = value
	if not active:
		_let_go()


func is_held() -> bool:
	return _touch_index != -1


# _input sees every touch before the rest of the game. Touch events
# carry the finger's position in screen pixels (the 640x360 screen, even
# on a phone with a bigger display: Godot converts it for us).
func _input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventScreenTouch:
		if event.pressed and not is_held() \
				and VirtualStick.is_in_stick_zone(event.position, get_viewport_rect().size):
			_touch_index = event.index
			_origin = event.position
			_finger = event.position
			queue_redraw()
		elif not event.pressed and event.index == _touch_index:
			_let_go()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		_finger = event.position
		_press_actions()
		queue_redraw()


func _press_actions() -> void:
	var stick := VirtualStick.direction(_origin, _finger, radius, dead_zone)
	var strengths := VirtualStick.action_strengths(stick)
	for action in strengths:
		if strengths[action] > 0.0:
			# The same call a controller stick makes, just from code.
			Input.action_press(action, strengths[action])
		else:
			Input.action_release(action)
	if stick != Vector2.ZERO and not _was_used:
		_was_used = true
		used.emit()


# Thumb lifted (or controls switched off): stop walking, hide the stick.
func _let_go() -> void:
	if not is_held():
		return
	_touch_index = -1
	for action in VirtualStick.ACTIONS:
		Input.action_release(action)
	queue_redraw()


# Drawn with simple shapes: nothing at all while no thumb is down.
func _draw() -> void:
	if not is_held():
		return
	draw_circle(_origin, radius, RING_FILL)
	draw_arc(_origin, radius, 0.0, TAU, 32, RING_COLOR, 2.0)
	draw_circle(_origin + VirtualStick.knob_offset(_origin, _finger, radius), radius * 0.45, KNOB_COLOR)
