# BattleBalance: every NUMBER that tunes a battle, in ONE data file.
#
# Rule decided with Andrea (12 Dec 2026): balance values must be easy to
# change in a single place, without touching the code. The real values live
# in data/balance/battle_balance.tres: open it in Godot, change a number in
# the Inspector, save, and the next battle uses it.
#
# What stays OUT of this file: the numbers of a single character, enemy or
# skill (stats, power, guard damage). Those belong to that thing's own data
# file, next to its name and description.
#
# The numbers written below in the code are only the "factory values": they
# are used by the automatic tests (so a change in the .tres never breaks a
# test) and if the .tres file is missing.
class_name BattleBalance
extends Resource

const DEFAULT_PATH := "res://data/balance/battle_balance.tres"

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

@export_group("Defend")
# Damage taken while defending, until the defender's next turn.
@export var defend_damage_multiplier: float = 0.5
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

# The two groups below are read by the next step (PR 19): they are here
# already so that every balance number sits in this one file.
@export_group("Transformation (next step)")
@export var transformation_bar_max: int = 100
@export var transformation_charge_guard_break: int = 30
@export var transformation_charge_staggered_hit: int = 15
@export var transformation_charge_personal_trait: int = 10
@export var transformation_charge_attack: int = 5
# How many turns the form lasts at shrine level 1.
@export var transformation_base_turns: int = 3

@export_group("Squad bar (next step)")
@export var squad_bar_max: int = 100
@export var squad_charge_heal_ally: int = 15
@export var squad_charge_support: int = 15
@export var squad_charge_defend: int = 5
@export var squad_charge_swap: int = 10
@export var squad_charge_pair_technique: int = 20
@export var squad_charge_attack: int = 0

# The balance in use. Loaded from DEFAULT_PATH the first time it is asked
# for; tests swap it with use().
static var _current: BattleBalance


static func current() -> BattleBalance:
	if _current == null:
		_current = load(DEFAULT_PATH) as BattleBalance
		if _current == null:
			push_error("BattleBalance: %s is missing, using the factory values." % DEFAULT_PATH)
			_current = BattleBalance.new()
	return _current


# Tests call this to play with known numbers. null = read the file again.
static func use(balance: BattleBalance) -> void:
	_current = balance


func combo_cost(skill: SkillData) -> int:
	return combo_costs.get(skill.id, 0) if skill != null else 0


func combo_gain(skill: SkillData) -> int:
	return combo_points_gained.get(skill.id, 0) if skill != null else 0
