# Tests for what a won battle pays: Scales, boss items and fragments.
extends GutTest

var state: GameState
var database: GameDatabase
var beast: EnemyData


func before_each() -> void:
	state = GameState.new()
	state.add_member(&"nemo")
	database = GameDatabase.load_from()
	beast = database.get_enemy(&"corrupted_beast")


func _won_battle(setup: BattleSetup) -> Battle:
	var battle := Battle.new(BattleParty.prepare(setup, state, database))
	battle.start()
	for enemy in battle.alive_on_team(Combatant.Team.ENEMY):
		enemy.hp = 0
	battle._check_end()
	return battle


func _encounter(rewards: BattleRewards = null) -> BattleSetup:
	var setup := BattleSetup.new()
	setup.enemies.append(beast)
	setup.enemies.append(beast)
	setup.rewards = rewards
	return setup


func test_every_enemy_gives_scales() -> void:
	var battle := _won_battle(_encounter())
	var loot := BattleParty.award_loot(battle, state, database)
	assert_eq(loot.scales, beast.scales * 2)
	assert_eq(state.inventory.scales, beast.scales * 2)


func test_boss_rewards() -> void:
	var rewards := BattleRewards.new()
	rewards.scales = 500
	rewards.transformation_fragments = 1
	rewards.items.append(database.get_item(&"lin_wind_blade_rare"))
	var battle := _won_battle(_encounter(rewards))
	var loot := BattleParty.award_loot(battle, state, database)
	assert_eq(loot.scales, 500 + beast.scales * 2)
	assert_eq(loot.items, [&"lin_wind_blade_rare"] as Array[StringName])
	assert_eq(state.inventory.count(&"lin_wind_blade_rare"), 1)
	assert_eq(state.transformation_fragments, 1)


func test_a_scripted_defeat_gives_nothing() -> void:
	var rewards := BattleRewards.new()
	rewards.scales = 500
	rewards.transformation_fragments = 1
	var setup := _encounter(rewards)
	setup.is_scripted_defeat = true
	var battle := Battle.new(BattleParty.prepare(setup, state, database))
	battle.start()
	battle._finish(Battle.Result.SCRIPTED_END)
	var loot := BattleParty.award_loot(battle, state, database)
	assert_eq(loot.scales, 0)
	assert_eq(state.inventory.scales, 0)
	assert_eq(state.transformation_fragments, 0)


func test_used_items_leave_the_real_bag_only_at_the_end() -> void:
	state.inventory.add(&"potion", 3)
	var battle := Battle.new(BattleParty.prepare(_encounter(), state, database))
	battle.inventory = state.inventory.copy()
	battle.start()
	var potion: ConsumableData = database.get_item(&"potion")
	battle.use_item(potion, battle.find(&"nemo"))
	assert_eq(state.inventory.count(&"potion"), 3, "A lost battle would cost nothing.")
	BattleParty.store_used_items(battle, state)
	assert_eq(state.inventory.count(&"potion"), 2)
