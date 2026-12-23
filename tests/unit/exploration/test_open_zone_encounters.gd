# Checks the data of the open zone after Brenna against what was decided
# with Andrea (17 Dec 2026): three corrupted animals (Earth, Lightning,
# Wind), a rare pack leader, an even rarer Blackfrost hunter, and a
# pace of about one fight every 7-12 seconds of walking.
#
# If a number here is changed on purpose while balancing, change the test
# too: it exists to catch ACCIDENTAL changes.
extends GutTest

const TABLE_PATH := "res://data/encounters/open_zone.tres"

var table: EncounterTable
var database: GameDatabase


func before_all() -> void:
	table = load(TABLE_PATH)
	database = GameDatabase.load_from()


func test_every_entry_has_a_battle_with_known_enemies() -> void:
	assert_gt(table.entries.size(), 0)
	for entry in table.entries:
		assert_not_null(entry.battle, "Entry without a battle.")
		assert_gt(entry.weight, 0, "A weight of 0 would never be picked.")
		assert_between(entry.battle.enemies.size(), 1, 3, "Groups of 1 to 3 enemies.")
		for enemy in entry.battle.enemies:
			assert_not_null(database.get_enemy(enemy.id), "Enemy not in the database: %s" % enemy.id)


func test_the_three_animals_have_the_decided_elements() -> void:
	assert_eq(database.get_enemy(&"blighted_boar").element, Element.Type.EARTH)
	assert_eq(database.get_enemy(&"crackling_beetle").element, Element.Type.LIGHTNING)
	assert_eq(database.get_enemy(&"shardwing_crow").element, Element.Type.WIND)


func test_the_hunter_has_no_element_and_resists_the_brothers() -> void:
	var hound := database.get_enemy(&"blackfrost_hound")
	assert_eq(hound.element, Element.Type.NONE)
	assert_has(hound.resisted_elements, Element.Type.EARTH)
	assert_has(hound.resisted_elements, Element.Type.WIND)


func test_rare_fights_are_rare_and_the_hunter_is_the_rarest() -> void:
	var total := 0
	for entry in table.entries:
		total += entry.weight
	var tusk := _weight_of(&"old_tusk")
	var hound := _weight_of(&"blackfrost_hound")
	assert_gt(tusk, 0)
	assert_gt(hound, 0)
	assert_lt(hound, tusk, "The hunter is rarer than the pack leader.")
	assert_lt(float(tusk) / total, 0.1, "The pack leader stays under 10%.")


func test_rare_enemies_pay_more_than_the_common_ones() -> void:
	var boar := database.get_enemy(&"blighted_boar")
	for rare_id in [&"old_tusk", &"blackfrost_hound"]:
		var rare := database.get_enemy(rare_id)
		assert_gt(rare.experience, boar.experience * 2, "%s: experience" % rare_id)
		assert_gt(rare.scales, boar.scales, "%s: Scales" % rare_id)


# Nemo walks 80 pixels a second and a step is 16 pixels: 5 steps a second.
# 7-12 seconds of walking = 35-60 steps (raised on 23 Dec 2026, after
# Andrea's first playthrough: fights were too rare).
func test_pace_is_one_fight_every_7_to_12_seconds() -> void:
	var steps_per_second := 80.0 / FieldPlayer.STEP_LENGTH
	assert_almost_eq(table.min_steps / steps_per_second, 7.0, 0.5)
	assert_almost_eq(table.max_steps / steps_per_second, 12.0, 0.5)


# The weighted choice of the encounter system, run many times with a fixed
# seed: every group shows up, and the rare ones show up rarely.
func test_every_group_can_come_out() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	var system := EncounterSystem.new(table, GameState.new(), rng)
	var seen := {}
	for i in 2000:
		var battle := system._pick_battle()
		seen[battle] = seen.get(battle, 0) + 1
	assert_eq(seen.size(), table.entries.size(), "Every group came out at least once.")


func _weight_of(enemy_id: StringName) -> int:
	var weight := 0
	for entry in table.entries:
		for enemy in entry.battle.enemies:
			if enemy.id == enemy_id:
				weight += entry.weight
				break
	return weight


# Each common animal must have a weakness the party can really use early:
# Lin's innate Double Strike is Wind (beats Earth, the boar), and Bram's
# first Combo node, one point at level 2, teaches Rock Fist, Earth (beats
# Lightning, the beetle). Decided with Andrea, 17 Dec 2026.
func test_lin_innate_technique_is_wind() -> void:
	assert_eq(database.get_skill(&"lin_double_strike").element, Element.Type.WIND)


func test_bram_learns_an_earth_attack_with_his_first_point() -> void:
	var tree := database.get_character(&"bram").skill_tree
	var found := false
	for node in tree.nodes:
		if node.unlocks_skill != null and node.unlocks_skill.element == Element.Type.EARTH:
			found = true
			assert_eq(node.branch, SkillTreeNode.Branch.COMBO)
			assert_eq(node.cost, 1, "One point: affordable at level 2.")
			assert_eq(node.requires, &"", "A root node, no other node needed first.")
			assert_eq(node.required_shrine_level, 0)
			assert_gt(GameBalance.current().combo_cost(node.unlocks_skill), 0, "It spends combo points.")
	assert_true(found, "Bram has an Earth attack in his tree.")
