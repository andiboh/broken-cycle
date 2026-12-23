# The look of the battles: every place has its scenery, every enemy its
# picture, and the backdrop can be built and leaned without errors.
extends GutTest

const BATTLE_PLACES: Array[StringName] = [
	&"brenna", &"brenna_woods", &"hollen_hills", &"whispering_tunnel_1",
	&"whispering_tunnel_2", &"whispering_tunnel_hall", &"nest_of_winds",
]


func test_every_place_with_battles_has_its_backdrop() -> void:
	for place in BATTLE_PLACES:
		var id := StringName("backdrop_%s" % place)
		assert_true(AssetRegistry.has_asset(id), "%s is in the catalog" % id)
		assert_true(AssetRegistry.get_asset(id) is BackdropData, "%s is a backdrop" % id)


func test_every_picture_of_a_backdrop_is_in_the_catalog() -> void:
	for place in BATTLE_PLACES:
		var data := AssetRegistry.get_asset(StringName("backdrop_%s" % place)) as BackdropData
		assert_true(AssetRegistry.has_asset(data.ground_sheet_id))
		for layer in data.layers:
			for id in layer.picture_ids:
				assert_true(AssetRegistry.has_asset(id), "%s: %s" % [place, id])


func test_no_enemy_shows_the_placeholder() -> void:
	for file in DirAccess.get_files_at("res://data/enemies/"):
		var enemy := load("res://data/enemies/" + file.trim_suffix(".remap")) as EnemyData
		var path := AssetRegistry.get_asset_path(StringName("battler_%s" % enemy.id))
		assert_ne(path, "", "%s has a picture" % enemy.id)
		assert_false(path.contains("placeholder"), "%s has a real picture" % enemy.id)


func test_changing_backdrop_replaces_the_old_one() -> void:
	var backdrop := BattleBackdrop.new()
	add_child_autofree(backdrop)
	var data := AssetRegistry.get_asset(&"backdrop_brenna") as BackdropData
	backdrop.show_backdrop(data)
	var pieces := backdrop.get_child_count()
	assert_gt(pieces, 0)
	backdrop.show_backdrop(data)
	assert_eq(backdrop.get_child_count(), pieces)
	backdrop.lean(1.0)


func test_party_panel_has_one_row_per_member_and_can_be_tapped() -> void:
	var scene: Control = load("res://presentation/battle/battle_scene.tscn").instantiate()
	add_child_autofree(scene)
	for i in 20:
		if scene.battle.is_party_turn():
			break
		scene.play_enemy_turn()
	var actor: Combatant = scene.battle.current_actor()
	assert_eq(scene.get_node("%StatusRows").get_child_count(), scene.battle.party_members().size())
	actor.hp -= 20
	scene.choose_item(Game.database.get_item(&"potion"))
	scene._rows[actor].tapped.emit(scene._rows[actor])
	assert_eq(actor.hp, actor.stats.max_hp, "Tapping the row heals that member.")


# On the maps the monsters walk like everyone else, whatever their size: the
# last line of the frame (the feet) is always at the same height.
func test_monsters_on_the_map_walk_and_stand_on_their_feet() -> void:
	for id: StringName in [&"field_nemo", &"field_blackfrost_crawler", &"field_blackfrost_brute",
			&"field_stormfang_wolf", &"field_stormfang_packwolf"]:
		var sprite := WalkSprite.new()
		add_child_autofree(sprite)
		sprite.use_asset(id)
		assert_eq(sprite.vframes, WalkSprite.ROWS, "%s is a walk sheet" % id)
		assert_eq(sprite.get_rect().end.y, WalkSprite.FEET_BELOW_ORIGIN, "%s feet" % id)
