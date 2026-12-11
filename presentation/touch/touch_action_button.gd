# A round on-screen button that presses an Input Map action (for example
# "interact" or "menu") when a finger touches it.
#
# Why not a normal Button? A phone sends a "mouse click" only for the FIRST
# finger on the screen. If the left thumb is already on the joystick, a tap
# with the right thumb is the second finger: a normal Button would never
# hear it. This node listens to touches directly, so both thumbs work at
# the same time.
#
# What it sends is an InputEventAction: the very same event the game gets
# when you press Enter or the A button. The map's code checks
# event.is_action_pressed(&"interact") and can't tell the difference.
class_name TouchActionButton
extends Node2D

enum Icon { DOTS, LINES }

const FILL_COLOR := Color(0, 0, 0, 0.35)
const PRESSED_FILL := Color(0.6, 0.5, 0.15, 0.6)
const RING_COLOR := Color(1, 1, 1, 0.6)
const ICON_COLOR := Color(1, 1, 1, 0.85)
# A finger is wider than it looks on screen: touches a few pixels outside
# the circle still count.
const TOUCH_MARGIN := 6.0

# The Input Map action this button presses.
@export var action: StringName = &"interact"
@export var icon: Icon = Icon.DOTS
@export var radius: float = 24.0
# The small word under the button (a key of text.csv).
@export var label_key: String = ""

var active: bool = true: set = set_active

var _touch_index: int = -1


func _ready() -> void:
	if label_key != "":
		var label := Label.new()
		label.text = tr(label_key)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_constant_override("outline_size", 3)
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.size = Vector2(radius * 4, 12)
		label.position = Vector2(-radius * 2, radius + 1)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)


func set_active(value: bool) -> void:
	active = value
	# Switched off while pressed: let go, or the action would stay held.
	if not active and is_pressed():
		_touch_index = -1
		_send(false)


func is_pressed() -> bool:
	return _touch_index != -1


# True if a point of the screen is on this button.
func contains(screen_point: Vector2) -> bool:
	return to_local(screen_point).length() <= radius + TOUCH_MARGIN


func _input(event: InputEvent) -> void:
	if not active or not event is InputEventScreenTouch:
		return
	if event.pressed and not is_pressed() and contains(event.position):
		_touch_index = event.index
		_send(true)
		get_viewport().set_input_as_handled()
	elif not event.pressed and event.index == _touch_index:
		_touch_index = -1
		_send(false)
		get_viewport().set_input_as_handled()


func _send(pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	# The event joins the queue like a real key press, and reaches the
	# game through the usual _input / _unhandled_input functions.
	Input.parse_input_event(event)
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, PRESSED_FILL if is_pressed() else FILL_COLOR)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, RING_COLOR, 2.0)
	match icon:
		Icon.DOTS:
			# "..." like a speech bubble: talk, look, open.
			for x in [-8.0, 0.0, 8.0]:
				draw_circle(Vector2(x, 0), 2.5, ICON_COLOR)
		Icon.LINES:
			# Three lines: the usual "menu" symbol.
			for y in [-6.0, 0.0, 6.0]:
				draw_rect(Rect2(-9, y - 1, 18, 2), ICON_COLOR)
