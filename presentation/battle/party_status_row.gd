# One line of the party panel (bottom right): name, HP, combo points and
# dragon form bar of ONE member. The fighter on the field is a BattlerView;
# this row shows the numbers of the same Combatant, and only reads them.
class_name PartyStatusRow
extends Control

# Touching the row counts as touching the fighter.
signal tapped(row: PartyStatusRow)

const ROW_SIZE := Vector2(268, 25)
const ACTIVE_COLOR := Color(1, 0.87, 0.45)
const HP_COLOR := Color(0.36, 0.8, 0.42)
const HP_LOW_COLOR := Color(0.93, 0.35, 0.3)
# Below this share of the maximum the bar turns red.
const LOW_HP := 0.25
const PIP_X := 178.0

var combatant: Combatant

var _name_label := Label.new()
var _hp_label := Label.new()
var _hp_bar := PixelBar.new()
var _form_bar := PixelBar.new()
var _is_active := false
var _is_selectable := false


func setup(member: Combatant, display_name: String) -> void:
	combatant = member
	custom_minimum_size = ROW_SIZE
	_place(_name_label, Rect2(12, 1, 64, 22))
	_name_label.text = display_name
	_name_label.clip_text = true
	_place(_hp_label, Rect2(76, -2, 92, 18))
	_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(_hp_bar, Rect2(78, 16, 90, 6))
	_hp_bar.max_value = member.stats.max_hp
	_place(_form_bar, Rect2(PIP_X, 16, 86, 6))
	_form_bar.max_value = GameBalance.current().transformation_bar_max
	_form_bar.fill_color = BattlerView.FORM_COLORS.get(member.element, Color.WHITE)
	_form_bar.visible = member.has_transformation()
	refresh()


func refresh() -> void:
	_hp_bar.value = combatant.hp
	_hp_label.text = "%d/%d" % [combatant.hp, combatant.stats.max_hp]
	var is_low := combatant.hp <= combatant.stats.max_hp * LOW_HP
	_hp_bar.fill_color = HP_LOW_COLOR if is_low else HP_COLOR
	_hp_label.modulate = HP_LOW_COLOR.lightened(0.3) if is_low else Color.WHITE
	_form_bar.value = combatant.transformation_charge
	# A full bar shines: the Transform command is ready.
	_form_bar.modulate = Color(1.4, 1.4, 1.4) if _form_bar.is_full() else Color.WHITE
	modulate = Color.WHITE if combatant.is_alive() else Color(0.5, 0.5, 0.55)
	queue_redraw()


func set_active(active: bool) -> void:
	_is_active = active
	_name_label.modulate = ACTIVE_COLOR if active else Color.WHITE
	queue_redraw()


func set_selectable(selectable: bool) -> void:
	_is_selectable = selectable
	queue_redraw()


func _draw() -> void:
	if _is_active or _is_selectable:
		draw_rect(Rect2(Vector2.ZERO, ROW_SIZE), Color(ACTIVE_COLOR, 0.16))
	if _is_active:
		draw_colored_polygon(PackedVector2Array([Vector2(3, 7), Vector2(9, 12), Vector2(3, 17)]), ACTIVE_COLOR)
	# Combo points as small diamonds: a full one can be spent.
	for i in BattleRules.max_combo_points():
		var center := Vector2(PIP_X + 6 + i * 14, 8)
		_draw_diamond(center, 6, PixelBar.FRAME_COLOR)
		_draw_diamond(center, 4, BattlerView.COMBO_COLOR if i < combatant.combo_points else PixelBar.EMPTY_COLOR)


func _draw_diamond(center: Vector2, radius: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(0, -radius), center + Vector2(radius, 0),
		center + Vector2(0, radius), center + Vector2(-radius, 0)]), color)


func _place(node: Control, area: Rect2) -> void:
	node.position = area.position
	node.size = area.size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(node)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		tapped.emit(self)
