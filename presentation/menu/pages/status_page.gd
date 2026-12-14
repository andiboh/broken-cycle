# Status page: level, experience, HP and stats of one member.
# It only reads: nothing here changes the game.
class_name StatusPage
extends MenuPage


func title_key() -> String:
	return "UI_MENU_STATUS"


func refresh() -> void:
	clear()
	if selected_member == &"":
		return
	add_member_tabs()
	var member := state.find_member(selected_member)
	var data := database.get_character(selected_member)
	var sheet := Progression.current_character(data, member, database)

	add_label(self, "%s · %s" % [UiText.member_name(member.id, database, state), tr("UI_LEVEL") % member.level], Color(1, 0.85, 0.45))
	if member.level >= Progression.max_level():
		add_label(self, tr("UI_EXPERIENCE_MAX"))
	else:
		add_label(self, tr("UI_EXPERIENCE") % [member.experience, Progression.experience_to_next_level(member.level)])

	# The stats in two columns.
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	add_child(grid)
	add_label(grid, tr("UI_HP_VALUE") % [UiText.stat_name(&"max_hp"), Progression.current_hp(member, database), sheet.base_stats.max_hp], Color(1, 1, 1, 0), false)
	for stat in [&"attack", &"defense", &"magic", &"resistance", &"speed"]:
		add_label(grid, tr("UI_STAT_VALUE") % [UiText.stat_name(stat), sheet.base_stats.get(stat)], Color(1, 1, 1, 0), false)
	hint_changed.emit("")
