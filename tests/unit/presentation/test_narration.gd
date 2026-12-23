# The narration screen: the prologue before the cave, and the end of the
# chapter before the title screen.
extends GutTest

const ScreenFile := preload("res://presentation/narration/narration_screen.tscn")
const PROLOGUE := preload("res://data/narrations/prologue.tres")
const CHAPTER_END := preload("res://data/narrations/chapter_1_end.tres")

var _saved_state: GameState


func before_each() -> void:
	_saved_state = Game.state
	Game.scene_changes_enabled = false
	Game.requested_scene = ""


func after_each() -> void:
	Game.pending_narration = null
	Game.scene_changes_enabled = true
	Game.requested_scene = ""
	Game.state = _saved_state


func _open() -> Control:
	var screen: Control = ScreenFile.instantiate()
	add_child_autofree(screen)
	return screen


func test_a_new_game_opens_with_the_prologue() -> void:
	Game.start_new_game()
	assert_eq(Game.requested_scene, Game.NARRATION_SCENE)
	assert_eq(Game.pending_narration, PROLOGUE)


func test_going_on_page_by_page_leads_to_the_cave() -> void:
	Game.start_new_game()
	var screen := _open()
	Game.requested_scene = ""
	for i in PROLOGUE.pages.size():
		assert_eq(screen.page_index, i)
		assert_true(screen.is_typing(), "The text writes itself.")
		screen.confirm()
		assert_false(screen.is_typing(), "First press: the whole text at once.")
		assert_eq(screen.page_index, i, "Still on the same page.")
		screen.confirm()
	assert_eq(Game.requested_scene, Game.LOCATION_SCENES[&"nameless_cave"])
	assert_null(Game.pending_narration)


func test_the_prologue_can_be_skipped() -> void:
	Game.start_new_game()
	var screen := _open()
	screen.get_node("%SkipButton").pressed.emit()
	assert_eq(Game.requested_scene, Game.LOCATION_SCENES[&"nameless_cave"])


func test_the_end_of_the_chapter_leads_to_the_title() -> void:
	Game.play_narration(CHAPTER_END)
	var screen := _open()
	assert_true(screen.get_node("%TitleLabel").visible, "A title card.")
	for i in CHAPTER_END.pages.size():
		screen.confirm()
	assert_eq(Game.requested_scene, Game.TITLE_SCENE)


# Every page has its text in both languages, and it fits the screen.
func test_every_page_is_translated_and_fits() -> void:
	var before := TranslationServer.get_locale()
	for locale in ["en", "it"]:
		TranslationServer.set_locale(locale)
		for data in [PROLOGUE, CHAPTER_END]:
			Game.pending_narration = data
			var screen := _open()
			for page in data.pages:
				assert_ne(tr(page.text_key), page.text_key, "%s in %s" % [page.text_key, locale])
				await wait_frames(1)
				var label: Label = screen.get_node("%TextLabel")
				assert_lte(label.get_line_count() * (label.get_line_height() + 2), 108,
					"%s in %s is too long." % [page.text_key, locale])
				if page != data.pages[-1]:
					screen.show_next_page()
	TranslationServer.set_locale(before)
