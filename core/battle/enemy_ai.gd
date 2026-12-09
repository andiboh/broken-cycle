# How an enemy chooses what to do.
#
# PLACEHOLDER: always uses its first skill on the party member with the most
# HP left (the first one, on a tie). How enemies really think, and whether the
# player sees their intentions, is still an open design decision.
class_name EnemyAI
extends RefCounted


static func choose_skill(actor: Combatant) -> SkillData:
	return actor.skills[0] if not actor.skills.is_empty() else null


static func choose_target(battle: Battle) -> Combatant:
	var best: Combatant = null
	for member in battle.alive_on_team(Combatant.Team.PARTY):
		if best == null or member.hp > best.hp:
			best = member
	return best
