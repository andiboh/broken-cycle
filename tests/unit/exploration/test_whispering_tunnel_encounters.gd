# Checks the data of the Whispering Tunnel against what was decided with
# Andrea (19 Dec 2026): three creatures BORN from the Blackfrost (not
# corrupted animals, as the corruption is strong down here), one per
# element the party meets in Chapter I: Earth, Wind and Lightning, the last
# one a foretaste of the boss. Same pace as the open zone.
#
# If a number here is changed on purpose while balancing, change the test
# too: it exists to catch ACCIDENTAL changes.
extends GutTest

const TABLE_PATH := "res://data/encounters/whispering_tunnel.tres"
const CREATURES: Array[StringName] = [&"frost_larva", &"splinter_bat", &"crackling_wisp"]

var table: EncounterTable
var database: GameDatabase


func before_all() -> void:
	table = load(TABLE_PATH)
	database = GameDatabase.load_from()


func test_every_entry_has_a_battle_with_tunnel_creatures() -> void:
	assert_gt(table.entries.size(), 0)
	for entry in table.entries:
		assert_not_null(entry.battle, "Entry without a battle.")
		assert_gt(entry.weight, 0, "A weight of 0 would never be picked.")
		assert_between(entry.battle.enemies.size(), 1, 3, "Groups of 1 to 3 enemies.")
		for enemy in entry.battle.enemies:
			assert_not_null(database.get_enemy(enemy.id), "Enemy not in the database: %s" % enemy.id)
			assert_has(CREATURES, enemy.id, "Only the tunnel's own creatures down here.")


func test_the_three_creatures_have_the_decided_elements() -> void:
	assert_eq(database.get_enemy(&"frost_larva").element, Element.Type.EARTH)
	assert_eq(database.get_enemy(&"splinter_bat").element, Element.Type.WIND)
	assert_eq(database.get_enemy(&"crackling_wisp").element, Element.Type.LIGHTNING)


func test_the_larva_is_slow_and_armoured_and_the_bat_is_fast() -> void:
	var larva := database.get_enemy(&"frost_larva")
	var bat := database.get_enemy(&"splinter_bat")
	var wisp := database.get_enemy(&"crackling_wisp")
	assert_gt(larva.max_guard, bat.max_guard, "The larva's guard is the toughest.")
	assert_gt(larva.stats.defense, bat.stats.defense)
	assert_lt(larva.stats.speed, wisp.stats.speed)
	assert_gt(bat.stats.speed, wisp.stats.speed, "The bat is the fastest.")


func test_every_creature_can_be_met() -> void:
	var met := {}
	for entry in table.entries:
		for enemy in entry.battle.enemies:
			met[enemy.id] = true
	for id in CREATURES:
		assert_true(met.has(id), "%s never shows up" % id)


# Nemo walks 80 pixels a second and a step is 16 pixels: 5 steps a second.
func test_pace_is_one_fight_every_12_to_20_seconds() -> void:
	var steps_per_second := 80.0 / FieldPlayer.STEP_LENGTH
	assert_almost_eq(table.min_steps / steps_per_second, 12.0, 0.5)
	assert_almost_eq(table.max_steps / steps_per_second, 20.0, 0.5)
