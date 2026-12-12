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


# --- Touch: tapping the fighters ---------------------------------------------

func test_choosing_a_target_frames_the_enemies_in_gold() -> void:
	_play_until_party_turn()
	var actor: Combatant = scene.battle.current_actor()
	scene.choose_skill(actor.skills[0])
	for combatant in scene.battle.combatants:
		var expected: bool = combatant.team == Combatant.Team.ENEMY and combatant.is_alive()
		assert_eq(scene._views[combatant].is_selectable(), expected)


func test_tapping_an_enemy_attacks_it() -> void:
	_play_until_party_turn()
	var actor: Combatant = scene.battle.current_actor()
	var enemy: Combatant = scene.battle.alive_on_team(Combatant.Team.ENEMY)[0]
	var hp_before := enemy.hp
	scene.choose_skill(actor.skills[0])
	_tap(scene._views[enemy])
	assert_lt(enemy.hp, hp_before, "The tapped enemy took the hit.")
	for view in scene._views.values():
		assert_false(view.is_selectable(), "The gold frames go away after the choice.")


func test_tapping_a_fighter_outside_a_choice_does_nothing() -> void:
	_play_until_party_turn()
	var actor: Combatant = scene.battle.current_actor()
	var enemy: Combatant = scene.battle.alive_on_team(Combatant.Team.ENEMY)[0]
	var hp_before := enemy.hp
	_tap(scene._views[enemy])
	assert_eq(enemy.hp, hp_before)
	assert_eq(scene.battle.current_actor(), actor, "Still the same turn.")


func test_tapping_an_ally_uses_the_chosen_potion() -> void:
	_play_until_party_turn()
	var actor: Combatant = scene.battle.current_actor()
	actor.hp -= 20
	scene.choose_item(Game.database.get_item(&"potion"))
	_tap(scene._views[actor])
	assert_eq(actor.hp, actor.stats.max_hp)


func test_command_buttons_are_big_enough_for_a_finger() -> void:
	_play_until_party_turn()
	for child in scene.get_node("%CommandRow").get_children():
		if child is Button:
			assert_gte(child.get_combined_minimum_size().y, 32.0)


func test_cancel_goes_back_from_the_target_choice() -> void:
	_play_until_party_turn()
	var actor: Combatant = scene.battle.current_actor()
	scene.choose_skill(actor.skills[0])
	var cancel := InputEventAction.new()
	cancel.action = &"cancel"
	cancel.pressed = true
	scene._unhandled_input(cancel)
	for view in scene._views.values():
		assert_false(view.is_selectable())


# A finger on a phone reaches a Control as a left mouse click.
func _tap(view: BattlerView) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	view._gui_input(click)


func _play_until_party_turn() -> void:
	for i in 20:
		if scene.battle.is_party_turn():
			return
		scene.play_enemy_turn()


# --- Defend, techniques, combo points (PR 18) ---------------------------------

func _command_labels() -> Array[String]:
	var labels: Array[String] = []
	for child in scene.get_node("%CommandRow").get_children():
		if child is Button:
			labels.append(child.text)
	return labels


func test_every_turn_offers_defend() -> void:
	_play_until_party_turn()
	assert_has(_command_labels(), tr("UI_DEFEND"))


func test_defend_button_defends() -> void:
	_play_until_party_turn()
	var actor: Combatant = scene.battle.current_actor()
	scene.choose_defend()
	assert_true(actor.is_defending)
	assert_ne(scene.battle.current_actor(), actor, "Defend costs the turn.")


func test_lin_has_techniques_with_their_cost() -> void:
	# Run by itself, the test battle teaches the whole tree: Lin has her
	# Combo techniques.
	var lin: Combatant = scene.battle.find(&"lin")
	assert_gt(lin.skills.size(), 1)
	for i in 30:
		if scene.battle.current_actor() == lin:
			break
		if scene.battle.is_party_turn():
			scene.choose_defend()
		else:
			scene.play_enemy_turn()
	assert_eq(scene.battle.current_actor(), lin)
	assert_has(_command_labels(), tr("UI_TECHNIQUES"))
	scene._show_technique_buttons(lin)
	var disabled := 0
	for child in scene.get_node("%CommandRow").get_children():
		if child is Button and child.disabled:
			disabled += 1
	assert_eq(disabled, lin.skills.size() - 1, "With 0 CP no technique can be used yet.")


func test_the_command_row_fits_the_screen() -> void:
	TranslationServer.set_locale("it")
	var lin: Combatant = scene.battle.find(&"lin")
	lin.combo_points = 5
	scene._show_technique_buttons(lin)
	var screen_width: float = ProjectSettings.get_setting("display/window/size/viewport_width")
	assert_lte(scene.get_node("Margin").get_combined_minimum_size().x, screen_width)
	TranslationServer.set_locale("en")


# --- Transformation, squad attack, swap (PR 19) -------------------------------

func _until_turn_of(battle_scene: Control, id: StringName) -> Combatant:
	for i in 50:
		var actor: Combatant = battle_scene.battle.current_actor()
		if battle_scene.battle.is_party_turn() and actor.data_id == id:
			return actor
		if battle_scene.battle.is_party_turn():
			battle_scene.choose_defend()
		else:
			battle_scene.play_enemy_turn()
	return null


func _command_texts(battle_scene: Control) -> Array[String]:
	var texts: Array[String] = []
	for child in battle_scene.get_node("%CommandRow").get_children():
		if child is Button:
			texts.append(child.text)
	return texts


func test_transform_command_appears_with_a_full_bar_and_shows_the_form() -> void:
	var full: Control = BattleSceneFile.instantiate()
	full.test_full_bars = true
	add_child_autofree(full)
	var lin := _until_turn_of(full, &"lin")
	assert_not_null(lin)
	assert_has(_command_texts(full), tr("UI_TRANSFORM"))
	full.choose_transform()
	assert_true(lin.is_transformed)
	assert_eq(full.battle.current_actor(), lin, "Still Lin's turn.")
	assert_does_not_have(_command_texts(full), tr("UI_TRANSFORM"))
	assert_true(full._views[lin].is_showing_form())


func test_squad_attack_command_appears_with_a_full_bar() -> void:
	var full: Control = BattleSceneFile.instantiate()
	full.test_full_bars = true
	add_child_autofree(full)
	assert_has(_command_texts(full), tr("SKILL_TEAM_UNITY_STRIKE_NAME"))
	full.choose_team_attack()
	assert_eq(full.battle.squad_bar, 0)


func test_swap_puts_the_newcomer_in_the_same_slot() -> void:
	var saved_state := Game.state
	Game.state = GameState.new()
	for id in [&"nemo", &"bram", &"lin"]:
		Game.state.add_member(id)
	Game.state.set_active([&"nemo", &"lin"] as Array[StringName])
	Game.pending_battle = load("res://data/battles/test_encounter.tres")
	var game_scene: Control = BattleSceneFile.instantiate()
	add_child_autofree(game_scene)
	var actor := _until_turn_of(game_scene, &"nemo")
	assert_has(_command_texts(game_scene), tr("UI_SWAP"))
	var bram: Combatant = game_scene.battle.bench[0]
	var slot: int = game_scene._views[actor].get_index()
	game_scene.choose_swap(bram)
	assert_eq(game_scene._views[bram].get_index(), slot)
	assert_false(game_scene._views.has(actor))
	assert_eq(game_scene.battle.current_actor(), bram)
	Game.pending_battle = null
	Game.state = saved_state
