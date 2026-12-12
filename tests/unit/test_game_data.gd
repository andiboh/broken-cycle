# Checks the real game data in res://data/.
# These tests catch broken data (missing ids, untranslated names,
# impossible stats) before anyone starts the game.
extends GutTest

var db: GameDatabase


func before_all() -> void:
	db = GameDatabase.load_from()


func test_demo_party_exists() -> void:
	for id in [&"nemo", &"bram", &"lin"]:
		assert_not_null(db.get_character(id), "Missing character: %s" % id)


func test_party_elements() -> void:
	assert_eq(db.get_character(&"nemo").element, Element.Type.PRIMORDIAL)
	assert_eq(db.get_character(&"bram").element, Element.Type.EARTH)
	assert_eq(db.get_character(&"lin").element, Element.Type.WIND)


func test_unknown_id_returns_null() -> void:
	assert_null(db.get_character(&"nobody"))


func test_every_character_is_valid() -> void:
	for character in db.characters.values():
		assert_not_null(character.base_stats, "%s has no stats." % character.id)
		_assert_stats_are_valid(character.base_stats, character.id)
		assert_gt(character.skills.size(), 0, "%s has no skills." % character.id)


func test_every_enemy_is_valid() -> void:
	assert_gt(db.enemies.size(), 0, "There should be at least one enemy.")
	for enemy in db.enemies.values():
		assert_not_null(enemy.stats, "%s has no stats." % enemy.id)
		_assert_stats_are_valid(enemy.stats, enemy.id)
		assert_gt(enemy.max_guard, 0, "%s needs a guard bar." % enemy.id)


func test_every_skill_used_is_in_the_database() -> void:
	# A character or enemy must not use a skill file outside data/skills/.
	for owner in db.characters.values() + db.enemies.values():
		for skill in owner.skills:
			assert_eq(db.get_skill(skill.id), skill, "%s uses an unknown skill." % owner.id)


func test_every_character_grows() -> void:
	for character in db.characters.values():
		assert_not_null(character.growth, "%s has no growth per level." % character.id)
		assert_not_null(character.skill_tree, "%s has no skill tree." % character.id)


func test_lin_matches_the_approved_example() -> void:
	# Approved with Andrea on 11 Dec 2026.
	var lin := db.get_character(&"lin")
	var base := lin.base_stats
	assert_eq([base.max_hp, base.attack, base.defense, base.magic, base.resistance, base.speed],
		[80, 12, 7, 9, 8, 14])
	var g := lin.growth
	assert_eq([g.max_hp, g.attack, g.defense, g.magic, g.resistance, g.speed],
		[9.0, 1.6, 0.9, 1.2, 1.0, 0.3])
	var combo_costs: Array[int] = []
	for node in lin.skill_tree.nodes_in_branch(SkillTreeNode.Branch.COMBO):
		combo_costs.append(node.cost)
	assert_eq(combo_costs, [1, 2, 2, 3, 3, 5] as Array[int])


func test_every_skill_tree_is_valid() -> void:
	var stat_names := [&"max_hp", &"attack", &"defense", &"magic", &"resistance", &"speed"]
	for character in db.characters.values():
		var tree: SkillTree = character.skill_tree
		var seen: Array[StringName] = []
		for node in tree.nodes:
			var where := "%s / %s" % [character.id, node.id]
			assert_false(seen.has(node.id), "Duplicate node id: %s" % where)
			seen.append(node.id)
			assert_true(node.cost in [1, 2, 3, 5], "%s: cost must be 1, 2, 3 or 5." % where)
			if node.stat != &"":
				assert_true(node.stat in stat_names, "%s: unknown stat '%s'." % [where, node.stat])
			if node.unlocks_skill != null:
				assert_eq(db.get_skill(node.unlocks_skill.id), node.unlocks_skill, "%s: skill not in data/skills/." % where)
			if node.requires != &"":
				var previous := tree.find_node(node.requires)
				assert_not_null(previous, "%s needs a node that does not exist." % where)
				if previous != null:
					assert_eq(previous.branch, node.branch, "%s: the previous node is in another branch." % where)
					assert_true(previous.cost <= node.cost, "%s: deeper nodes must not cost less." % where)
		for branch in SkillTreeNode.Branch.values():
			assert_false(tree.nodes_in_branch(branch).is_empty(), "%s has an empty branch." % character.id)


func test_every_visible_name_is_translated() -> void:
	var keys: Array[String] = []
	for character in db.characters.values():
		for node in character.skill_tree.nodes:
			keys.append(node.name_key)
			keys.append(node.description_key)
	for entry in db.characters.values() + db.enemies.values() + db.skills.values():
		keys.append(entry.name_key)
	for skill in db.skills.values():
		keys.append(skill.description_key)
	for character in db.characters.values():
		for sequence in character.combo_sequences:
			keys.append(sequence.name_key)
			keys.append(sequence.description_key)
	for element in Element.Type.keys():
		keys.append("ELEMENT_" + element)
	for locale in ["en", "it"]:
		TranslationServer.set_locale(locale)
		for key in keys:
			assert_ne(tr(key), key, "Key '%s' has no '%s' text in text.csv." % [key, locale])


func test_every_item_is_valid_and_translated() -> void:
	assert_gt(db.items.size(), 0, "There should be at least one item.")
	for locale in ["en", "it"]:
		TranslationServer.set_locale(locale)
		for item in db.items.values():
			assert_ne(tr(item.name_key), item.name_key, "%s has no '%s' name." % [item.id, locale])
			assert_ne(tr(item.description_key), item.description_key, "%s has no '%s' description." % [item.id, locale])
	for item in db.items.values():
		assert_true(item.price >= 0, "%s has a negative price." % item.id)
		if item is ConsumableData:
			assert_eq(item.category, ItemData.Category.CONSUMABLE, "%s: wrong category." % item.id)
		if item is EquipmentData:
			assert_eq(item.category, ItemData.Category.EQUIPMENT, "%s: wrong category." % item.id)


func test_equipment_effects_follow_the_rarity() -> void:
	# Decided with Andrea (11 Dec 2026): common 0 effects, uncommon 1,
	# rare 2, epic 2, legendary 1 unique effect.
	var expected := {
		EquipmentData.Rarity.COMMON: 0,
		EquipmentData.Rarity.UNCOMMON: 1,
		EquipmentData.Rarity.RARE: 2,
		EquipmentData.Rarity.EPIC: 2,
		EquipmentData.Rarity.LEGENDARY: 1,
	}
	for item in db.items.values():
		if not item is EquipmentData:
			continue
		assert_eq(item.effects.size(), expected[item.rarity], "%s: wrong number of effects." % item.id)
		for effect in item.effects:
			assert_ne(tr(effect.description_key), effect.description_key, "%s: effect without text." % item.id)
			if effect.kind == EquipmentEffect.Kind.STAT_PERCENT:
				assert_true(effect.stat in EquipmentData.STAT_NAMES, "%s: unknown stat '%s'." % [item.id, effect.stat])


func test_enemies_give_scales() -> void:
	for enemy in db.enemies.values():
		assert_true(enemy.scales >= 0, "%s gives negative Scales." % enemy.id)


func _assert_stats_are_valid(stats: Stats, owner_id: StringName) -> void:
	for value in [stats.max_hp, stats.attack, stats.defense, stats.magic, stats.resistance, stats.speed]:
		assert_gt(value, 0, "%s has a stat that is not positive." % owner_id)


func test_lin_has_her_wind_form() -> void:
	var lin: CharacterData = load("res://data/characters/lin.tres")
	assert_not_null(lin.transformation)
	assert_eq(lin.personal_trait, CharacterData.PersonalTrait.FIRST_STRIKE)
	var level := lin.transformation.level_for(1)
	assert_not_null(level)
	assert_eq(level.skills[0].category, SkillData.Category.BASIC_ATTACK, "The form keeps a plain Attack.")


func test_the_demo_has_a_squad_attack_for_any_trio() -> void:
	var db := GameDatabase.load_from()
	assert_true(db.team_attacks.has(&"unity_strike"))
	assert_true(db.team_attacks[&"unity_strike"].fits([&"nemo", &"bram", &"lin"] as Array[StringName]))
