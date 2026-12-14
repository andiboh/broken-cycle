# Equipment page: what each member wears, and changing it.
#
#   member tabs + the three slots  --press a slot-->  what fits from the bag
#
# The rules (the item leaves the bag while worn, who can wear what) are
# EquipmentRules (core/inventory/equipment_rules.gd).
class_name EquipmentPage
extends MenuPage

# The slot being changed. -1 = showing the slots.
var _slot: int = -1


func title_key() -> String:
	return "UI_MENU_EQUIPMENT"


func open() -> void:
	_slot = -1
	super.open()


func refresh() -> void:
	clear()
	if selected_member == &"":
		return
	if _slot < 0:
		_build_slots()
	else:
		_build_choices()


func go_back() -> bool:
	if _slot < 0:
		return false
	var slot := _slot
	_slot = -1
	refresh()
	# Back on the slot we came from (after the member tabs).
	focus_button(state.members.size() + slot)
	return true


func _build_slots() -> void:
	add_member_tabs()
	var member := state.find_member(selected_member)
	for slot in EquipmentData.Slot.values():
		var worn_id: StringName = member.equipment.get(slot, &"")
		var worn_text := _item_text(worn_id) if worn_id != &"" else tr("UI_NOTHING_WORN")
		var hint := tr(database.get_item(worn_id).description_key) if worn_id != &"" else tr("UI_EQUIP_HINT")
		add_button(self, tr("UI_SLOT_LINE") % [tr("SLOT_" + EquipmentData.Slot.find_key(slot)), worn_text], _on_slot_pressed.bind(slot), hint)
	_add_stats_line(member)


func _build_choices() -> void:
	var member := state.find_member(selected_member)
	add_label(self, tr("SLOT_" + EquipmentData.Slot.find_key(_slot)), Color(1, 0.85, 0.45))
	var list := add_scroll_list()
	if member.equipment.has(_slot):
		add_button(list, tr("UI_UNEQUIP"), _on_unequip_pressed)
	var found := false
	for item_id in state.inventory.ids_in_category(ItemData.Category.EQUIPMENT, database):
		var item := database.get_item(item_id) as EquipmentData
		if item.slot != _slot or not item.can_be_worn_by(selected_member):
			continue
		found = true
		add_button(list, _item_text(item_id) + "  " + _bonus_text(item), _on_item_pressed.bind(item), tr(item.description_key))
	if not found:
		add_label(list, tr("UI_NOTHING_TO_EQUIP"))
	add_button(self, tr("UI_BACK"), go_back)


# "Wind Blade (Rare)"
func _item_text(item_id: StringName) -> String:
	var item := database.get_item(item_id) as EquipmentData
	if item == null:
		return String(item_id)
	return tr("UI_ITEM_RARITY") % [tr(item.name_key), tr("RARITY_" + EquipmentData.Rarity.find_key(item.rarity))]


# "Attack +12"
func _bonus_text(item: EquipmentData) -> String:
	var parts: PackedStringArray = []
	for stat in EquipmentData.STAT_NAMES:
		var value: int = item.get(stat)
		if value != 0:
			parts.append("%s %+d" % [UiText.stat_name(stat), value])
	return ", ".join(parts)


# The member's stats with what they wear now, so a change shows at once.
func _add_stats_line(member: PartyMemberState) -> void:
	var sheet := Progression.current_character(database.get_character(member.id), member, database)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 24)
	add_child(grid)
	for stat in EquipmentData.STAT_NAMES:
		add_label(grid, tr("UI_STAT_VALUE") % [UiText.stat_name(stat), sheet.base_stats.get(stat)], Color(1, 1, 1, 0), false)


func _on_slot_pressed(slot: EquipmentData.Slot) -> void:
	_slot = slot
	refresh()
	focus_first()


func _on_item_pressed(item: EquipmentData) -> void:
	var equipped := EquipmentRules.equip(state, selected_member, item)
	go_back()
	if equipped:
		hint_changed.emit(tr("UI_EQUIPPED") % [UiText.member_name(selected_member, database, state), tr(item.name_key)])


func _on_unequip_pressed() -> void:
	var item_id: StringName = state.find_member(selected_member).equipment.get(_slot, &"")
	var removed := EquipmentRules.unequip(state, selected_member, _slot)
	go_back()
	if removed:
		hint_changed.emit(tr("UI_UNEQUIPPED") % [UiText.member_name(selected_member, database, state), UiText.item_name(item_id, database)])
	else:
		hint_changed.emit(tr("UI_UNEQUIP_REFUSED"))
