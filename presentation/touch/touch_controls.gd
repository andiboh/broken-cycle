# The touch controls of a map: the moving joystick on the left, the
# Interact and Menu buttons on the right, and the first-time hint.
#
# Every map adds this layer by itself (see field_scene.gd), but only when
# it's wanted: on a device with a touch screen (phone, tablet), or on a PC
# with the debug option below switched on.
#
# Nothing here knows about Nemo, NPCs or the pause menu. The joystick and
# the buttons only press Input Map actions; the map reacts to those actions
# exactly as it does for a keyboard or a controller.
class_name TouchControls
extends CanvasLayer

# Debug option, to try the touch controls on a PC with the mouse:
# Project > Project Settings > (Advanced Settings on) > Broken Cycle > Debug.
# With it on, a mouse click counts as a finger touching the screen.
const DEBUG_SETTING := "broken_cycle/debug/touch_controls_on_pc"

@onready var joystick: TouchJoystick = %Joystick
@onready var interact_button: TouchActionButton = %InteractButton
@onready var menu_button: TouchActionButton = %MenuButton
@onready var _hint: Control = %Hint
@onready var _hint_label: Label = %HintLabel
@onready var _hint_ring: Control = %HintRing

var _active: bool = true


# True on phones and tablets (and on a PC with the debug option on).
static func are_wanted() -> bool:
	return DisplayServer.is_touchscreen_available() or is_debug_on()


static func is_debug_on() -> bool:
	return ProjectSettings.get_setting(DEBUG_SETTING, false)


func _ready() -> void:
	if is_debug_on():
		# Godot turns each mouse click/drag into a touch on screen 0.
		Input.emulate_touch_from_mouse = true
	_hint_label.text = tr("UI_TOUCH_HINT_MOVE")
	joystick.used.connect(_on_joystick_used)
	# The hint shows until the player uses the joystick once, then never
	# again on this device (remembered in the settings file).
	_hint.visible = not Game.settings.touch_hint_seen
	if _hint.visible:
		_pulse_hint_ring()


func is_active() -> bool:
	return _active


# The map switches the controls off while something else is going on
# (a dialogue, a cutscene, the pause menu, the start of a battle).
# Off = hidden and deaf: a held joystick lets go at once.
func set_active(value: bool) -> void:
	if value == _active:
		return
	_active = value
	visible = value
	joystick.active = value
	interact_button.active = value
	menu_button.active = value


func is_hint_visible() -> bool:
	return _hint.visible


func _on_joystick_used() -> void:
	_hint.visible = false
	Game.mark_touch_hint_seen()


# A soft "breathing" ring where the thumb should go.
func _pulse_hint_ring() -> void:
	var tween := create_tween().set_loops()
	tween.tween_property(_hint_ring, "modulate:a", 0.25, 0.8)
	tween.tween_property(_hint_ring, "modulate:a", 1.0, 0.8)
