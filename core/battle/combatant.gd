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
# Extra resisted elements (enemies only, see EnemyData.resisted_elements).
var resisted_elements: Array[Element.Type] = []
var guard: int = 0
var is_staggered: bool = false
# Story protection: in a scripted defeat, survivors and enemies never drop below 1 HP.
var cannot_fall: bool = false

# Defend: true from the Defend command until this fighter's next turn.
var is_defending: bool = false
# Party shield: the id of the ally whose shield covers this fighter, until
# that ally's next turn. Empty = not shielded. An id and not the Combatant
# itself: Bram also shields himself, and an object that points to itself
# is never freed (RefCounted objects are freed only when nobody holds them).
var shielded_by: StringName = &""


func is_shielded() -> bool:
	return shielded_by != &""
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

# --- Transformation (party only) ---
# The personal trait that also charges the bar (CharacterData.PersonalTrait).
var personal_trait: CharacterData.PersonalTrait = CharacterData.PersonalTrait.NONE
# The dragon form and the level the shrine gave it. Null = no form, or
# still locked by the story.
var transformation: TransformationData
var form_level: TransformationLevel
# The bar: 0..GameBalance.transformation_bar_max. It starts with the
# value kept from the last battle.
var transformation_charge: int = 0
# Fragments found (they make the form last longer).
var transformation_fragments: int = 0
var is_transformed: bool = false
# Own turns of form left, the current one included.
var form_turns_left: int = 0
# Stats and skills before the transformation, to go back to them.
var _normal_stats: Stats
var _normal_skills: Array[SkillData] = []

# --- Field and bench (party only) ---
# False while waiting on the bench: a benched member can't be hit and has
# no turns on the timeline.
var in_field: bool = true
# Number of the last battle turn this fighter acted in (-1 = not yet).
# Lin's trait compares these to know if she is "faster" than her target.
var last_turn: int = -1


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
	c.personal_trait = data.personal_trait
	if data.transformation != null:
		c.form_level = data.transformation.level_for(data.shrine_level)
		# Locked by the story: as if there were no form at all.
		if c.form_level != null:
			c.transformation = data.transformation
	c.transformation_charge = data.transformation_charge
	c.transformation_fragments = data.transformation_fragments
	return c


static func from_enemy(data: EnemyData, instance_id: StringName) -> Combatant:
	var c := Combatant.new(Team.ENEMY, instance_id, data.id, data.name_key,
		data.element, data.stats, data.skills)
	c.max_guard = data.max_guard
	c.guard = data.max_guard
	c.resisted_elements = data.resisted_elements.duplicate()
	return c


func is_alive() -> bool:
	return hp > 0


func has_guard() -> bool:
	return max_guard > 0


# True if this member has a dragon form unlocked by the story.
func has_transformation() -> bool:
	return transformation != null and form_level != null


# Takes on the dragon form: stats go up by the form's bonus, the skills
# become the form's skills. HP stay the same number (the max goes up).
func enter_form(turns: int) -> void:
	_normal_stats = stats
	_normal_skills = skills
	stats = stats.duplicate()
	var bonus := form_level.bonus
	if bonus != null:
		stats.max_hp += bonus.max_hp
		stats.attack += bonus.attack
		stats.defense += bonus.defense
		stats.magic += bonus.magic
		stats.resistance += bonus.resistance
		stats.speed += bonus.speed
	if not form_level.skills.is_empty():
		skills = form_level.skills.duplicate()
	is_transformed = true
	form_turns_left = turns


# Back to normal: the old stats and skills. HP can't stay above the normal max.
func leave_form() -> void:
	if not is_transformed:
		return
	stats = _normal_stats
	skills = _normal_skills
	hp = mini(hp, stats.max_hp)
	is_transformed = false
	form_turns_left = 0
