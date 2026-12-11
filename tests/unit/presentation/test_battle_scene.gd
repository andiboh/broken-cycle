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



# --- Started from the game --------------------------------------------------

func test_from_the_game_the_current_team_fights_with_its_hp() -> void:
	var saved_state := Game.state
	Game.state = GameState.new()
	Game.state.add_member(&"nemo")
	Game.state.find_member(&"nemo").current_hp = 33
	Game.pending_battle = load("res://data/battles/test_encounter.tres")
	var game_scene: Control = BattleSceneFile.instantiate()
	add_child_autofree(game_scene)
	var party: Array[Combatant] = game_scene.battle.alive_on_team(Combatant.Team.PARTY)
	assert_eq(party.size(), 1, "Only Nemo is in the team.")
	assert_eq(party[0].hp, 33)
	Game.pending_battle = null
	Game.state = saved_state


func test_items_command_heals_with_a_potion() -> void:
	# Run by itself, the scene puts 3 test potions in the bag.
	_play_until_party_turn()
	var actor: Combatant = scene.battle.current_actor()
	var labels: Array[String] = []
	for child in scene.get_node("%CommandRow").get_children():
		if child is Button:
			labels.append(child.text)
	assert_has(labels, tr("UI_ITEMS"))
	actor.hp -= 20
	var potion: ConsumableData = Game.database.get_item(&"potion")
	scene.choose_item(potion)
	scene.use_item_on(potion, actor)
	assert_eq(actor.hp, actor.stats.max_hp)
	assert_eq(scene.battle.inventory.count(&"potion"), 2)


func _play_until_party_turn() -> void:
	for i in 20:
		if scene.battle.is_party_turn():
			return
		scene.play_enemy_turn()
