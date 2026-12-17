# Bram's Stone Shield (SkillData.Effect.PARTY_SHIELD): the whole party
# takes less damage until the shield owner's next turn. Weaker than
# Defend, no healing, and it stacks with Defend.
extends GutTest

const H := preload("res://tests/unit/battle/battle_test_helpers.gd")

var battle: Battle
var bram: Combatant
var lin: Combatant
var foe: Combatant
var shield: SkillData


func before_each() -> void:
	GameBalance.use(GameBalance.new())
	shield = H.named_skill(&"stone_shield", 0)
	shield.target = SkillData.Target.ALL_ALLIES
	shield.category = SkillData.Category.SUPPORT
	shield.effect = SkillData.Effect.PARTY_SHIELD
	# Turn order: Bram (speed 30), the foe (25), Lin (20), then Bram again.
	var bram_data := H.hero(&"bram", 500, 10, 30)
	bram_data.skills = [H.skill(), shield]
	var lin_data := H.hero(&"lin", 1000, 10, 20)
	# The foe always hits the member with the most HP: Lin. Plain damage 40.
	var foe_data := H.foe(&"foe", 10000, 30, 25)
	battle = Battle.new(H.setup([bram_data, lin_data] as Array[CharacterData], [foe_data] as Array[EnemyData]))
	battle.start()
	bram = battle.find(&"bram")
	lin = battle.find(&"lin")
	foe = battle.find(&"foe_1")


func after_all() -> void:
	GameBalance.use(null)


func test_the_shield_covers_every_ally() -> void:
	watch_signals(battle)
	battle.use_skill(shield, null)
	assert_eq(bram.shielded_by, &"bram")
	assert_eq(lin.shielded_by, &"bram")
	assert_false(foe.is_shielded(), "Enemies are never covered.")
	assert_signal_emitted(battle, "shield_raised")


func test_shielded_allies_take_less_damage() -> void:
	battle.use_skill(shield, null)
	battle.run_enemy_turn()
	# 40 x 0.67 = 26.8, rounded to 27.
	assert_eq(lin.hp, 1000 - 27)


func test_the_shield_heals_nothing_and_costs_no_combo_points() -> void:
	bram.hp = 400
	battle.use_skill(shield, null)
	assert_eq(bram.hp, 400)
	assert_eq(bram.combo_points, 0)


func test_the_shield_charges_the_squad_bar_like_support() -> void:
	battle.use_skill(shield, null)
	assert_eq(battle.squad_bar, GameBalance.current().squad_charge_support)


func test_the_shield_ends_on_the_owner_next_turn() -> void:
	battle.use_skill(shield, null)
	watch_signals(battle)
	battle.run_enemy_turn()
	assert_eq(lin.shielded_by, &"bram", "Still up on the others' turns.")
	battle.use_skill(lin.skills[0], foe)
	# The foe acted, Lin acted: now it is Bram's turn again.
	assert_eq(battle.current_actor(), bram)
	assert_false(lin.is_shielded())
	assert_false(bram.is_shielded())
	assert_signal_emitted_with_parameters(battle, "shield_ended", [bram])


func test_the_shield_stacks_with_defend() -> void:
	lin.is_defending = true
	lin.shielded_by = &"bram"
	var hit := H.skill()
	# 40 x 0.5 x 0.67 = 13.4, rounded to 13.
	assert_eq(BattleRules.damage(foe, hit, lin), 13)


func test_a_knocked_out_owner_drops_the_shield() -> void:
	battle.use_skill(shield, null)
	# Knock Bram out through the same path a real enemy hit takes.
	battle._hit(foe, H.skill(5000), bram)
	assert_false(bram.is_alive())
	assert_false(lin.is_shielded())


func test_the_real_stone_shield_data() -> void:
	var db := GameDatabase.load_from()
	var stone := db.get_skill(&"bram_stone_shield")
	assert_eq(stone.effect, SkillData.Effect.PARTY_SHIELD)
	assert_eq(stone.target, SkillData.Target.ALL_ALLIES)
	assert_eq(stone.category, SkillData.Category.SUPPORT)
	assert_eq(BattleRules.combo_cost(stone), 0, "It costs no combo points.")


func test_every_hero_starts_with_an_innate_technique() -> void:
	var db := GameDatabase.load_from()
	assert_true(db.get_character(&"nemo").skills.has(db.get_skill(&"nemo_primordial_spark")))
	assert_true(db.get_character(&"lin").skills.has(db.get_skill(&"lin_double_strike")))
	assert_true(db.get_character(&"bram").skills.has(db.get_skill(&"bram_stone_shield")))
