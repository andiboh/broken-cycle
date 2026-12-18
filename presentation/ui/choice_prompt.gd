# A small window with a question and two big buttons (Yes / No), or a
# message with a single OK. Used by the cutscene director when the game
# needs an answer: "Sleep here for 20 Scales?".
#
#     prompt.ask(tr("UI_INN_QUESTION") % 20, tr("UI_YES"), tr("UI_NO"))
#     var yes: bool = await prompt.answered
#
# Built in code (it is tiny) with the menus' theme. "cancel" answers No.
class_name ChoicePrompt
extends CanvasLayer

signal answered(yes: bool)

const MenuTheme := preload("res://presentation/ui/menu_theme.tres")

var _panel: PanelContainer
var _label: Label
var _yes_button: Button
var _no_button: Button


func _init() -> void:
	# Above the dialogue box (10): the question can follow a line of text.
	layer = 15
	visible = false
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = MenuTheme
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_panel = PanelContainer.new()
	# Centred, a third of the screen wide.
	_panel.position = Vector2(170, 120)
	_panel.custom_minimum_size = Vector2(300, 0)
	root.add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	_panel.add_child(column)
	_label = Label.new()
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	_yes_button = _make_button(row, true)
	_no_button = _make_button(row, false)


func _make_button(parent: Node, yes: bool) -> Button:
	var button := Button.new()
	# Big enough for a finger on a phone.
	button.custom_minimum_size = Vector2(96, MenuPage.ROW_HEIGHT)
	button.pressed.connect(_answer.bind(yes))
	parent.add_child(button)
	return button


func is_open() -> bool:
	return visible


# A question with two answers. The focus starts on "yes".
func ask(question: String, yes_text: String, no_text: String) -> void:
	_label.text = question
	_yes_button.text = yes_text
	_no_button.text = no_text
	_no_button.visible = true
	_open()


# A message with one button (it answers true when pressed).
func tell(message: String, ok_text: String) -> void:
	_label.text = message
	_yes_button.text = ok_text
	_no_button.visible = false
	_open()


func _open() -> void:
	visible = true
	_yes_button.grab_focus.call_deferred()


func _answer(yes: bool) -> void:
	if not visible:
		return
	visible = false
	answered.emit(yes)


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"cancel"):
		get_viewport().set_input_as_handled()
		_answer(not _no_button.visible)
