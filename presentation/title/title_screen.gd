# The title screen: the first thing the game shows.
#
#   New game  -> a fresh game (data/new_game.tres) on the first map
#   Load game -> the list of saves: the automatic one (slot 0) and the
#                three manual ones. Empty slots can't be pressed.
#
# Loading lives here (and in Game Over's "Load last save") instead of in
# the pause menu: it is the simplest place, and the one players expect.
extends Control

@onready var _main_column: VBoxContainer = %MainColumn
@onready var _new_game_button: Button = %NewGameButton
@onready var _load_button: Button = %LoadButton
@onready var _load_panel: Control = %LoadPanel
@onready var _slot_list: VBoxContainer = %SlotList
@onready var _hint_label: Label = %HintLabel


func _ready() -> void:
	%Backdrop.show_backdrop(AssetRegistry.get_asset(&"backdrop_title") as BackdropData)
	%TitleLabel.text = tr("UI_GAME_TITLE")
	%SubtitleLabel.text = tr("UI_GAME_SUBTITLE")
	_new_game_button.text = tr("UI_NEW_GAME")
	_load_button.text = tr("UI_LOAD_GAME")
	%BackButton.text = tr("UI_BACK")
	_new_game_button.pressed.connect(Game.start_new_game)
	_load_button.pressed.connect(show_load_list)
	%BackButton.pressed.connect(hide_load_list)
	# Nothing to load yet: the button is there, but can't be pressed.
	_load_button.disabled = not _has_any_save()
	hide_load_list()


func show_load_list() -> void:
	_main_column.visible = false
	_load_panel.visible = true
	_hint_label.text = tr("UI_LOAD_HINT")
	for child in _slot_list.get_children():
		_slot_list.remove_child(child)
		child.queue_free()
	var first_enabled: Button = null
	for slot in _all_slots():
		var summary := Game.saves.read_summary(slot)
		var button := Button.new()
		button.text = UiText.slot_line(slot, summary, Game.database)
		button.custom_minimum_size = Vector2(0, MenuPage.ROW_HEIGHT)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.clip_text = true
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.disabled = summary.is_empty()
		button.pressed.connect(_on_slot_pressed.bind(slot))
		_slot_list.add_child(button)
		if first_enabled == null and not button.disabled:
			first_enabled = button
	if first_enabled != null:
		first_enabled.grab_focus()
	else:
		%BackButton.grab_focus()


func hide_load_list() -> void:
	_load_panel.visible = false
	_main_column.visible = true
	_new_game_button.grab_focus()


func _input(event: InputEvent) -> void:
	if _load_panel.visible and event.is_action_pressed(&"cancel"):
		get_viewport().set_input_as_handled()
		hide_load_list()


func _on_slot_pressed(slot: int) -> void:
	if not Game.continue_from(slot):
		_hint_label.text = tr("UI_LOAD_FAILED")


# Slot 0 (automatic) first, then the manual ones.
func _all_slots() -> Array[int]:
	var slots: Array[int] = [Game.AUTOSAVE_SLOT]
	slots.append_array(Game.MANUAL_SLOTS)
	return slots


func _has_any_save() -> bool:
	for slot in _all_slots():
		if Game.saves.has_save(slot):
			return true
	return false
