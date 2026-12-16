# The battle FORMULAS: how damage, elements, guard, Defend and combo points
# work. The NUMBERS used by the formulas are not here: they are in the
# balance file (GameBalance, data/balance/game_balance.tres), so they
# can be tuned from Godot without touching the code.
class_name BattleRules
extends RefCounted

# How an element hits a target, seen from the target:
#   WEAK      the target is weak to it  (Water on Fire)
#   RESISTANT the target resists it     (Fire on Water)
#   NEUTRAL   no effect: no element, different triangles, Primordial...
enum Matchup { NEUTRAL, WEAK, RESISTANT }

# Skill tree effect (Soul node of Bram, placeholder): Defend heals more.
const EFFECT_BETTER_DEFEND := &"better_defend"


static func balance() -> GameBalance:
	return GameBalance.current()


# --- Turn timeline -------------------------------------------------------

static func turn_delay(speed: int) -> int:
	return ceili(float(balance().timeline_scale) / maxi(speed, 1))


# --- Elements ------------------------------------------------------------
# Water > Fire > Ice > Water, Lightning > Wind > Earth > Lightning.
# Element (core/definitions/element.gd) knows who beats whom; Nemo's
# Primordial is in no triangle, so it is always NEUTRAL.

static func matchup(attack_element: Element.Type, target_element: Element.Type) -> Matchup:
	if Element.is_strong_against(attack_element, target_element):
		return Matchup.WEAK
	if Element.is_weak_against(attack_element, target_element):
		return Matchup.RESISTANT
	return Matchup.NEUTRAL


# How an attack of `attack_element` hits this particular fighter: its own
# element first, then the extra resistances some enemies have. An extra
# resistance wins over a weakness (an armoured enemy stays armoured).
static func matchup_against(attack_element: Element.Type, target: Combatant) -> Matchup:
	if target.resisted_elements.has(attack_element):
		return Matchup.RESISTANT
	return matchup(attack_element, target.element)


static func element_damage_multiplier(result: Matchup) -> float:
	match result:
		Matchup.WEAK:
			return balance().weakness_damage_multiplier
		Matchup.RESISTANT:
			return balance().resistance_damage_multiplier
	return 1.0


# --- Damage --------------------------------------------------------------

# Damage dealt by one skill to one target. No randomness for now,
# so the same situation always gives the same number (easy to test).
# `is_finisher` = this hit closes a secret combo sequence.
static func damage(user: Combatant, skill: SkillData, target: Combatant, is_finisher: bool = false) -> int:
	var offense: int
	var protection: int
	if skill.kind == SkillData.Kind.PHYSICAL:
		offense = user.stats.attack
		protection = target.stats.defense
	else:
		offense = user.stats.magic
		protection = target.stats.resistance

	var amount := float(skill.power + offense) - protection / 2.0
	amount *= element_damage_multiplier(matchup_against(skill.element, target))
	if is_finisher:
		amount *= balance().secret_finisher_damage_multiplier
	if target.is_staggered:
		amount *= balance().staggered_damage_multiplier
	if target.is_defending:
		amount *= balance().defend_damage_multiplier
	if target.is_shielded():
		amount *= balance().party_shield_damage_multiplier

	return maxi(roundi(amount), balance().minimum_damage)


# How much of the guard bar one hit takes away. Hitting a weakness
# breaks the guard faster.
static func guard_damage(skill: SkillData, target: Combatant) -> int:
	var amount := float(skill.guard_damage)
	# Armour (an EXTRA resistance of the enemy) also protects the guard,
	# rounded down: see GameBalance.armour_guard_multiplier. A resistance
	# that only comes from the elements keeps the normal guard damage
	# (decided with Andrea, 12 Dec 2026).
	if target.resisted_elements.has(skill.element):
		return floori(amount * balance().armour_guard_multiplier)
	if matchup_against(skill.element, target) == Matchup.WEAK:
		amount *= balance().weakness_guard_multiplier
	return roundi(amount)


# --- Defend --------------------------------------------------------------

# HP healed by Defend: a % of max HP (more with the "better_defend" effect).
static func defend_heal(combatant: Combatant) -> int:
	var percent := balance().defend_heal_percent
	if combatant.passive_effects.has(EFFECT_BETTER_DEFEND):
		percent = balance().defend_heal_percent_improved
	return roundi(combatant.stats.max_hp * percent / 100.0)


# --- Combo points ----------------------------------------------------------

static func combo_cost(skill: SkillData) -> int:
	return balance().combo_cost(skill)


static func combo_gain(skill: SkillData) -> int:
	return balance().combo_gain(skill)


static func max_combo_points() -> int:
	return balance().max_combo_points


# --- Transformation and squad bar -------------------------------------------

# How many of the member's own turns the dragon form lasts: the base turns
# of the balance file, plus the extra turns of the shrine level, plus one
# turn every few fragments.
static func form_turns(member: Combatant) -> int:
	var turns := balance().transformation_base_turns
	if member.form_level != null:
		turns += member.form_level.extra_turns
	if balance().transformation_fragments_per_extra_turn > 0:
		turns += member.transformation_fragments / balance().transformation_fragments_per_extra_turn
	return maxi(turns, 1)


# How much a skill charges the squad bar: teamwork charges it, attacks don't.
static func squad_charge_for_skill(skill: SkillData) -> int:
	match skill.category:
		SkillData.Category.SUPPORT:
			return balance().squad_charge_support
		SkillData.Category.PAIR_TECHNIQUE:
			return balance().squad_charge_pair_technique
	return balance().squad_charge_attack
