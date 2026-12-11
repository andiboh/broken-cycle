# One fighter during one battle: a party member or an enemy.
#
# CharacterData / EnemyData are the fixed "character sheets". A Combatant is
# the live copy used in battle: its HP goes down, its guard breaks. When the
# battle ends, the sheets are untouched.
class_name Combatant
extends RefCounted

enum Team { PARTY, ENEMY }

# Unique inside the battle. Two beasts of the same type get
# "corrupted_beast_1" and "corrupted_beast_2".
var id: StringName
# The data id this fighter was made from ("bram", "corrupted_beast").
var data_id: StringName
var name_key: String
var team: Team
var element: Element.Type
var stats: Stats
var skills: Array[SkillData] = []

var hp: int
# Party members have no guard bar: max_guard stays 0.
var max_guard: int = 0
var guard: int = 0
var is_staggered: bool = false
# Story protection: in a scripted defeat, survivors and enemies never drop below 1 HP.
var cannot_fall: bool = false

# Defend: true from the Defend command until this fighter's next turn.
var is_defending: bool = false
# Combo points (party only): 0 at the start of every battle.
var combo_points: int = 0
# Ids of the skills used on this fighter's last turns, oldest first. A
# turn spent on something else (Defend, an item) empties it: secret
# combos need CONSECUTIVE turns.
var recent_skills: Array[StringName] = []
# Secret combos this fighter knows (from the character data).
var combo_sequences: Array[ComboSequence] = []
# Skill tree effects, for example &"better_defend".
var passive_effects: Array[StringName] = []


func _init(p_team: Team, p_id: StringName, p_data_id: StringName, p_name_key: String,
		p_element: Element.Type, p_stats: Stats, p_skills: Array[SkillData]) -> void:
	team = p_team
	id = p_id
	data_id = p_data_id
	name_key = p_name_key
	element = p_element
	# A copy, so damage or buffs in battle never change the data file.
	stats = p_stats.duplicate()
	skills = p_skills.duplicate()
	hp = stats.max_hp


static func from_character(data: CharacterData) -> Combatant:
	var c := Combatant.new(Team.PARTY, data.id, data.id, data.name_key,
		data.element, data.base_stats, data.skills)
	c.combo_sequences = data.combo_sequences.duplicate()
	c.passive_effects = data.passive_effects.duplicate()
	return c


static func from_enemy(data: EnemyData, instance_id: StringName) -> Combatant:
	var c := Combatant.new(Team.ENEMY, instance_id, data.id, data.name_key,
		data.element, data.stats, data.skills)
	c.max_guard = data.max_guard
	c.guard = data.max_guard
	return c


func is_alive() -> bool:
	return hp > 0


func has_guard() -> bool:
	return max_guard > 0
