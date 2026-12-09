# The Game Over screen, shown after losing a normal battle.
# "Retry" plays the same battle again, with the party as it was before it.
# (Loading a save will be added here with the save menu.)
extends Control

@onready var _title_label: Label = %TitleLabel
@onready var _retry_button: Button = %RetryButton


func _ready() -> void:
	_title_label.text = tr("UI_GAME_OVER")
	_retry_button.text = tr("UI_RETRY")
	_retry_button.pressed.connect(Game.retry_battle)
	# Ready for the keyboard/controller: Enter or A presses it at once.
	_retry_button.grab_focus()
