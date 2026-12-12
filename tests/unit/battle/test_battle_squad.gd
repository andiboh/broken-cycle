# Tests for the squad bar (decided with Andrea, 12 Dec 2026): one bar for
# the squad, empty at the start of every battle; heals +15, support +15,
# Defend +5, swap +10, pair techniques +20, attacks 0. Full: the squad
# attack, which costs only the launcher's turn.
extends GutTest

const H := preload("res://tests/unit/battle/battle_test_helpers.gd")

var battle: Battle


func before_each() -> void:
	GameBalance.use(GameBalance.new())
	var party: Array[CharacterData] = [H.hero(&"nemo", 100, 10, 30), H.hero(&"bram", 100, 10, 25), H.hero(&"lin", 100, 10, 20)]
	var foes: Array[EnemyData] = [H.foe(&"beast", 1000, 1, 5, 3), H.foe(&"beast", 1000, 1, 5, 3)]
	battle = Battle.new(H.setup(party, foes))
	battle.team_attacks = [H.team_attack()]
	battle.start()


func after_all() -> void:
	GameBalance.use(null)


func test_the_bar_starts_empty() -> void:
	assert_eq(battle.squad_bar, 0)


func test_attacks_do_not_charge_it() -> void:
	battle.use_skill(battle.current_actor().skills[0], battle.find(&"beast_1"))
	assert_eq(battle.squad_bar, 0)


func test_defend_charges_five() -> void:
	battle.defend()
	assert_eq(battle.squad_bar, 5)


func test_a_potion_on_an_ally_charges_fifteen() -> void:
	var potion := ConsumableData.new()
	potion.id = &"potion"
	potion.heal_hp = 30
	battle.inventory = Inventory.new()
	battle.inventory.add(&"potion")
	battle.use_item(potion, battle.find(&"lin"))
	assert_eq(battle.squad_bar, 15)


func test_support_and_pair_skills_charge_it() -> void:
	var support := H.named_skill(&"cheer")
	support.category = SkillData.Category.SUPPORT
	support.target = SkillData.Target.SINGLE_ALLY
	var pair := H.named_skill(&"pair")
	pair.category = SkillData.Category.PAIR_TECHNIQUE
	var nemo := battle.current_actor()
	nemo.skills.append(support)
	nemo.skills.append(pair)
	assert_true(battle.use_skill(support, battle.find(&"lin")))
	assert_eq(battle.squad_bar, 15)
	var bram := battle.current_actor()
	bram.skills.append(pair)
	battle.use_skill(pair, battle.find(&"beast_1"))
	assert_eq(battle.squad_bar, 35)


func test_the_bar_stops_at_the_maximum() -> void:
	battle.squad_bar = 98
	battle.defend()
	assert_eq(battle.squad_bar, 100)


func test_squad_attack_needs_a_full_bar() -> void:
	battle.squad_bar = 99
	assert_false(battle.can_team_attack())
	battle.squad_bar = 100
	assert_true(battle.can_team_attack())


func test_squad_attack_needs_an_attack_for_the_trio() -> void:
	battle.squad_bar = 100
	battle.team_attacks = []
	assert_false(battle.can_team_attack())


func test_an_attack_for_this_exact_trio_wins() -> void:
	var generic := H.team_attack()
	var ours := H.team_attack()
	ours.members = [&"lin", &"nemo", &"bram"]
	var others := H.team_attack()
	others.members = [&"nemo", &"bram", &"someone"]
	battle.team_attacks = [generic, others, ours]
	assert_eq(battle.current_team_attack(), ours)


func test_squad_attack_hits_every_enemy_with_everyones_damage() -> void:
	battle.squad_bar = 100
	var nemo := battle.current_actor()
	var beast_1 := battle.find(&"beast_1")
	var beast_2 := battle.find(&"beast_2")
	watch_signals(battle)
	assert_true(battle.team_attack())
	# Each of the 3 deals power 20 + attack 10 = 30: 90 per enemy.
	assert_eq(beast_1.hp, 1000 - 90)
	assert_eq(beast_2.hp, 1000 - 90)
	assert_true(beast_1.is_staggered, "Guard 3 - guard damage 3 = broken.")
	assert_eq(battle.squad_bar, 0)
	assert_signal_emitted(battle, "team_attack_used")
	assert_ne(battle.current_actor(), nemo, "It costs the launcher's turn.")
	assert_eq(battle.current_actor().data_id, &"bram", "Only one turn: Bram is next as usual.")


func test_knocked_out_members_do_not_join_the_squad_attack() -> void:
	battle.squad_bar = 100
	battle.find(&"lin").hp = 0
	battle.team_attack()
	assert_eq(battle.find(&"beast_1").hp, 1000 - 60)


func test_a_new_battle_starts_with_an_empty_bar() -> void:
	battle.squad_bar = 100
	var again := Battle.new(battle.setup)
	assert_eq(again.squad_bar, 0)
