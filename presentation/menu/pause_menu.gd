# The pause menu, opened on a map with the "menu" action (Tab, Start) or,
# later, with the touch button.
#
#   left:  the six pages (Items, Equipment, Skills, Squad, Status, Save)
#          + Close, then Scales and play time
#   right: the open page, and a hint line at the bottom
#
# Controls: arrows / D-pad / stick move between buttons, Enter / A press,
# "cancel" (Esc, Backspace, X, B) goes back one step and finally closes.
# Mouse and touch simply press the buttons.
#
# This scene only shows and asks: every change goes through the logic in
# core/ (ItemUse, EquipmentRules, SkillTreeRules, GameState, Game.save).
class_name PauseMenu
extends CanvasLayer

signal closed

@onready var _nav_buttons: VBoxContainer = %NavButtons
@onready var _scales_label: Label = %ScalesLabel
@onready var _time_label: Label = %TimeLabel
@onready var _title_label: Label = %TitleLabel
@onready var _page_holder: Control = %PageHolder
@onready var _hint_label: Label = %HintLabel

var _pages: Array[MenuPage] = []
var _current: MenuPage
var _save_page: SavePage


func _ready() -> void:
	visible = false
	# One object per page; their buttons are built when a page opens.
	_save_page = SavePage.new()
	_pages = [ItemsPage.new(), EquipmentPage.new(), SkillsPage.new(), SquadPage.new(), StatusPage.new(), _save_page]
	for page in _pages:
		page.visible = false
		page.hint_changed.connect(_on_hint_changed)
		_page_holder.add_child(page)
		var button := Button.new()
		button.text = tr(page.title_key())
		button.custom_minimum_size = Vector2(0, MenuPage.ROW_HEIGHT + 2)
		button.pressed.connect(show_page.bind(page, true))
		# Moving over the list with arrows previews each page.
		button.focus_entered.connect(show_page.bind(page, false))
		_nav_buttons.add_child(button)
	var close_button := Button.new()
	close_button.text = tr("UI_CLOSE")
	close_button.custom_minimum_size = Vector2(0, MenuPage.ROW_HEIGHT + 2)
	close_button.pressed.connect(close)
	_nav_buttons.add_child(close_button)


func is_open() -> bool:
	return visible


# `player_position` is where the player stands, for the Save page.
func open(player_position: Vector2 = Vector2.ZERO) -> void:
	_save_page.player_position = player_position
	for page in _pages:
		page.setup(Game.state, Game.database)
	visible = true
	_update_info()
	# Start on the first page, with the focus on the left list.
	_nav_buttons.get_child(0).grab_focus()
	show_page(_pages[0], false)


func close() -> void:
	if not visible:
		return
	visible = false
	if _current != null:
		_current.visible = false
		_current = null
	closed.emit()


# Shows a page. With `enter` the focus also moves inside it (a press);
# without, the page is only previewed (the focus stays on the left).
func show_page(page: MenuPage, enter: bool) -> void:
	if page != _current:
		if _current != null:
			_current.visible = false
		_current = page
		_hint_label.text = ""
		_title_label.text = tr(page.title_key())
		page.visible = true
		page.open()
	if enter:
		page.focus_first()


func _process(_delta: float) -> void:
	if visible:
		_update_info()


func _update_info() -> void:
	_scales_label.text = tr("UI_SCALES_AMOUNT") % Game.state.inventory.scales
	_time_label.text = tr("UI_PLAY_TIME") % UiText.play_time(Game.state.play_time_seconds)


# _input runs before the map's own input: while the menu is open it takes
# "cancel" and "menu" for itself, so the map never sees them.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"cancel"):
		get_viewport().set_input_as_handled()
		go_back()
	elif event.is_action_pressed(&"menu"):
		get_viewport().set_input_as_handled()
		close()


# One step back: inside a page first (the page may have its own steps),
# then from the page to the left list, then the menu closes.
func go_back() -> void:
	if _focus_is_in_page():
		if not _current.go_back():
			_nav_buttons.get_child(_pages.find(_current)).grab_focus()
		return
	close()


func _focus_is_in_page() -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	return _current != null and focused != null and _current.is_ancestor_of(focused)


func _on_hint_changed(text: String) -> void:
	_hint_label.text = text
