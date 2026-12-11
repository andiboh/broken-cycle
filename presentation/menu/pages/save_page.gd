# Save page: the three manual slots.
#
# Saving is allowed anywhere on a map (decided with Andrea, 11 Dec 2026).
# The menu only opens on a map when no scene or dialogue is running, so
# "never in battle or during a scene" is guaranteed by where the menu can
# open, not by this page.
# A slot already in use asks for a second press before being overwritten.
class_name SavePage
extends MenuPage

# Where the player stands: saved with the game, so loading puts them back
# in the same spot. The menu sets it when it opens.
var player_position: Vector2 = Vector2.ZERO
# The slot waiting for the second press. -1 = none.
var _confirm_slot: int = -1


func title_key() -> String:
	return "UI_MENU_SAVE"


func open() -> void:
	_confirm_slot = -1
	super.open()
	hint_changed.emit(tr("UI_SAVE_HINT"))


func refresh() -> void:
	clear()
	for slot in Game.MANUAL_SLOTS:
		var line := UiText.slot_line(slot, Game.saves.read_summary(slot), database)
		add_button(self, line, _on_slot_pressed.bind(slot), tr("UI_SAVE_HINT"))


func _on_slot_pressed(slot: int) -> void:
	if Game.saves.has_save(slot) and _confirm_slot != slot:
		_confirm_slot = slot
		hint_changed.emit(tr("UI_OVERWRITE_CONFIRM") % slot)
		return
	_confirm_slot = -1
	var saved := Game.save_on_map(slot, player_position)
	refresh_with_message(tr("UI_SAVED") % slot if saved else tr("UI_SAVE_FAILED"))
