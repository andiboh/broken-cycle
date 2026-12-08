# The starting definition of a party member (Nemo, Bram, Lin...).
# This is the "character sheet" written by the designer. The live state
# during a battle (current HP, buffs) is kept elsewhere, by the battle logic.
class_name CharacterData
extends Resource

@export var id: StringName = &""
@export var name_key: String = ""
@export var element: Element.Type = Element.Type.NONE
@export var base_stats: Stats
@export var skills: Array[SkillData] = []
