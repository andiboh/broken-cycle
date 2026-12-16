# MenuPage: what every page of the pause menu has in common.
#
# A page is a column of controls built in code (the lists change with the
# bag, the party, the tree...). Each page:
#   - rebuilds itself in refresh(),
#   - tells the menu what to write in the hint line at the bottom
#     (signal hint_changed),
#   - can handle "back" by itself (for example: from "choose an ally"
#     back to the item list) by returning true from go_back().
#
# The real work (using a potion, equipping, buying a node) is always done
# by the logic in core/. A page only shows and asks.
class_name MenuPage
extends VBoxContainer

signal hint_changed(text: String)

# Tall enough for a finger on a phone (the screen is 640x360, scaled up).
const ROW_HEIGHT := 30

var state: GameState
var database: GameDatabase
# The member the page is showing (Equipment, Skills, Status).
var selected_member: StringName = &""
# The tab of that member, if the page has member tabs.
var _selected_tab: Button


func setup(game_state: GameState, game_database: GameDatabase) -> void:
	state = game_state
	database = game_database
	add_theme_constant_override("separation", 4)
	size_flags_vertical = Control.SIZE_EXPAND_FILL


# The key of the page title (for example "UI_ITEMS"). Every page sets it.
func title_key() -> String:
	return ""


# Called when the player opens the page from the menu.
func open() -> void:
	if selected_member == &"" or not state.has_member(selected_member):
		selected_member = state.members[0].id if not state.members.is_empty() else &""
	refresh()


# Rebuilds the page from the current state. Every page writes its own.
func refresh() -> void:
	pass


# "Back" pressed inside the page. Return true if the page handled it
# (it went back one step by itself); false lets the menu take over.
func go_back() -> bool:
	return false


# Puts the keyboard/controller focus on the first button of the page
# (on pages with member tabs: on the tab of the member on show).
func focus_first() -> void:
	if is_instance_valid(_selected_tab) and _selected_tab.is_inside_tree():
		_selected_tab.grab_focus()
		return
	var buttons := _buttons()
	if not buttons.is_empty():
		buttons[0].grab_focus()


# --- Building blocks for the pages ----------------------------------------

# Removes every control of the page (or of one of its parts).
func clear(parent: Node = self) -> void:
	if parent == self:
		_selected_tab = null
	for child in parent.get_children():
		# remove_child first: queue_free waits for the end of the frame,
		# and focus must not stay on a button that is going away.
		parent.remove_child(child)
		child.queue_free()


# A full-width button. `hint` is written in the hint line when the
# button gets the focus (keyboard, controller) or the mouse goes over it.
func add_button(parent: Node, text: String, on_pressed: Callable, hint: String = "") -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, ROW_HEIGHT)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	# Long Italian words are cut with "..." instead of stretching the screen.
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.clip_text = true
	button.pressed.connect(on_pressed)
	if hint != "":
		button.focus_entered.connect(hint_changed.emit.bind(hint))
		button.mouse_entered.connect(hint_changed.emit.bind(hint))
	parent.add_child(button)
	return button


# A line of text. Long text is cut with "..." so it never widens the
# layout. Labels in a grid pass clip = false: a clipped label asks for no
# width at all, and a grid column would shrink it to nothing.
func add_label(parent: Node, text: String, color: Color = Color(1, 1, 1, 0), clip: bool = true) -> Label:
	var label := Label.new()
	label.text = text
	if clip:
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.clip_text = true
	if color.a > 0:
		label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


# A list that scrolls when it is longer than the page. The scroll follows
# the focus, so the controller never selects a hidden button.
func add_scroll_list(parent: Node = self) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	parent.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 3)
	scroll.add_child(list)
	return list


# A row of tabs, one per party member: pressing one shows that member.
func add_member_tabs(parent: Node = self) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	parent.add_child(row)
	for member in state.members:
		var tab := add_button(row, UiText.member_name(member.id, database, state), _select_member.bind(member.id))
		tab.alignment = HORIZONTAL_ALIGNMENT_CENTER
		tab.custom_minimum_size.x = 64
		# The member on show looks "pressed".
		tab.toggle_mode = true
		tab.button_pressed = member.id == selected_member
		if tab.button_pressed:
			_selected_tab = tab
	return row


func _select_member(member_id: StringName) -> void:
	selected_member = member_id
	refresh()
	# Keep the focus on the tab just pressed, so left/right keeps working.
	var index := state.members.find(state.find_member(member_id))
	var buttons := _buttons()
	if index >= 0 and index < buttons.size():
		buttons[index].grab_focus()


# Focuses the button at `index` (or the last one, if the list got shorter).
func focus_button(index: int) -> void:
	var buttons := _buttons()
	if buttons.is_empty():
		return
	buttons[clampi(index, 0, buttons.size() - 1)].grab_focus()


# Rebuilds the page after an action, keeps the focus where it was, and
# then shows `message` in the hint line. The message goes last on
# purpose: moving the focus writes the button's own hint, and the message
# must win.
func refresh_with_message(message: String) -> void:
	var focused := index_of_focused()
	refresh()
	focus_button(focused)
	if message != "":
		hint_changed.emit(message)


func index_of_focused() -> int:
	return _buttons().find(get_viewport().gui_get_focus_owner())


# Every visible button of the page, top to bottom.
func _buttons() -> Array[Button]:
	var result: Array[Button] = []
	for node in find_children("*", "Button", true, false):
		if node.is_visible_in_tree() and not node.is_queued_for_deletion():
			result.append(node)
	return result
