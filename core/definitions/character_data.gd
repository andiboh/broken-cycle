# The starting definition of a party member (Nemo, Bram, Lin...).
# This is the "character sheet" written by the designer. The live state
# during a battle (current HP, buffs) is kept elsewhere, by the battle logic.
class_name CharacterData
extends Resource

@export var id: StringName = &""
@export var name_key: String = ""
# Some names are a story event: Nemo is "???" until Bram names him in
# Brenna. While `name_revealed_flag` is not set, `hidden_name_key` is
# shown instead of `name_key`. Both empty = the name is always known.
@export var hidden_name_key: String = ""
@export var name_revealed_flag: StringName = &""
@export var element: Element.Type = Element.Type.NONE
# Stats at level 1.
@export var base_stats: Stats
# Innate skills: known from level 1, outside the skill tree, so they cost
# no points (decided with Andrea, 17 Dec 2026: one signature technique
# each, e.g. Nemo's Primordial Spark, Lin's Double Strike, Bram's Stone
# Shield). The tree adds the others.
@export var skills: Array[SkillData] = []
# Stats gained at every level up (see Progression.stats_at_level).
@export var growth: StatGrowth
# Null = this character has no tree (yet).
@export var skill_tree: SkillTree
# Secret combos this character can pull off (see ComboSequence).
@export var combo_sequences: Array[ComboSequence] = []

# The personal trait that ALSO charges the transformation bar, on top of
# the "soul openings" everyone shares (decided with Andrea, 12 Dec 2026):
#   NONE         no personal trait (yet)
#   FIRST_STRIKE Lin: she hits an enemy before it could act again
#   GUARDIAN     Bram: he defends (later also: he protects an ally)
enum PersonalTrait { NONE, FIRST_STRIKE, GUARDIAN }
@export var personal_trait: PersonalTrait = PersonalTrait.NONE
# The dragon form (Dragoon-style). Null = this character has no form.
# Having one is not enough: the story unlocks it (shrine level 1 or more).
@export var transformation: TransformationData

# Special effects active right now, from the skill tree (for example
# &"better_defend"). NOT written in the data file: Progression.current_character
# fills it in from the nodes the member has unlocked.
var passive_effects: Array[StringName] = []
# Filled in the same way from the playthrough, before a battle:
# trials passed in the shrine (0 = the form is still locked), the
# transformation bar kept from the last battle, and the fragments found.
var shrine_level: int = 0
var transformation_charge: int = 0
var transformation_fragments: int = 0


# The localization key of the name to show at this point of the story.
func name_key_for(state: GameState) -> String:
	if hidden_name_key != "" and name_revealed_flag != &"" \
			and (state == null or not state.has_flag(name_revealed_flag)):
		return hidden_name_key
	return name_key
