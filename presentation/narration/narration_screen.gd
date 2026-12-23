# Shows a NarrationData: a still picture, the text that writes itself under
# it, then the next page.
#
#   interact (or a tap)  -> the whole text at once, then the next page
#   cancel (or Skip)     -> straight to the end
#
# WHICH pages and where the game goes afterwards is data; opening the next
# scene is the job of the Game autoload.
extends Control

# Slower than a dialogue: this is meant to be read like a tale.
const CHARACTERS_PER_SECOND := 28.0
const PAGE_FADE_SECONDS := 0.8

# Shown when the scene runs by itself (F6); the game uses its own.
@export var narration: NarrationData

var page_index: int = -1

var _shown_characters: float = 0.0
var _finished: bool = false
var _fade: Tween

@onready var _page_root: Control = %Page
@onready var _picture: TextureRect = %Picture
@onready var _text_label: Label = %TextLabel
@onready var _title_label: Label = %TitleLabel
@onready var _next_marker: Control = %NextMarker
@onready var _skip_button: Button = %SkipButton


func _ready() -> void:
	if Game.pending_narration != null:
		narration = Game.pending_narration
	_skip_button.text = tr("UI_SKIP")
	_skip_button.pressed.connect(finish)
	show_next_page()


func current_page() -> NarrationPage:
	return narration.pages[page_index]


func is_typing() -> bool:
	return _text_label.visible_characters >= 0 \
		and _text_label.visible_characters < _text_label.get_total_character_count()


# The player pressed "go on".
func confirm() -> void:
	if _finished:
		return
	if is_typing():
		_text_label.visible_characters = -1
		_next_marker.visible = true
	else:
		show_next_page()


func show_next_page() -> void:
	page_index += 1
	if narration == null or page_index >= narration.pages.size():
		finish()
		return
	var page := current_page()
	_picture.visible = page.picture_id != &""
	if _picture.visible:
		_picture.texture = AssetRegistry.get_asset(page.picture_id) as Texture2D
	_title_label.visible = page.is_title
	_title_label.text = tr(page.text_key) if page.is_title else ""
	_text_label.text = "" if page.is_title else tr(page.text_key)
	_shown_characters = 0.0
	_text_label.visible_characters = -1 if page.is_title else 0
	_next_marker.visible = page.is_title
	# Every page comes out of the black.
	if _fade != null:
		_fade.kill()
	_page_root.modulate.a = 0.0
	_fade = create_tween()
	_fade.tween_property(_page_root, "modulate:a", 1.0, PAGE_FADE_SECONDS)


# After the last page, or skipped. Only once: a double tap must not open
# the next scene twice.
func finish() -> void:
	if _finished:
		return
	_finished = true
	Game.finish_narration(narration)


func _process(delta: float) -> void:
	if not is_typing():
		return
	_shown_characters += CHARACTERS_PER_SECOND * delta
	_text_label.visible_characters = int(_shown_characters)
	_next_marker.visible = not is_typing()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		confirm()
	elif event.is_action_pressed(&"cancel"):
		get_viewport().set_input_as_handled()
		finish()


# A tap anywhere on the screen (a tap on a phone is a left click too).
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		confirm()
