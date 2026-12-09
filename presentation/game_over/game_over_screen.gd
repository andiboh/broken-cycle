# The Game Over screen, shown after losing a normal battle.
#
#   Retry           -> the same battle again (story battles and bosses only)
#   Load last save  -> back to the last save, manual or automatic
#
# Random encounters offer only the load, so exploring keeps its weight.
extends Control

@onready var _title_label: Label = %TitleLabel
@onready var _retry_button: Button = %RetryButton
@onready var _load_button: Button = %LoadButton


func _ready() -> void:
	_title_label.text = tr("UI_GAME_OVER")
	_retry_button.text = tr("UI_RETRY")
	_load_button.text = tr("UI_LOAD_LAST_SAVE")
	_retry_button.pressed.connect(Game.retry_battle)
	_load_button.pressed.connect(Game.load_last_save)
	_retry_button.visible = Game.can_retry()
	# Ready for the keyboard/controller: Enter or A presses it at once.
	if _retry_button.visible:
		_retry_button.grab_focus()
	else:
		_load_button.grab_focus()
