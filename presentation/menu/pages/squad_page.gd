# Squad page: who fights (at most 3) and who waits on the bench.
#
# Press a member to move them between "Fights" and "Bench". The rules
# (at most 3, never zero) are GameState.toggle_active.
class_name SquadPage
extends MenuPage


func title_key() -> String:
	return "UI_MENU_SQUAD"


func refresh() -> void:
	clear()
	add_label(self, tr("UI_SQUAD_COUNT") % [state.active_ids.size(), GameState.MAX_ACTIVE_MEMBERS], Color(1, 0.85, 0.45))
	var list := add_scroll_list()
	for member in state.members:
		var fights := state.active_ids.has(member.id)
		var text := tr("UI_SQUAD_LINE") % [
			UiText.member_name(member.id, database, state),
			member.level,
			tr("UI_SQUAD_FIGHTS") if fights else tr("UI_SQUAD_BENCH"),
		]
		var button := add_button(list, text, _on_member_pressed.bind(member.id), tr("UI_SQUAD_HINT"))
		button.toggle_mode = true
		button.button_pressed = fights


func _on_member_pressed(member_id: StringName) -> void:
	var message := tr("UI_SQUAD_HINT")
	if not state.toggle_active(member_id):
		# Refused: say why.
		if state.active_ids.has(member_id):
			message = tr("UI_SQUAD_LAST")
		else:
			message = tr("UI_SQUAD_FULL") % GameState.MAX_ACTIVE_MEMBERS
	refresh_with_message(message)
