# The dialogue box at the bottom of the screen: name, portrait, text.
#
# It shows what a DialogueRunner (logic) says, letter by letter.
# The player goes on with the "interact" action or by tapping/clicking the
# box (so it also works on phones): the first press shows the whole line at
# once, the next one goes to the next line.
class_name DialogueBox
extends CanvasLayer

# How fast the letters appear.
const CHARACTERS_PER_SECOND := 40.0

var runner: DialogueRunner

var _shown_characters: float = 0.0

@onready var _box: Control = %Box
@onready var _portrait_frame: Control = %PortraitFrame
@onready var _portrait: TextureRect = %Portrait
@onready var _name_label: Label = %NameLabel
@onready var _text_label: Label = %TextLabel
@onready var _next_marker: Control = %NextMarker


func _ready() -> void:
	_box.visible = false
	_box.gui_input.connect(_on_box_gui_input)


# Connects the box to the logic. Call it once, before starting dialogues.
func attach(dialogue_runner: DialogueRunner) -> void:
	runner = dialogue_runner
	runner.line_started.connect(_on_line_started)
	runner.dialogue_finished.connect(_on_dialogue_finished)


func is_open() -> bool:
	return _box.visible


func is_typing() -> bool:
	return _text_label.visible_characters >= 0 and _text_label.visible_characters < _text_label.get_total_character_count()


func _process(delta: float) -> void:
	if not _box.visible or not is_typing():
		return
	_shown_characters += CHARACTERS_PER_SECOND * delta
	_text_label.visible_characters = int(_shown_characters)
	_next_marker.visible = not is_typing()


# _input runs before the map's own input handling: when the box is open
# it "eats" the interact press, so the same press can't also start a new
# conversation on the map.
func _input(event: InputEvent) -> void:
	if _box.visible and event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		confirm()


func _on_box_gui_input(event: InputEvent) -> void:
	# A tap on a phone arrives as a left mouse click too.
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_box.accept_event()
		confirm()


# The player pressed "go on".
func confirm() -> void:
	if is_typing():
		_text_label.visible_characters = -1
		_next_marker.visible = true
	elif runner != null:
		runner.advance()


func _on_line_started(line: DialogueLine) -> void:
	_box.visible = true
	_name_label.text = tr(line.speaker_key) if line.speaker_key != "" else ""
	_name_label.visible = line.speaker_key != ""
	_portrait_frame.visible = line.portrait_id != &""
	if _portrait_frame.visible:
		_portrait.texture = AssetRegistry.get_asset(line.portrait_id) as Texture2D
	_text_label.text = tr(line.text_key)
	_shown_characters = 0.0
	_text_label.visible_characters = 0
	_next_marker.visible = false


func _on_dialogue_finished(_dialogue: DialogueData) -> void:
	_box.visible = false
