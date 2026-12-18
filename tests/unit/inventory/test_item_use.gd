# Tests for using items outside battle (the pause menu's Items page).
extends GutTest

var db: GameDatabase
var state: GameState
var potion: ConsumableData


func before_each() -> void:
	db = GameDatabase.load_from()
	state = GameState.new()
	state.add_member(&"lin")
	potion = db.get_item(&"potion")
	state.inventory.add(potion.id, 2)


func test_a_potion_heals_and_leaves_the_bag() -> void:
	state.find_member(&"lin").current_hp = 20
	assert_eq(ItemUse.check(state, &"lin", potion, db), ItemUse.Check.OK)
	assert_eq(ItemUse.use(state, &"lin", potion, db), potion.heal_hp)
	assert_eq(state.find_member(&"lin").current_hp, 20 + potion.heal_hp)
	assert_eq(state.inventory.count(potion.id), 1)


func test_healing_stops_at_max_hp_and_means_full() -> void:
	# Lin has 80 max HP at level 1: from 70 a potion heals only 10.
	state.find_member(&"lin").current_hp = 70
	assert_eq(ItemUse.use(state, &"lin", potion, db), 10)
	assert_eq(state.find_member(&"lin").current_hp, -1, "-1 is how the game stores full HP.")


func test_refused_when_hp_is_full() -> void:
	assert_eq(ItemUse.check(state, &"lin", potion, db), ItemUse.Check.HP_FULL)
	assert_eq(ItemUse.use(state, &"lin", potion, db), 0)
	assert_eq(state.inventory.count(potion.id), 2, "Nothing was spent.")


func test_refused_cases() -> void:
	state.find_member(&"lin").current_hp = 10
	assert_eq(ItemUse.check(state, &"nobody", potion, db), ItemUse.Check.UNKNOWN_MEMBER)
	var fang := db.get_item(&"corrupted_fang")
	state.inventory.add(fang.id)
	assert_eq(ItemUse.check(state, &"lin", fang, db), ItemUse.Check.NOT_USABLE)
	state.inventory.remove(potion.id, 2)
	assert_eq(ItemUse.check(state, &"lin", potion, db), ItemUse.Check.NOT_IN_BAG)


func test_current_hp_never_above_max() -> void:
	var lin := state.find_member(&"lin")
	assert_eq(Progression.current_hp(lin, db), 80, "-1 = full = max HP.")
	lin.current_hp = 500
	assert_eq(Progression.current_hp(lin, db), 80)
	assert_eq(Progression.max_hp(lin, db), 80)


# --- Repellent: for the whole party, used from the pause menu -----------------

func test_a_repellent_stops_random_encounters_for_a_while() -> void:
	var repellent: ConsumableData = db.get_item(&"repellent")
	state.inventory.add(repellent.id, 2)
	assert_true(repellent.is_repellent())
	assert_false(repellent.usable_in_battle(), "Never in battle.")
	assert_true(ItemUse.use_repellent(state, repellent))
	assert_eq(state.repel_steps_left, repellent.repel_steps)
	assert_eq(state.inventory.count(repellent.id), 1)


func test_two_repellents_do_not_add_up() -> void:
	var repellent: ConsumableData = db.get_item(&"repellent")
	state.inventory.add(repellent.id, 2)
	state.repel_steps_left = 30
	ItemUse.use_repellent(state, repellent)
	ItemUse.use_repellent(state, repellent)
	assert_eq(state.repel_steps_left, repellent.repel_steps, "The longer protection wins.")


func test_a_potion_is_not_a_repellent() -> void:
	assert_false(ItemUse.use_repellent(state, potion))
	assert_eq(state.inventory.count(potion.id), 2, "Nothing changed.")


func test_no_repellent_in_the_bag_is_refused() -> void:
	assert_false(ItemUse.use_repellent(state, db.get_item(&"repellent")))
	assert_eq(state.repel_steps_left, 0)
