# Tests for wearing equipment and what it adds to the stats.
extends GutTest

var db: GameDatabase
var state: GameState
var blade_common: EquipmentData
var blade_rare: EquipmentData


func before_each() -> void:
	db = GameDatabase.load_from()
	state = GameState.new()
	state.add_member(&"lin")
	state.add_member(&"bram")
	blade_common = db.get_item(&"lin_wind_blade_common")
	blade_rare = db.get_item(&"lin_wind_blade_rare")


func test_equip_moves_the_item_out_of_the_bag() -> void:
	state.inventory.add(blade_common.id)
	assert_true(EquipmentRules.equip(state, &"lin", blade_common))
	assert_eq(state.inventory.count(blade_common.id), 0)
	assert_eq(state.find_member(&"lin").equipment[EquipmentData.Slot.WEAPON], blade_common.id)


func test_equipping_over_an_item_puts_the_old_one_back() -> void:
	state.inventory.add(blade_common.id)
	state.inventory.add(blade_rare.id)
	EquipmentRules.equip(state, &"lin", blade_common)
	EquipmentRules.equip(state, &"lin", blade_rare)
	assert_eq(state.inventory.count(blade_common.id), 1)
	assert_eq(state.find_member(&"lin").equipment[EquipmentData.Slot.WEAPON], blade_rare.id)


func test_cannot_equip_what_is_not_allowed() -> void:
	assert_eq(EquipmentRules.check(state, &"lin", blade_common), EquipmentRules.Check.NOT_IN_BAG)
	state.inventory.add(blade_common.id)
	assert_eq(EquipmentRules.check(state, &"bram", blade_common), EquipmentRules.Check.WRONG_CHARACTER)
	assert_eq(EquipmentRules.check(state, &"nobody", blade_common), EquipmentRules.Check.UNKNOWN_MEMBER)
	state.inventory.add(&"potion")
	assert_eq(EquipmentRules.check(state, &"lin", db.get_item(&"potion")), EquipmentRules.Check.NOT_EQUIPMENT)
	assert_false(EquipmentRules.equip(state, &"bram", blade_common))
	assert_eq(state.inventory.count(blade_common.id), 1, "Nothing changed.")


func test_unequip_puts_it_back() -> void:
	state.inventory.add(blade_common.id)
	EquipmentRules.equip(state, &"lin", blade_common)
	assert_true(EquipmentRules.unequip(state, &"lin", EquipmentData.Slot.WEAPON))
	assert_eq(state.inventory.count(blade_common.id), 1)
	assert_false(state.find_member(&"lin").equipment.has(EquipmentData.Slot.WEAPON))
	assert_false(EquipmentRules.unequip(state, &"lin", EquipmentData.Slot.WEAPON), "Nothing to take off.")


func test_unequip_never_loses_an_item() -> void:
	state.inventory.add(blade_common.id)
	EquipmentRules.equip(state, &"lin", blade_common)
	state.inventory.add(blade_common.id, 99)
	assert_false(EquipmentRules.unequip(state, &"lin", EquipmentData.Slot.WEAPON), "The bag already holds 99.")
	assert_eq(state.find_member(&"lin").equipment[EquipmentData.Slot.WEAPON], blade_common.id)


func test_approved_example_lin_at_level_10() -> void:
	# Approved with Andrea (11 Dec 2026): Lin at level 10 has Attack 26;
	# the weapon gives +10, +11, +12, +13, +15 by rarity.
	var lin := state.find_member(&"lin")
	lin.level = 10
	var data := db.get_character(&"lin")
	assert_eq(Progression.current_character(data, lin, db).base_stats.attack, 26)
	var expected := {&"common": 10, &"uncommon": 11, &"rare": 12, &"epic": 13, &"legendary": 15}
	for rarity_name in expected:
		var blade: EquipmentData = db.get_item(StringName("lin_wind_blade_%s" % rarity_name))
		assert_eq(blade.attack, expected[rarity_name], "Wind Blade %s" % rarity_name)


func test_equipment_adds_to_the_stats() -> void:
	var lin := state.find_member(&"lin")
	lin.level = 10
	var data := db.get_character(&"lin")
	state.inventory.add(blade_common.id)
	EquipmentRules.equip(state, &"lin", blade_common)
	var sheet := Progression.current_character(data, lin, db)
	assert_eq(sheet.base_stats.attack, 36, "26 + 10")


func test_percent_effects_come_last() -> void:
	# Rare: +12 attack, then +3% attack and +5% max HP on the total.
	var lin := state.find_member(&"lin")
	lin.level = 10
	var data := db.get_character(&"lin")
	var plain := Progression.current_character(data, lin, db).base_stats
	state.inventory.add(blade_rare.id)
	EquipmentRules.equip(state, &"lin", blade_rare)
	var sheet := Progression.current_character(data, lin, db).base_stats
	assert_eq(sheet.attack, (plain.attack + 12) * 103 / 100)
	assert_eq(sheet.max_hp, plain.max_hp * 105 / 100)


func test_without_a_database_equipment_is_ignored() -> void:
	var lin := state.find_member(&"lin")
	state.inventory.add(blade_common.id)
	EquipmentRules.equip(state, &"lin", blade_common)
	var data := db.get_character(&"lin")
	assert_eq(Progression.current_character(data, lin).base_stats.attack, data.base_stats.attack)


func test_tag_effects_can_be_checked() -> void:
	var legendary: EquipmentData = db.get_item(&"lin_wind_blade_legendary")
	state.inventory.add(legendary.id)
	EquipmentRules.equip(state, &"lin", legendary)
	var lin := state.find_member(&"lin")
	assert_true(EquipmentRules.has_effect(lin, &"placeholder_legendary", db))
	assert_false(EquipmentRules.has_effect(lin, &"something_else", db))


func test_worn_equipment_survives_a_save() -> void:
	state.inventory.add(blade_rare.id)
	EquipmentRules.equip(state, &"lin", blade_rare)
	var data: Dictionary = JSON.parse_string(JSON.stringify(state.to_dict()))
	var loaded := GameState.from_dict(data)
	assert_eq(loaded.find_member(&"lin").equipment, {EquipmentData.Slot.WEAPON: blade_rare.id})
	assert_eq(loaded.inventory.count(blade_rare.id), 0)


# --- Passive effects from equipment (the Stormfang Charm, the tunnel's boss) -

func test_a_tag_effect_of_the_equipment_reaches_the_battle_sheet() -> void:
	var charm: EquipmentData = db.get_item(&"stormfang_charm_rare")
	var sheet := Progression.current_character(db.get_character(&"bram"), state.find_member(&"bram"), db)
	assert_false(sheet.passive_effects.has(BattleRules.EFFECT_BETTER_DEFEND))
	state.inventory.add(charm.id)
	assert_true(EquipmentRules.equip(state, &"bram", charm))
	sheet = Progression.current_character(db.get_character(&"bram"), state.find_member(&"bram"), db)
	assert_true(sheet.passive_effects.has(BattleRules.EFFECT_BETTER_DEFEND), "Defend heals more.")


func test_the_same_effect_from_the_tree_and_the_equipment_counts_once() -> void:
	var worn: Array[EquipmentData] = [db.get_item(&"stormfang_charm_rare"), db.get_item(&"stormfang_charm_rare")]
	assert_eq(EquipmentRules.tag_effects(worn), [&"better_defend"] as Array[StringName])


func test_the_stormfang_charm_is_a_rare_accessory_for_bram() -> void:
	var charm: EquipmentData = db.get_item(&"stormfang_charm_rare")
	assert_eq(charm.slot, EquipmentData.Slot.ACCESSORY)
	assert_eq(charm.rarity, EquipmentData.Rarity.RARE)
	assert_eq(charm.allowed_characters, [&"bram"] as Array[StringName])
