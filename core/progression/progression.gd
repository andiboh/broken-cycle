# Progression: levels, experience and the stats a character has right now.
#
# Pure logic with static functions, like BattleRules: no nodes, no
# graphics, easy to test. The rules were decided with Andrea on
# 11 Dec 2026; the NUMBERS are placeholders, to be balanced by playing.
#
#     Progression.add_experience(member, 25)     # -> levels gained
#     Progression.stats_at_level(lin_data, 10)   # -> Stats at level 10
#     Progression.current_character(data, member)  # sheet with level + tree
class_name Progression
extends RefCounted

const MAX_LEVEL := 70

# Who gets how much experience after a won battle:
# fighters 100% (knocked out ones too), the bench 75%.
const FIGHTER_SHARE := 1.0
const BENCH_SHARE := 0.75

# --- Experience curve (placeholder numbers) -------------------------------
# Experience needed to go from `level` to `level + 1`:
#     XP_FIRST_LEVEL + XP_INCREASE_PER_LEVEL x (level - 1)
# Level 1 -> 2 needs 40, level 2 -> 3 needs 60, ... level 69 -> 70 needs 1400.
#
# The curve grows, but the number of battles per level should stay about the
# same: that works because enemies in later areas give more experience.
# battle_experience_for_level() tells the designer how much a typical battle
# should give in an area meant for a given level.
const XP_FIRST_LEVEL := 40
const XP_INCREASE_PER_LEVEL := 20
const BATTLES_PER_LEVEL := 4

# Tiny extra added before rounding down: 1.6 x 5 can come out as
# 7.9999999 in a computer, and we want 8.
const ROUNDING_GUARD := 0.0001


static func experience_to_next_level(level: int) -> int:
	if level >= MAX_LEVEL:
		return 0
	return XP_FIRST_LEVEL + XP_INCREASE_PER_LEVEL * (level - 1)


# Design helper: total experience a typical battle should give in an area
# meant for characters of `level`, to keep about BATTLES_PER_LEVEL battles
# per level.
static func battle_experience_for_level(level: int) -> int:
	return experience_to_next_level(level) / BATTLES_PER_LEVEL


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
# member's level plus skill tree bonuses, base skills plus tree skills.
# It is a copy: the data file never changes.
static func current_character(data: CharacterData, member: PartyMemberState) -> CharacterData:
	var sheet: CharacterData = data.duplicate()
	var level := member.level if member != null else 1
	sheet.base_stats = stats_at_level(data, level)
	sheet.skills = data.skills.duplicate()
	if member != null and data.skill_tree != null:
		SkillTreeRules.apply_bonuses(data.skill_tree, member, sheet.base_stats)
		for skill in SkillTreeRules.unlocked_skills(data.skill_tree, member):
			if not sheet.skills.has(skill):
				sheet.skills.append(skill)
	return sheet
