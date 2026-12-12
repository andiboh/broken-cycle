# Progression: levels, experience and the stats a character has right now.
#
# Pure logic with static functions, like BattleRules: no nodes, no
# graphics, easy to test. The rules were decided with Andrea on
# 11 Dec 2026; the NUMBERS are placeholders, to be balanced by playing.
#
#     Progression.add_experience(member, 25)     # -> levels gained
#     Progression.stats_at_level(lin_data, 10)   # -> Stats at level 10
#     Progression.current_character(data, member, db)  # level + gear + tree
class_name Progression
extends RefCounted

const MAX_LEVEL := 70

# Who gets how much experience after a won battle:
# fighters 100% (knocked out ones too), the bench 75%.
const FIGHTER_SHARE := 1.0
const BENCH_SHARE := 0.75

# --- Experience curve (placeholder numbers) -------------------------------
# The curve is built from two simple straight lines:
#
#   1. How much a typical battle gives in an area meant for `level`:
#          BATTLE_XP_FIRST_LEVEL + BATTLE_XP_INCREASE x (level - 1)
#      (10 at level 1: the Corrupted Beast; 350 at level 69).
#   2. How many battles a level should take, growing slowly
#      (decided with Andrea, 11 Dec 2026: "hard but not pointlessly slow"):
#          BATTLES_FIRST_LEVEL + BATTLES_INCREASE x (level - 1)
#      (3 battles at level 1, about 17 at level 69).
#
# Experience to the next level = battles x experience per battle.
# About 34 battles take you to level 10 (the end of the demo), about 690
# to level 70.
const BATTLE_XP_FIRST_LEVEL := 10
const BATTLE_XP_INCREASE := 5
const BATTLES_FIRST_LEVEL := 3.0
const BATTLES_INCREASE := 0.2

# Tiny extra added before rounding down: 1.6 x 5 can come out as
# 7.9999999 in a computer, and we want 8.
const ROUNDING_GUARD := 0.0001


static func experience_to_next_level(level: int) -> int:
	if level >= MAX_LEVEL:
		return 0
	return roundi(battles_for_level(level) * battle_experience_for_level(level))


# Design helper: total experience a typical battle should give in an area
# meant for characters of `level`. Use it to choose enemy experience.
static func battle_experience_for_level(level: int) -> int:
	return BATTLE_XP_FIRST_LEVEL + BATTLE_XP_INCREASE * (level - 1)


# How many typical battles it takes to go from `level` to the next.
static func battles_for_level(level: int) -> float:
	return BATTLES_FIRST_LEVEL + BATTLES_INCREASE * (level - 1)


# Adds experience and levels up as many times as it pays for.
# Returns how many levels were gained (0 if none).
static func add_experience(member: PartyMemberState, amount: int) -> int:
	if member.level >= MAX_LEVEL or amount <= 0:
		return 0
	var levels_gained := 0
	member.experience += amount
	while member.level < MAX_LEVEL and member.experience >= experience_to_next_level(member.level):
		member.experience -= experience_to_next_level(member.level)
		member.level += 1
		levels_gained += 1
	# At the top there is nothing left to collect.
	if member.level >= MAX_LEVEL:
		member.experience = 0
	return levels_gained


# --- Stats ----------------------------------------------------------------

# Linear growth: base + growth x (level - 1), rounded down.
static func stats_at_level(data: CharacterData, level: int) -> Stats:
	var stats: Stats = data.base_stats.duplicate()
	if data.growth == null:
		return stats
	var steps := clampi(level, 1, MAX_LEVEL) - 1
	for stat_name in [&"max_hp", &"attack", &"defense", &"magic", &"resistance", &"speed"]:
		var gained := floori(data.growth.get(stat_name) * steps + ROUNDING_GUARD)
		stats.set(stat_name, stats.get(stat_name) + gained)
	return stats


# The character sheet as it is NOW in this playthrough: stats for the
# member's level, plus equipment and skill tree bonuses; base skills plus
# tree skills. It is a copy: the data file never changes.
#
# The order of the bonuses matters, so it is always the same:
#   1. stats for the level
#   2. flat bonuses of the equipment (Attack +10)
#   3. skill tree: flat bonuses, then percentages
#   4. percentage effects of the equipment (Speed +3%)
# The database is needed to read the worn equipment: without it (tests
# of the skill tree only) equipment is ignored.
static func current_character(data: CharacterData, member: PartyMemberState, database: GameDatabase = null) -> CharacterData:
	var sheet: CharacterData = data.duplicate()
	var level := member.level if member != null else 1
	sheet.base_stats = stats_at_level(data, level)
	sheet.skills = data.skills.duplicate()
	sheet.passive_effects = []
	var worn := EquipmentRules.worn_items(member, database)
	EquipmentRules.apply_flat_bonuses(worn, sheet.base_stats)
	if member != null and data.skill_tree != null:
		SkillTreeRules.apply_bonuses(data.skill_tree, member, sheet.base_stats)
		for skill in SkillTreeRules.unlocked_skills(data.skill_tree, member):
			if not sheet.skills.has(skill):
				sheet.skills.append(skill)
		sheet.passive_effects = SkillTreeRules.unlocked_effects(data.skill_tree, member)
	EquipmentRules.apply_percent_effects(worn, sheet.base_stats)
	return sheet


# --- HP outside battle -------------------------------------------------------

# Max HP of a member right now (level, equipment and skill tree included).
static func max_hp(member: PartyMemberState, database: GameDatabase) -> int:
	if member == null or database == null:
		return 0
	var data := database.get_character(member.id)
	if data == null:
		return 0
	return current_character(data, member, database).base_stats.max_hp


# HP a member has right now. The save stores -1 for "full" (see
# PartyMemberState.current_hp): here it becomes a real number. HP can never
# be above the max, even if the max went down (for example by taking off
# an armour that gave HP).
static func current_hp(member: PartyMemberState, database: GameDatabase) -> int:
	var maximum := max_hp(member, database)
	if member == null or member.current_hp < 0:
		return maximum
	return mini(member.current_hp, maximum)
