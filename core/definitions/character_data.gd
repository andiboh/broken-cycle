# The starting definition of a party member (Nemo, Bram, Lin...).
# This is the "character sheet" written by the designer. The live state
# during a battle (current HP, buffs) is kept elsewhere, by the battle logic.
class_name CharacterData
extends Resource

@export var id: StringName = &""
@export var name_key: String = ""
@export var element: Element.Type = Element.Type.NONE
# Stats at level 1.
@export var base_stats: Stats
@export var skills: Array[SkillData] = []
# Stats gained at every level up (see Progression.stats_at_level).
@export var growth: StatGrowth
# Null = this character has no tree (yet).
@export var skill_tree: SkillTree
# Secret combos this character can pull off (see ComboSequence).
@export var combo_sequences: Array[ComboSequence] = []

# Special effects active right now, from the skill tree (for example
# &"better_defend"). NOT written in the data file: Progression.current_character
# fills it in from the nodes the member has unlocked.
var passive_effects: Array[StringName] = []
