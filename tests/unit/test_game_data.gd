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


func test_every_visible_name_is_translated() -> void:
	var keys: Array[String] = []
	for entry in db.characters.values() + db.enemies.values() + db.skills.values():
		keys.append(entry.name_key)
	for skill in db.skills.values():
		keys.append(skill.description_key)
	for locale in ["en", "it"]:
		TranslationServer.set_locale(locale)
		for key in keys:
			assert_ne(tr(key), key, "Key '%s' has no '%s' text in text.csv." % [key, locale])


func _assert_stats_are_valid(stats: Stats, owner_id: StringName) -> void:
	for value in [stats.max_hp, stats.attack, stats.defense, stats.magic, stats.resistance, stats.speed]:
		assert_gt(value, 0, "%s has a stat that is not positive." % owner_id)
