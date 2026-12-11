# Skills page: the skill tree of one member, four branches side by side.
#
# Press a node to buy it with skill points. The rules (cost, the node
# above first, shrine trials) are SkillTreeRules
# (core/progression/skill_tree_rules.gd): the page only asks and shows.
class_name SkillsPage
extends MenuPage

const BRANCH_KEYS: Dictionary[SkillTreeNode.Branch, String] = {
	SkillTreeNode.Branch.COMBO: "TREE_BRANCH_COMBO",
	SkillTreeNode.Branch.MAGIC: "TREE_BRANCH_MAGIC",
	SkillTreeNode.Branch.SUPPORT: "TREE_BRANCH_SUPPORT",
	SkillTreeNode.Branch.SOUL: "TREE_BRANCH_SOUL",
}
# Colours that tell a node's state at a glance.
const COLOR_LEARNED := Color(0.55, 0.9, 0.55)
const COLOR_LOCKED := Color(0.55, 0.55, 0.65)

# True after the first press on "Reset tree": the second press resets.
var _confirm_reset: bool = false


func title_key() -> String:
	return "UI_MENU_SKILLS"


func open() -> void:
	_confirm_reset = false
	super.open()


func refresh() -> void:
	clear()
	if selected_member == &"":
		return
	add_member_tabs()
	var member := state.find_member(selected_member)
	var tree := database.get_character(selected_member).skill_tree
	if tree == null:
		add_label(self, tr("UI_NO_TREE"))
		return
	add_label(self, tr("UI_SKILL_POINTS") % SkillTreeRules.points_available(tree, member), Color(1, 0.85, 0.45))

	# Four columns, one per branch. A scroll keeps long branches inside
	# the page.
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	var columns := HBoxContainer.new()
	columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 4)
	scroll.add_child(columns)
	for branch in BRANCH_KEYS:
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Same width for every column, whatever the length of the names.
		column.size_flags_stretch_ratio = 1.0
		column.custom_minimum_size.x = 10
		column.add_theme_constant_override("separation", 3)
		columns.add_child(column)
		add_label(column, tr(BRANCH_KEYS[branch]), Color(1, 0.85, 0.45)).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for node in tree.nodes_in_branch(branch):
			_add_node_button(column, tree, member, node)

	add_button(self, tr("UI_TREE_RESET"), _on_reset_pressed, tr("UI_TREE_RESET_CONFIRM"))


func _add_node_button(column: Node, tree: SkillTree, member: PartyMemberState, node: SkillTreeNode) -> void:
	var text := tr("UI_NODE_COST") % [tr(node.name_key), node.cost]
	var button := add_button(column, text, _on_node_pressed.bind(node.id), tr(node.description_key))
	match SkillTreeRules.check(tree, member, node.id):
		SkillTreeRules.Check.ALREADY_UNLOCKED:
			button.add_theme_color_override("font_color", COLOR_LEARNED)
			button.add_theme_color_override("font_focus_color", COLOR_LEARNED)
			button.add_theme_color_override("font_hover_color", COLOR_LEARNED)
		SkillTreeRules.Check.OK:
			pass
		_:
			# Still focusable (so the description can be read), just grey.
			button.add_theme_color_override("font_color", COLOR_LOCKED)


func _on_node_pressed(node_id: StringName) -> void:
	var tree := database.get_character(selected_member).skill_tree
	var member := state.find_member(selected_member)
	var node := tree.find_node(node_id)
	var message := ""
	match SkillTreeRules.check(tree, member, node_id):
		SkillTreeRules.Check.OK:
			SkillTreeRules.unlock(tree, member, node_id)
			message = tr("UI_NODE_LEARNED") % tr(node.name_key)
		SkillTreeRules.Check.ALREADY_UNLOCKED:
			message = tr("UI_NODE_ALREADY")
		SkillTreeRules.Check.NEEDS_PREVIOUS_NODE:
			message = tr("UI_NODE_NEEDS_PREVIOUS")
		SkillTreeRules.Check.NEEDS_SHRINE:
			message = tr("UI_NODE_NEEDS_SHRINE")
		SkillTreeRules.Check.NOT_ENOUGH_POINTS:
			message = tr("UI_NODE_NOT_ENOUGH_POINTS")
	refresh_with_message(message)


func _on_reset_pressed() -> void:
	if not _confirm_reset:
		_confirm_reset = true
		hint_changed.emit(tr("UI_TREE_RESET_CONFIRM"))
		return
	_confirm_reset = false
	SkillTreeRules.reset(state.find_member(selected_member))
	refresh_with_message(tr("UI_TREE_RESET_DONE"))


func _select_member(member_id: StringName) -> void:
	_confirm_reset = false
	super._select_member(member_id)
