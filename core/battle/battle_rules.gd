# Every number that tunes the battle, in one place.
# All values are PLACEHOLDERS, to be balanced once the battle can be played.
class_name BattleRules
extends RefCounted

# --- Turn timeline -------------------------------------------------------
# A fighter waits TIMELINE_SCALE / speed ticks between two turns.
# Speed 10 -> 100 ticks, speed 20 -> 50 ticks: twice as many turns.
const TIMELINE_SCALE := 1000

# --- Damage --------------------------------------------------------------
const ELEMENT_STRONG_MULTIPLIER := 1.5
const ELEMENT_WEAK_MULTIPLIER := 0.75
const STAGGERED_DAMAGE_MULTIPLIER := 1.5
const MINIMUM_DAMAGE := 1


static func turn_delay(speed: int) -> int:
	return ceili(float(TIMELINE_SCALE) / maxi(speed, 1))


# Damage dealt by one skill to one target. No randomness for now,
# so the same situation always gives the same number (easy to test).
static func damage(user: Combatant, skill: SkillData, target: Combatant) -> int:
	var offense: int
	var protection: int
	if skill.kind == SkillData.Kind.PHYSICAL:
		offense = user.stats.attack
		protection = target.stats.defense
	else:
		offense = user.stats.magic
		protection = target.stats.resistance

	var amount := float(skill.power + offense) - protection / 2.0

	if Element.is_strong_against(skill.element, target.element):
		amount *= ELEMENT_STRONG_MULTIPLIER
	elif Element.is_weak_against(skill.element, target.element):
		amount *= ELEMENT_WEAK_MULTIPLIER

	if target.is_staggered:
		amount *= STAGGERED_DAMAGE_MULTIPLIER

	return maxi(roundi(amount), MINIMUM_DAMAGE)
