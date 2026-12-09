# Smoke test for the battle screen: it loads, shows every fighter, and a
# whole battle can be played to the end by "pressing" its buttons.
# No pixels are checked: the rules are tested in tests/unit/battle/.
extends GutTest

const BattleSceneFile := preload("res://presentation/battle/battle_scene.tscn")

var scene: Control


func before_each() -> void:
	scene = BattleSceneFile.instantiate()
	add_child_autofree(scene)


func test_shows_one_view_per_fighter() -> void:
	var views := scene.find_children("*", "BattlerView", true, false)
	assert_eq(views.size(), scene.battle.combatants.size())


func test_timeline_is_filled() -> void:
	# The title label plus the upcoming turns.
	assert_eq(scene.get_node("%TimelineBar").get_child_count(), Battle.TIMELINE_PREVIEW_LENGTH + 1)


func test_a_whole_battle_can_be_played() -> void:
	for i in 300:
		if scene.battle.is_over():
			break
		if scene.battle.is_party_turn():
			var actor: Combatant = scene.battle.current_actor()
			scene.choose_skill(actor.skills[0])
			scene.choose_target(scene.battle.alive_on_team(Combatant.Team.ENEMY)[0])
		else:
			scene.play_enemy_turn()
	assert_true(scene.battle.is_over(), "The battle should end.")
	assert_true(scene.get_node("%ResultPanel").visible, "The result should be shown.")


func test_restart_begins_a_fresh_battle() -> void:
	var old_battle: Battle = scene.battle
	scene.start_battle()
	assert_ne(scene.battle, old_battle)
	assert_false(scene.get_node("%ResultPanel").visible)
	var views := scene.find_children("*", "BattlerView", true, false)
	assert_eq(views.size(), scene.battle.combatants.size())


func test_long_timeline_does_not_stretch_the_screen() -> void:
	# Regression: long names (e.g. "Bestia corrotta 1" in Italian) used to
	# make the timeline wider than the screen and push everything sideways.
	var beast: Combatant = scene.battle.find(&"corrupted_beast_1")
	var many: Array[Combatant] = []
	for i in 12:
		many.append(beast)
	scene._names[beast] = "A very very long enemy name"
	scene._on_timeline_changed(many)
	var screen_width: float = ProjectSettings.get_setting("display/window/size/viewport_width")
	assert_lte(scene.get_node("Margin").get_combined_minimum_size().x, screen_width)
