# GameBalance: every GENERAL rule number of the game, in ONE data file.
#
# Rule decided with Andrea (12 Dec 2026): balance values must be easy to
# change in a single place, without touching the code. The real values live
# in data/balance/game_balance.tres: open it in Godot, change a number in
# the Inspector, save, and the game uses it.
#
# It started as the battle balance (PR 18); since PR 19 it also holds the
# rules of growth (levels, experience) and of the economy (bag, shops,
# equipment rarity), so its name became GameBalance.
#
# What stays OUT of this file: the numbers of a single character, enemy,
# skill or item (Lin's stats, a beast's HP, a sword's attack). Those belong
# to that thing's own data file, next to its name and description.
#
# The numbers written below in the code are only the "factory values": they
# are used by the automatic tests (so a change in the .tres never breaks a
# test) and if the .tres file is missing.
class_name GameBalance
extends Resource

const DEFAULT_PATH := "res://data/balance/game_balance.tres"

@export_group("Turn timeline")
# A fighter waits timeline_scale / speed ticks between two turns.
# Speed 10 -> 100 ticks, speed 20 -> 50 ticks: twice as many turns.
@export var timeline_scale: int = 1000

@export_group("Damage")
# No hit ever does less than this.
@export var minimum_damage: int = 1
# Extra damage on a STAGGERED enemy (its guard is broken).
@export var staggered_damage_multiplier: float = 1.5

@export_group("Elements")
# Hitting the element a target is weak to (Water on Fire):
# more damage AND the guard breaks faster.
@export var weakness_damage_multiplier: float = 1.5
@export var weakness_guard_multiplier: float = 2.0
# Hitting the element a target resists (Fire on Water).
@export var resistance_damage_multiplier: float = 0.5
# Enemies with ARMOUR (extra resisted elements, see EnemyData) also lose
# less guard to those hits. Rounded DOWN, so a weak hit (guard damage 1)
# breaks no guard at all: the player sees at once that another attack is
# needed. Normal elemental resistances keep the normal guard damage.
@export var armour_guard_multiplier: float = 0.5

@export_group("Defend")
# Damage taken while defending, until the defender's next turn.
@export var defend_damage_multiplier: float = 0.5
# Damage taken under a party shield (Bram's Stone Shield), until the
# shield owner's next turn. Weaker than Defend because it covers everyone
# and does not heal (decided with Andrea, 17 Dec 2026: "about a third less").
# It stacks with Defend.
@export var party_shield_damage_multiplier: float = 0.67
# HP healed when defending, in % of max HP.
@export var defend_heal_percent: int = 10
# The same with the Soul node "Steady Guard" (Bram, placeholder).
@export var defend_heal_percent_improved: int = 15

@export_group("Combo")
# Combo points (CP) each party member can hold. They start at 0 in every
# battle.
@export var max_combo_points: int = 5
# Skill id -> CP gained when it is used (the basic attack gives +1).
@export var combo_points_gained: Dictionary[StringName, int] = {&"basic_attack": 1}
# Skill id -> CP a technique costs. A skill missing here costs nothing.
@export var combo_costs: Dictionary[StringName, int] = {}
# Damage of the last hit of a secret sequence (the "finisher").
@export var secret_finisher_damage_multiplier: float = 2.0

@export_group("Transformation")
# The transformation bar of each member goes from 0 to this. It is KEPT
# between battles (saved in the playthrough).
@export var transformation_bar_max: int = 100
# The "soul openings": breaking an enemy's guard, then hitting it while
# it is STAGGERED.
@export var transformation_charge_guard_break: int = 30
@export var transformation_charge_staggered_hit: int = 15
# The personal trait (Lin: hits before the enemy acts again; Bram: defends).
@export var transformation_charge_personal_trait: int = 10
# The plain Attack command.
@export var transformation_charge_attack: int = 5
# How many of the member's own turns the form lasts at shrine level 1
# (the turn of the transformation counts as the first).
@export var transformation_base_turns: int = 3
# Turns added by each step of the fragment ladder (see FragmentRules):
# the first fragment only unlocks the form, then steps 1..5. Step 3 is the
# first skin and gives no turn (decided with Andrea, 19 Dec 2026).
@export var fragment_step_extra_turns: Array[int] = [1, 1, 0, 1, 1]

@export_group("Squad bar")
# ONE bar for the whole squad, from 0 to this. Empty at the start of
# every battle.
@export var squad_bar_max: int = 100
# A potion (or a healing skill) on an ally.
@export var squad_charge_heal_ally: int = 15
# A support skill (buffs, help).
@export var squad_charge_support: int = 15
@export var squad_charge_defend: int = 5
@export var squad_charge_swap: int = 10
@export var squad_charge_pair_technique: int = 20
# Attacks (basic and techniques): 0 on purpose, the bar rewards teamwork.
@export var squad_charge_attack: int = 0

@export_group("Levels and experience")
# Highest level a member can reach.
@export var max_level: int = 70
# After a won battle: share of the enemies' experience for who fought
# (knocked out members too) and for the bench.
@export var fighter_experience_share: float = 1.0
@export var bench_experience_share: float = 0.75
# The experience curve is two straight lines (decided with Andrea, 11 Dec):
#   experience of a typical battle at `level`:
#       battle_experience_first_level + battle_experience_increase x (level - 1)
#   battles needed for one level:
#       battles_first_level + battles_increase x (level - 1)
# Experience to the next level = battles x experience per battle.
@export var battle_experience_first_level: int = 10
@export var battle_experience_increase: int = 5
@export var battles_first_level: float = 3.0
@export var battles_increase: float = 0.2
# A boss gives the experience of about this many battles of its area
# (decided with Andrea, 11 Dec). A design helper: see
# Progression.boss_experience_for_level.
@export var boss_experience_battles: float = 3.0

@export_group("Bag and shops")
# At most this many of each item in the bag.
@export var max_stack: int = 99
# Selling gives the price divided by this (2 = half price), rounded down.
@export var sell_price_divisor: int = 2

@export_group("Equipment rarity")
# How many special effects a piece of equipment has, by rarity
# (decided with Andrea, 11 Dec): common none, uncommon 1 small, rare 2,
# epic 2 better ones, legendary 1 unique effect. A test checks every
# equipment file against this.
@export var rarity_effect_count: Dictionary[EquipmentData.Rarity, int] = {
	EquipmentData.Rarity.COMMON: 0,
	EquipmentData.Rarity.UNCOMMON: 1,
	EquipmentData.Rarity.RARE: 2,
	EquipmentData.Rarity.EPIC: 2,
	EquipmentData.Rarity.LEGENDARY: 1,
}

# The balance in use. Loaded from DEFAULT_PATH the first time it is asked
# for; tests swap it with use().
static var _current: GameBalance


static func current() -> GameBalance:
	if _current == null:
		_current = load(DEFAULT_PATH) as GameBalance
		if _current == null:
			push_error("GameBalance: %s is missing, using the factory values." % DEFAULT_PATH)
			_current = GameBalance.new()
	return _current


# Tests call this to play with known numbers. null = read the file again.
static func use(balance: GameBalance) -> void:
	_current = balance


func combo_cost(skill: SkillData) -> int:
	return combo_costs.get(skill.id, 0) if skill != null else 0


func combo_gain(skill: SkillData) -> int:
	return combo_points_gained.get(skill.id, 0) if skill != null else 0
