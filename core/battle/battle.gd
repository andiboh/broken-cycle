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
# A hit with an element: WEAK / RESISTANT / NEUTRAL, for the "Weak!" popup.
signal element_matchup(target: Combatant, element: Element.Type, matchup: BattleRules.Matchup)
signal combo_points_changed(combatant: Combatant, points: int)
# A secret sequence landed. `first_time` = it was just written in the Combo Book.
signal secret_combo(user: Combatant, sequence: ComboSequence, first_time: bool)
signal battle_ended(result: Result)

var combatants: Array[Combatant] = []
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


func _init(battle_setup: BattleSetup) -> void:
	setup = battle_setup
	for data in setup.party:
		var member := Combatant.from_character(data)
		member.cannot_fall = setup.is_scripted_defeat and setup.survivor_ids.has(data.id)
		_join(member)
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


func alive_on_team(team: Combatant.Team) -> Array[Combatant]:
	var alive: Array[Combatant] = []
	for combatant in combatants:
		if combatant.team == team and combatant.is_alive():
			alive.append(combatant)
	return alive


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
	for t in targets:
		_hit(user, skill, t, finisher != null)
	_gain_combo_points(user, skill)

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
	# Healing and support targets arrive with the skills that need them.
	var none: Array[Combatant] = []
	return none


func _hit(user: Combatant, skill: SkillData, target: Combatant, is_finisher: bool = false) -> void:
	# Elements first: the "Weak!" popup appears with the damage number.
	var result := BattleRules.matchup(skill.element, target.element)
	if skill.element != Element.Type.NONE:
		if bestiary != null and user.team == Combatant.Team.PARTY and target.team == Combatant.Team.ENEMY:
			bestiary.record(target.data_id, skill.element, result)
		element_matchup.emit(target, skill.element, result)

	var amount := BattleRules.damage(user, skill, target, is_finisher)
	var floor_hp := 1 if target.cannot_fall else 0
	target.hp = maxi(target.hp - amount, floor_hp)
	damage_dealt.emit(target, amount)

	if target.has_guard() and not target.is_staggered:
		target.guard = maxi(target.guard - BattleRules.guard_damage(skill, target), 0)
		guard_changed.emit(target, target.guard)
		if target.guard == 0:
			target.is_staggered = true
			staggered.emit(target)

	if not target.is_alive():
		_timeline.remove(target)
		combatant_defeated.emit(target)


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
	if _timeline.has(_current):
		_timeline.advance(_current)
	_check_end()
	if not is_over():
		_begin_next_turn()


func _begin_next_turn() -> void:
	_current = _timeline.peek()
	# A STAGGERED enemy loses its next turn, then its guard comes back.
	while _current.is_staggered:
		_current.is_staggered = false
		_current.guard = _current.max_guard
		recovered.emit(_current)
		guard_changed.emit(_current, _current.guard)
		_timeline.advance(_current)
		_current = _timeline.peek()
	# Defend lasts until the defender's own next turn.
	if _current.is_defending:
		_current.is_defending = false
		defend_ended.emit(_current)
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
	battle_ended.emit(result)
