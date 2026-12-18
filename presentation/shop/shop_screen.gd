# The shop window, opened by a cutscene (OpenShopStep) when the player
# talks to a merchant.
#
#   left:  the shop's name, Buy / Sell / Leave, the Scales in the bag
#   right: the open page (what is for sale, or what can be sold), and a
#          hint line at the bottom with the description and the result
#
# It has the same look and controls as the pause menu: arrows / D-pad move,
# Enter / A press, "cancel" goes back one step and finally leaves. Mouse
# and touch simply press the buttons.
#
# This scene only shows and asks: buying and selling are done by Shop
# (core/inventory/shop.gd), the same rules the tests check.
class_name ShopScreen
extends CanvasLayer

signal closed

@onready var _shop_name_label: Label = %ShopNameLabel
@onready var _nav_buttons: VBoxContainer = %NavButtons
@onready var _scales_label: Label = %ScalesLabel
@onready var _title_label: Label = %TitleLabel
@onready var _page_holder: Control = %PageHolder
@onready var _hint_label: Label = %HintLabel

var shop: ShopData
var state: GameState
var _pages: Array[ShopPage] = []
var _current: ShopPage


func _ready() -> void:
	visible = false


func is_open() -> bool:
	return visible


func open(shop_data: ShopData, game_state: GameState, database: GameDatabase) -> void:
	shop = shop_data
	state = game_state
	_shop_name_label.text = tr(shop.name_key)
	_build_pages(database)
	visible = true
	_update_scales()
	_nav_buttons.get_child(0).grab_focus()
	show_page(_pages[0], false)


func close() -> void:
	if not visible:
		return
	visible = false
	_current = null
	closed.emit()


# The pages are built each time the shop opens: another merchant may not
# buy anything, so the Sell button is not always there.
func _build_pages(database: GameDatabase) -> void:
	for child in _nav_buttons.get_children() + _page_holder.get_children():
		child.get_parent().remove_child(child)
		child.queue_free()
	_pages = [BuyPage.new()]
	if shop.buys_items:
		_pages.append(SellPage.new())
	for page in _pages:
		page.shop = shop
		page.setup(state, database)
		page.visible = false
		page.hint_changed.connect(_on_hint_changed)
		page.scales_changed.connect(_update_scales)
		_page_holder.add_child(page)
		_add_nav_button(tr(page.title_key()), show_page.bind(page, true)).focus_entered.connect(show_page.bind(page, false))
	_add_nav_button(tr("UI_LEAVE_SHOP"), close)


func _add_nav_button(text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, MenuPage.ROW_HEIGHT + 2)
	button.pressed.connect(on_pressed)
	_nav_buttons.add_child(button)
	return button


# Shows a page. With `enter` the focus also moves inside it (a press);
# without, the page is only previewed (the focus stays on the left).
func show_page(page: ShopPage, enter: bool) -> void:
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


func current_page() -> ShopPage:
	return _current


func _update_scales() -> void:
	_scales_label.text = tr("UI_SCALES_AMOUNT") % state.inventory.scales


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"cancel"):
		get_viewport().set_input_as_handled()
		go_back()
	elif event.is_action_pressed(&"menu"):
		get_viewport().set_input_as_handled()
		close()


# One step back: from the page to the left list, then out of the shop.
func go_back() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if _current != null and focused != null and _current.is_ancestor_of(focused):
		_nav_buttons.get_child(_pages.find(_current)).grab_focus()
		return
	close()


func _on_hint_changed(text: String) -> void:
	_hint_label.text = text
