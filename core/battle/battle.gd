# The battle: pure rules, no graphics.
#
# The Battle never draws anything. It changes numbers and ANNOUNCES what
# happened through signals. The battle scene (later, in presentation/)
# listens to those signals and plays animations, shows damage numbers,
# writes "STAGGERED" on screen, and so on.
#
# How a battle runs:
#   var battle := Battle.new(setup)
#   battle.start()                       # first turn_started
#   if battle.is_party_turn():
#       battle.use_skill(skill, target)  # the player's choice
#       (or battle.use_item(potion, ally): an item also costs the turn)
#       (or battle.defend(): costs the turn, halves damage, heals a bit)
#       (or battle.swap(benched): a member from the bench comes in and
#        acts at once, in place of the current one)
#       (or battle.team_attack(): squad bar full, the whole squad strikes)
#       (battle.transform() does NOT end the turn: the member takes the
#        dragon form and then chooses an action as usual)
#   else:
#       battle.run_enemy_turn()          # the enemy decides by itself
#   ...repeat until battle_ended.
class_name Battle
extends RefCounted

enum Result { NONE, VICTORY, DEFEAT, SCRIPTED_END }

# How many upcoming turns the timeline shows.
const TIMELINE_PREVIEW_LENGTH := 8
# How many past skills each fighter remembers, to spot secret sequences.
# No sequence may be longer than this.
const SEQUENCE_MEMORY := 8

signal battle_started
signal turn_started(actor: Combatant)
signal timeline_changed(upcoming: Array[Combatant])
signal skill_used(user: Combatant, skill: SkillData, targets: Array[Combatant])
signal item_used(user: Combatant, item: ConsumableData, target: Combatant)
signal damage_dealt(target: Combatant, amount: int)
signal healed(target: Combatant, amount: int)
signal guard_changed(target: Combatant, guard: int)
signal staggered(target: Combatant)
signal recovered(target: Combatant)
signal combatant_defeated(combatant: Combatant)
# Defend was used: `healed_amount` HP back, damage halved until the next turn.
signal defended(user: Combatant, healed_amount: int)
# The defender's next turn came: Defend is over.
signal defend_ended(user: Combatant)
# A party shield went up on `allies` (Bram's Stone Shield).
signal shield_raised(user: Combatant, allies: Array[Combatant])
# The shield of `user` is down: their next turn came, or they left the field.
signal shield_ended(user: Combatant)
# A hit with an element: WEAK / RESISTANT / NEUTRAL, for the "Weak!" popup.
signal element_matchup(target: Combatant, element: Element.Type, matchup: BattleRules.Matchup)
signal combo_points_changed(combatant: Combatant, points: int)
# A secret sequence landed. `first_time` = it was just written in the Combo Book.
signal secret_combo(user: Combatant, sequence: ComboSequence, first_time: bool)
# The transformation bar of a party member changed (0..max).
signal transformation_charged(combatant: Combatant, charge: int)
# A member took the dragon form / went back to normal.
signal transformed(combatant: Combatant)
signal transformation_ended(combatant: Combatant)
# One turn of form used: `turns_left` of the member's own turns remain.
signal form_turns_changed(combatant: Combatant, turns_left: int)
# The shared squad bar changed (0..max).
signal squad_bar_changed(value: int)
# The squad attack: `user` launched it, `participants` struck together.
signal team_attack_used(user: Combatant, attack: TeamAttackData, participants: Array[Combatant])
# `outgoing` went to the bench, `incoming` came in and acts now.
signal swapped(outgoing: Combatant, incoming: Combatant)
signal battle_ended(result: Result)

# Everyone who is or WAS in the field (a member swapped out stays here,
# with in_field = false: they fought, so they get the fighters' experience).
var combatants: Array[Combatant] = []
# Party members waiting on the bench right now.
var bench: Array[Combatant] = []
# The shared squad bar (0..GameBalance.squad_bar_max). Every battle starts
# with it empty (decided with Andrea, 12 Dec 2026).
var squad_bar: int = 0
# The squad attacks the party knows. The battle scene fills it from the
# data folder (data/team_attacks/); empty = no squad attack.
var team_attacks: Array[TeamAttackData] = []
var result: Result = Result.NONE
# The party's bag, for the Items command. Null = no items in this battle.
# The battle scene hands over a COPY of the real bag: if the battle is lost
# and the player picks Retry, the potions are all still there. After a win
# BattleParty.store_used_items takes the used ones out of the real bag.
var inventory: Inventory
# Ids of the items used in this battle, one entry per item.
var used_items: Array[StringName] = []
# Where weaknesses found in this battle are written down, and where secret
# combos are recorded. The battle scene passes the ones of the playthrough
# (GameState); they may stay null (tests, a battle run by itself).
var bestiary: Bestiary
var combo_book: ComboBook

# The description of this battle (who fights, rewards, scripted defeat).
var setup: BattleSetup
var _timeline := TurnTimeline.new()
var _current: Combatant
# Turns taken by the enemies so far (see BattleSetup.enemy_damage_growth).
var _enemy_turns: int = 0
# Counts the turns of the battle: 1, 2, 3... (see Combatant.last_turn).
var _turn_number: int = 0
# The member who just came in from the bench: they can't swap again on
# this same turn (it would be an endless loop of free turns).
var _just_entered: Combatant


func _init(battle_setup: BattleSetup) -> void:
	setup = battle_setup
	for data in setup.party:
		var member := Combatant.from_character(data)
		member.cannot_fall = setup.is_scripted_defeat and setup.survivor_ids.has(data.id)
		_join(member)
	for data in setup.bench:
		var benched := Combatant.from_character(data)
		benched.cannot_fall = setup.is_scripted_defeat and setup.survivor_ids.has(data.id)
		benched.in_field = false
		bench.append(benched)
	for i in setup.enemies.size():
		var data := setup.enemies[i]
		var enemy := Combatant.from_enemy(data, StringName("%s_%d" % [data.id, i + 1]))
		# A battle the player must lose can't be won by accident either.
		enemy.cannot_fall = setup.is_scripted_defeat
		_join(enemy)


func start() -> void:
	battle_started.emit()
	_begin_next_turn()


func current_actor() -> Combatant:
	return _current


func is_over() -> bool:
	return result != Result.NONE


func is_party_turn() -> bool:
	return not is_over() and _current != null and _current.team == Combatant.Team.PARTY


func upcoming_turns(count: int = TIMELINE_PREVIEW_LENGTH) -> Array[Combatant]:
	return _timeline.preview(count)


func find(id: StringName) -> Combatant:
	for combatant in combatants:
		if combatant.id == id:
			return combatant
	return null


# The fighters of a team who are standing IN THE FIELD (not on the bench).
func alive_on_team(team: Combatant.Team) -> Array[Combatant]:
	var alive: Array[Combatant] = []
	for combatant in combatants:
		if combatant.team == team and combatant.is_alive() and combatant.in_field:
			alive.append(combatant)
	return alive


# Every party member of this battle: in the field, swapped out, or on the
# bench. Used to carry HP and transformation bars over to the next battle.
func party_members() -> Array[Combatant]:
	var members: Array[Combatant] = []
	for combatant in combatants:
		if combatant.team == Combatant.Team.PARTY:
			members.append(combatant)
	for benched in bench:
		if not members.has(benched):
			members.append(benched)
	return members


# The current actor uses a skill. Returns false (and changes nothing)
# if the action is not allowed, for example a dead target or not enough
# combo points.
func use_skill(skill: SkillData, target: Combatant) -> bool:
	if not can_use_skill(skill):
		return false
	var targets := _resolve_targets(skill, target)
	if targets.is_empty():
		return false

	var user := _current
	_pay_combo_points(user, skill)
	var finisher := _track_sequence(user, skill)

	skill_used.emit(user, skill, targets)
	if finisher != null:
		secret_combo.emit(user, finisher, combo_book.discover(finisher.id) if combo_book != null else false)
	# Lin's trait is checked BEFORE the hits (a hit can't change who acted when).
	var first_strike := _is_first_strike(user, targets)
	var soul_charge := 0
	for t in targets:
		if t.team != user.team:
			soul_charge += _hit(user, skill, t, finisher != null)
	# Skills on allies (support): their effect, if they have one.
	if skill.effect == SkillData.Effect.PARTY_SHIELD:
		_raise_shield(user, targets)
	_gain_combo_points(user, skill)
	if user.team == Combatant.Team.PARTY:
		if skill.category == SkillData.Category.BASIC_ATTACK:
			soul_charge += GameBalance.current().transformation_charge_attack
		if first_strike:
			soul_charge += GameBalance.current().transformation_charge_personal_trait
		_charge_transformation(user, soul_charge)
		_charge_squad(BattleRules.squad_charge_for_skill(skill))

	_end_turn()
	return true


# True if the current actor knows the skill and has the combo points for it.
func can_use_skill(skill: SkillData) -> bool:
	if is_over() or _current == null or skill == null or not _current.skills.has(skill):
		return false
	return _current.combo_points >= BattleRules.combo_cost(skill)


# Defend, like in The Legend of Dragoon (decided with Andrea, 12 Dec 2026):
# costs the turn, halves the damage taken until this fighter's next turn,
# and heals a little (10% of max HP; the numbers are in the balance file).
func defend() -> bool:
	if is_over() or _current == null:
		return false
	var user := _current
	user.is_defending = true
	# A turn spent defending breaks any secret sequence.
	user.recent_skills.clear()
	var amount := mini(BattleRules.defend_heal(user), user.stats.max_hp - user.hp)
	user.hp += amount
	defended.emit(user, amount)
	if user.team == Combatant.Team.PARTY:
		_charge_squad(GameBalance.current().squad_charge_defend)
		# Bram's trait: defending charges his transformation too.
		if user.personal_trait == CharacterData.PersonalTrait.GUARDIAN:
			_charge_transformation(user, GameBalance.current().transformation_charge_personal_trait)
	_end_turn()
	return true


# A party member uses an item from the bag on an ally. Like a skill, it
# costs the turn (decided with Andrea, 11 Dec 2026). Returns false (and
# changes nothing, the potion stays in the bag) if it is not allowed.
func use_item(item: ConsumableData, target: Combatant) -> bool:
	if not can_use_item(item, target):
		return false
	inventory.remove(item.id)
	used_items.append(item.id)
	# A turn spent on an item breaks any secret sequence.
	_current.recent_skills.clear()
	item_used.emit(_current, item, target)
	var amount := mini(item.heal_hp, target.stats.max_hp - target.hp)
	target.hp += amount
	healed.emit(target, amount)
	# Healing an ally is teamwork: it charges the squad bar.
	_charge_squad(GameBalance.current().squad_charge_heal_ally)
	_end_turn()
	return true


func can_use_item(item: ConsumableData, target: Combatant) -> bool:
	return (is_party_turn()
		and inventory != null
		and item != null
		and item.usable_in_battle()
		and inventory.has(item.id)
		# Potions heal living allies. (Reviving a fallen ally is not
		# designed yet.)
		and target != null
		and target.team == Combatant.Team.PARTY
		and target.is_alive())


# --- Transformation ---------------------------------------------------------
# Decided with Andrea (12 Dec 2026): with a full bar the Transform command
# appears. It does NOT cost the turn: the member takes the form and acts
# right away. The form lasts a few of the member's own turns (3 at shrine
# level 1), then the member goes back to normal with the bar at 0.

func can_transform() -> bool:
	return (is_party_turn()
		and _current.has_transformation()
		and not _current.is_transformed
		and _current.transformation_charge >= GameBalance.current().transformation_bar_max)


func transform() -> bool:
	if not can_transform():
		return false
	var user := _current
	# The bar is spent now: during the form it doesn't charge, and after
	# the form it starts again from 0.
	user.transformation_charge = 0
	transformation_charged.emit(user, 0)
	user.enter_form(BattleRules.form_turns(user))
	transformed.emit(user)
	# The form is faster: the next turns may change.
	timeline_changed.emit(upcoming_turns())
	return true


# --- Squad bar --------------------------------------------------------------
# One bar shared by the squad, charged by teamwork (heals, support, Defend,
# swaps, pair techniques). Full: whoever's turn it is launches the attack of
# the whole squad. It costs only the launcher's turn.

# The squad attack of the members in the field: the one written for this
# exact trio, otherwise the one for any trio. Null if there is none.
func current_team_attack() -> TeamAttackData:
	var ids: Array[StringName] = []
	for member in alive_on_team(Combatant.Team.PARTY):
		ids.append(member.data_id)
	var any_trio: TeamAttackData = null
	for attack in team_attacks:
		if attack == null or attack.skill == null or not attack.fits(ids):
			continue
		if not attack.members.is_empty():
			return attack
		if any_trio == null:
			any_trio = attack
	return any_trio


func can_team_attack() -> bool:
	return (is_party_turn()
		and squad_bar >= GameBalance.current().squad_bar_max
		and current_team_attack() != null)


func team_attack() -> bool:
	if not can_team_attack():
		return false
	var user := _current
	var attack := current_team_attack()
	var participants := alive_on_team(Combatant.Team.PARTY)
	squad_bar = 0
	squad_bar_changed.emit(squad_bar)
	user.recent_skills.clear()
	team_attack_used.emit(user, attack, participants)
	# Every member in the field strikes: their damage adds up into one
	# big hit on each enemy, and the guard takes the attack's guard damage.
	var helpers := participants.duplicate()
	helpers.erase(user)
	for target in alive_on_team(Combatant.Team.ENEMY):
		_hit(user, attack.skill, target, false, helpers)
	_end_turn()
	return true


# --- Swap -------------------------------------------------------------------
# Decided with Andrea (12 Dec 2026), in the style of FFX: the Swap command
# uses the turn of who goes out, and who comes in from the bench ACTS AT
# ONCE (to make swapping worth it, and to bring in someone's special skill
# at the right moment). Who goes out keeps HP and transformation bar, but
# loses the combo points. A transformed member can't go out, a knocked out
# member can't come in. A swap charges the squad bar.

func can_swap(incoming: Combatant) -> bool:
	return (is_party_turn()
		and not _current.is_transformed
		and _current != _just_entered
		and incoming != null
		and bench.has(incoming)
		and incoming.is_alive())


func swap(incoming: Combatant) -> bool:
	if not can_swap(incoming):
		return false
	var outgoing := _current
	outgoing.last_turn = _turn_number
	outgoing.recent_skills.clear()
	outgoing.is_defending = false
	_drop_shield(outgoing)
	if outgoing.combo_points > 0:
		outgoing.combo_points = 0
		combo_points_changed.emit(outgoing, 0)
	# The newcomer takes the outgoing member's spot on the clock: since it
	# was the outgoing member's turn, the newcomer acts now.
	_timeline.replace(outgoing, incoming)
	outgoing.in_field = false
	incoming.in_field = true
	bench.erase(incoming)
	bench.append(outgoing)
	if not combatants.has(incoming):
		combatants.append(incoming)
	_charge_squad(GameBalance.current().squad_charge_swap)
	swapped.emit(outgoing, incoming)
	_current = incoming
	_just_entered = incoming
	timeline_changed.emit(upcoming_turns())
	turn_started.emit(incoming)
	return true


# Lets the enemy whose turn it is act on its own.
func run_enemy_turn() -> void:
	if is_over() or _current == null or _current.team != Combatant.Team.ENEMY:
		return
	var skill := EnemyAI.choose_skill(_current)
	var target := EnemyAI.choose_target(self)
	if skill == null or target == null or not use_skill(skill, target):
		# Nothing sensible to do: the enemy simply loses its turn.
		_end_turn()


# --- Internals -----------------------------------------------------------

func _join(combatant: Combatant) -> void:
	combatants.append(combatant)
	_timeline.add(combatant)


func _resolve_targets(skill: SkillData, target: Combatant) -> Array[Combatant]:
	var opponents := Combatant.Team.ENEMY if _current.team == Combatant.Team.PARTY else Combatant.Team.PARTY
	match skill.target:
		SkillData.Target.SINGLE_ENEMY:
			if target != null and target.is_alive() and target.team == opponents:
				var single: Array[Combatant] = [target]
				return single
		SkillData.Target.ALL_ENEMIES:
			return alive_on_team(opponents)
		SkillData.Target.SELF:
			var self_only: Array[Combatant] = [_current]
			return self_only
		SkillData.Target.SINGLE_ALLY:
			if target != null and target.is_alive() and target.in_field and target.team == _current.team:
				var ally: Array[Combatant] = [target]
				return ally
		SkillData.Target.ALL_ALLIES:
			return alive_on_team(_current.team)
	var none: Array[Combatant] = []
	return none


# One hit of `skill` on `target`. `helpers` strike together with the user
# (the squad attack): their damage is added to the user's.
# Returns the transformation charge the hit earned through the "soul
# openings" (decided with Andrea): breaking the guard, or hitting an enemy
# that is already STAGGERED.
func _hit(user: Combatant, skill: SkillData, target: Combatant, is_finisher: bool = false,
		helpers: Array[Combatant] = []) -> int:
	# Elements first: the "Weak!" popup appears with the damage number.
	var result := BattleRules.matchup_against(skill.element, target)
	if skill.element != Element.Type.NONE:
		if bestiary != null and user.team == Combatant.Team.PARTY and target.team == Combatant.Team.ENEMY:
			bestiary.record(target.data_id, skill.element, result)
		element_matchup.emit(target, skill.element, result)
	elif result == BattleRules.Matchup.RESISTANT:
		# A plain hit with no element on an armoured enemy: the player must
		# see the "Resists" popup too, or the low damage looks like a bug.
		element_matchup.emit(target, skill.element, result)

	var charge := 0
	if target.is_staggered:
		charge += GameBalance.current().transformation_charge_staggered_hit

	var amount := BattleRules.damage(user, skill, target, is_finisher)
	for helper in helpers:
		amount += BattleRules.damage(helper, skill, target)
	if user.team == Combatant.Team.ENEMY and setup.enemy_damage_growth > 0.0:
		amount = roundi(amount * (1.0 + setup.enemy_damage_growth * _enemy_turns))
	var floor_hp := 1 if target.cannot_fall else 0
	target.hp = maxi(target.hp - amount, floor_hp)
	damage_dealt.emit(target, amount)

	if target.has_guard() and not target.is_staggered:
		target.guard = maxi(target.guard - BattleRules.guard_damage(skill, target), 0)
		guard_changed.emit(target, target.guard)
		if target.guard == 0:
			target.is_staggered = true
			staggered.emit(target)
			charge += GameBalance.current().transformation_charge_guard_break

	if not target.is_alive():
		_timeline.remove(target)
		# A member knocked out in dragon form loses the form.
		if target.is_transformed:
			target.leave_form()
			transformation_ended.emit(target)
		combatant_defeated.emit(target)
		# A knocked out ally can't hold a shield up.
		_drop_shield(target)
	return charge


# --- Party shield ----------------------------------------------------------
# Bram's Stone Shield (decided with Andrea, 17 Dec 2026): every ally takes
# less damage until Bram's next turn. Unlike Defend it covers the whole
# group, but it is weaker and heals nothing.

func _raise_shield(user: Combatant, allies: Array[Combatant]) -> void:
	for ally in allies:
		ally.shielded_by = user.id
	shield_raised.emit(user, allies)


func _drop_shield(shield_owner: Combatant) -> void:
	var dropped := false
	for c in combatants:
		if c.shielded_by == shield_owner.id:
			c.shielded_by = &""
			dropped = true
	if dropped:
		shield_ended.emit(shield_owner)


# --- Transformation bar and squad bar ------------------------------------------

# Adds to a member's transformation bar. Only members with an unlocked
# form charge it, and not while they are in the form.
func _charge_transformation(member: Combatant, amount: int) -> void:
	if amount <= 0 or not member.has_transformation() or member.is_transformed:
		return
	var charge := mini(member.transformation_charge + amount, GameBalance.current().transformation_bar_max)
	if charge != member.transformation_charge:
		member.transformation_charge = charge
		transformation_charged.emit(member, charge)


func _charge_squad(amount: int) -> void:
	if amount <= 0:
		return
	var value := mini(squad_bar + amount, GameBalance.current().squad_bar_max)
	if value != squad_bar:
		squad_bar = value
		squad_bar_changed.emit(squad_bar)


# Lin's trait (FIRST_STRIKE): she hits an enemy that has not acted since
# her own previous turn, so she is "quicker" than it. The very first hit
# on an enemy that never acted counts too.
func _is_first_strike(user: Combatant, targets: Array[Combatant]) -> bool:
	if user.personal_trait != CharacterData.PersonalTrait.FIRST_STRIKE:
		return false
	for t in targets:
		if t.team != user.team and (t.last_turn == -1 or t.last_turn < user.last_turn):
			return true
	return false


# --- Combo points and secret sequences ------------------------------------
# Only the party uses combo points (decided with Andrea, 12 Dec 2026):
# the basic attack gives +1 (up to 5), techniques of the Combo branch
# spend them. They are not saved: every battle starts from 0.

func _pay_combo_points(user: Combatant, skill: SkillData) -> void:
	var cost := BattleRules.combo_cost(skill)
	if cost > 0:
		user.combo_points -= cost
		combo_points_changed.emit(user, user.combo_points)


func _gain_combo_points(user: Combatant, skill: SkillData) -> void:
	var gain := BattleRules.combo_gain(skill)
	if gain <= 0 or user.team != Combatant.Team.PARTY:
		return
	var points := mini(user.combo_points + gain, BattleRules.max_combo_points())
	if points != user.combo_points:
		user.combo_points = points
		combo_points_changed.emit(user, points)


# Remembers the skill and returns the secret sequence it completes, if any.
# After a finisher the memory starts again from empty, so the same last
# step can't trigger the finisher twice in a row.
func _track_sequence(user: Combatant, skill: SkillData) -> ComboSequence:
	user.recent_skills.append(skill.id)
	for sequence in user.combo_sequences:
		if sequence != null and sequence.matches(user.recent_skills):
			user.recent_skills.clear()
			return sequence
	while user.recent_skills.size() > SEQUENCE_MEMORY:
		user.recent_skills.remove_at(0)
	return null


func _end_turn() -> void:
	_current.last_turn = _turn_number
	if _current.team == Combatant.Team.ENEMY:
		_enemy_turns += 1
	if _timeline.has(_current):
		_timeline.advance(_current)
	# One turn of dragon form is used up (the turn of the transformation
	# counts as the first one).
	if _current.is_transformed:
		_current.form_turns_left -= 1
		if _current.form_turns_left <= 0:
			_current.leave_form()
			transformation_ended.emit(_current)
		else:
			form_turns_changed.emit(_current, _current.form_turns_left)
	_check_end()
	if not is_over():
		_begin_next_turn()


func _begin_next_turn() -> void:
	_turn_number += 1
	_just_entered = null
	_current = _timeline.peek()
	# A STAGGERED enemy loses its next turn, then its guard comes back.
	while _current.is_staggered:
		_current.is_staggered = false
		_current.guard = _current.max_guard
		recovered.emit(_current)
		guard_changed.emit(_current, _current.guard)
		_timeline.advance(_current)
		_current = _timeline.peek()
	# Defend lasts until the defender's own next turn, and so does a shield.
	if _current.is_defending:
		_current.is_defending = false
		defend_ended.emit(_current)
	_drop_shield(_current)
	timeline_changed.emit(upcoming_turns())
	turn_started.emit(_current)


func _check_end() -> void:
	if alive_on_team(Combatant.Team.ENEMY).is_empty():
		_finish(Result.VICTORY)
	elif setup.is_scripted_defeat and _only_survivors_left():
		_finish(Result.SCRIPTED_END)
	elif alive_on_team(Combatant.Team.PARTY).is_empty():
		_finish(Result.DEFEAT)


func _only_survivors_left() -> bool:
	for member in alive_on_team(Combatant.Team.PARTY):
		if not member.cannot_fall:
			return false
	return true


func _finish(final_result: Result) -> void:
	result = final_result
	_current = null
	# Forms end with the battle: HP and stats go back to normal before
	# they are written in the playthrough.
	for combatant in party_members():
		if combatant.is_transformed:
			combatant.leave_form()
			transformation_ended.emit(combatant)
	battle_ended.emit(result)
