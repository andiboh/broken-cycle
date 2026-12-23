# The look of the last places (Nest of Winds, the brothers' house) and the
# theme shared by every screen.
extends GutTest

const NestFile := preload("res://presentation/exploration/maps/nest_of_winds.tscn")
const HouseFile := preload("res://presentation/exploration/maps/brenna_brothers_house.tscn")
const THEME := "res://presentation/ui/game_theme.tres"


func before_each() -> void:
	Game.autosave_enabled = false
	Game.scene_changes_enabled = false
	Game.state = GameState.new()
	Game.state.add_member(&"nemo")


func after_each() -> void:
	Game.autosave_enabled = true
	Game.scene_changes_enabled = true


func _open(file: PackedScene) -> Node2D:
	var map: Node2D = file.instantiate()
	map.enter_cutscenes.clear()
	add_child_autofree(map)
	await wait_physics_frames(3)
	return map


# Is there something solid where the player's feet would be?
func _is_blocked(map: Node2D, spot: Vector2) -> bool:
	return map.player.test_move(Transform2D(0.0, spot), Vector2.ZERO)


func test_the_stairs_lead_from_the_tunnel_to_the_nest() -> void:
	var map := await _open(NestFile)
	map.player.position = Vector2(320, 430)
	await wait_physics_frames(2)
	for y in range(430, 100, -4):
		assert_false(_is_blocked(map, Vector2(320, y)), "Free way at y = %d" % y)


func test_nobody_walks_off_the_cliffs() -> void:
	var map := await _open(NestFile)
	# [a spot on the grass, the way to the edge]
	for walk: Array in [
		[Vector2(200, 100), Vector2(-60, 0)], [Vector2(440, 110), Vector2(60, 0)],
		[Vector2(250, 60), Vector2(0, -60)], [Vector2(250, 170), Vector2(0, 60)],
		[Vector2(130, 300), Vector2(-60, 0)], [Vector2(510, 300), Vector2(60, 0)],
		[Vector2(200, 340), Vector2(0, 60)], [Vector2(250, 440), Vector2(-80, 0)],
	]:
		assert_false(_is_blocked(map, walk[0]), "%s is on the grass" % walk[0])
		assert_true(map.player.test_move(Transform2D(0.0, walk[0]), walk[1]), "Stopped going %s from %s" % [walk[1], walk[0]])


func test_the_furniture_leaves_the_way_to_the_door() -> void:
	var map := await _open(HouseFile)
	for y in range(150, 256, 4):
		assert_false(_is_blocked(map, Vector2(320, y)), "Free way at y = %d" % y)
	assert_true(_is_blocked(map, Vector2(map.get_node("Table").position.x, 206)), "The table is solid.")


func test_every_screen_shares_one_theme() -> void:
	assert_eq(ProjectSettings.get_setting("gui/theme/custom"), THEME)
	# The pixel font is sharp only at multiples of 16.
	var theme: Theme = load(THEME)
	assert_eq(theme.default_font_size % 16, 0)


func test_no_text_has_a_character_the_font_lacks() -> void:
	var font: Font = (load(THEME) as Theme).default_font
	var missing := {}
	for character in FileAccess.get_file_as_string("res://data/localization/text.csv"):
		if character.unicode_at(0) > 32 and not font.has_char(character.unicode_at(0)):
			missing[character] = true
	assert_eq(missing.keys(), [])
