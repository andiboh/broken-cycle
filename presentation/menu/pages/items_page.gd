# Items page: the bag, and potions used outside battle.
#
#   list of items  --press a potion-->  choose an ally  --press-->  heal
#   list of items  --press a repellent-->  no fights for a while
#
# The healing itself is ItemUse (core/inventory/item_use.gd).
class_name ItemsPage
extends MenuPage

# The four pockets, in the order they are shown.
const CATEGORY_ORDER: Array[ItemData.Category] = [
	ItemData.Category.CONSUMABLE,
	ItemData.Category.EQUIPMENT,
	ItemData.Category.MATERIAL,
	ItemData.Category.KEY_ITEM,
]

const HEALED_COLOR := Color(0.6, 2.0, 0.7)

# The potion being used, while choosing who drinks it. Null = item list.
var _chosen: ItemData
# Who has just been healed: their line lights up green for a moment.
var _just_healed: StringName = &""


func title_key() -> String:
	return "UI_ITEMS"


func open() -> void:
	_chosen = null
	super.open()


func refresh() -> void:
	clear()
	if _chosen == null:
		_build_item_list()
	else:
		_build_ally_list()


func go_back() -> bool:
	if _chosen == null:
		return false
	_chosen = null
	refresh()
	focus_first()
	return true


func _build_item_list() -> void:
	var list := add_scroll_list()
	if state.inventory.item_ids().is_empty():
		add_label(list, tr("UI_BAG_EMPTY"))
		return
	for category in CATEGORY_ORDER:
		var ids := state.inventory.ids_in_category(category, database)
		if ids.is_empty():
			continue
		add_label(list, tr("ITEM_CATEGORY_" + ItemData.Category.find_key(category)), Color(1, 0.85, 0.45))
		for item_id in ids:
			var item := database.get_item(item_id)
			var text := tr("UI_ITEM_COUNT") % [tr(item.name_key), state.inventory.count(item_id)]
			add_button(list, text, _on_item_pressed.bind(item), tr(item.description_key))


func _build_ally_list() -> void:
	add_label(self, tr("UI_ITEM_COUNT") % [tr(_chosen.name_key), state.inventory.count(_chosen.id)], Color(1, 0.85, 0.45))
	add_label(self, tr("UI_CHOOSE_ALLY"))
	for member in state.members:
		var text := tr("UI_MEMBER_HP") % [
			UiText.member_name(member.id, database, state),
			Progression.current_hp(member, database),
			Progression.max_hp(member, database),
		]
		var button := add_button(self, text, _on_ally_pressed.bind(member.id))
		if member.id == _just_healed:
			button.create_tween().tween_property(button, "modulate", Color.WHITE, 0.8).from(HEALED_COLOR)
	_just_healed = &""
	add_button(self, tr("UI_BACK"), go_back)


func _on_item_pressed(item: ItemData) -> void:
	# A repellent is for the whole party: no ally to choose.
	if item is ConsumableData and (item as ConsumableData).is_repellent():
		var used := ItemUse.use_repellent(state, item)
		refresh_with_message(tr("UI_REPELLENT_USED") if used else tr("UI_NOT_USABLE_HERE"))
		return
	if not item is ConsumableData or (item as ConsumableData).heal_hp <= 0:
		hint_changed.emit(tr("UI_NOT_USABLE_HERE"))
		return
	_chosen = item
	refresh()
	focus_first()


func _on_ally_pressed(member_id: StringName) -> void:
	var who := UiText.member_name(member_id, database, state)
	var message := tr("UI_NOT_USABLE_HERE")
	match ItemUse.check(state, member_id, _chosen, database):
		ItemUse.Check.OK:
			_just_healed = member_id
			message = tr("LOG_HEALED") % [who, ItemUse.use(state, member_id, _chosen, database)]
		ItemUse.Check.HP_FULL:
			message = tr("UI_HP_ALREADY_FULL") % who
	# The last potion is gone: back to the list.
	if not state.inventory.has(_chosen.id):
		go_back()
		hint_changed.emit(message)
		return
	refresh_with_message(message)
