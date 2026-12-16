# BattleTutorial: decides WHICH tutorial tips to show during a battle, and
# when. It only listens to the Battle and keeps a queue: showing the tips
# (and stopping the battle meanwhile) is the job of the battle scene.
#
#   Battle --signals--> BattleTutorial --queue--> BattleScene shows the tips
#
# A tip is shown once in the whole playthrough: when it is taken from the
# queue, its flag "tip_<id>" is set in GameState (and so in the saves).
class_name BattleTutorial
extends RefCounted

var tips: Array[BattleTip] = []

var _state: GameState
var _battle: Battle
var _queue: Array[BattleTip] = []
# Party turns started so far in this battle (1 = the first one), and the
# turns of each member (for tips about one character: "Nemo's first turn").
var _party_turns: int = 0
var _member_turns: Dictionary[StringName, int] = {}


func _init(battle_tips: Array[BattleTip], game_state: GameState) -> void:
	tips = battle_tips
	_state = game_state


# Listens to the battle. Call it before battle.start().
func watch(battle: Battle) -> void:
	_battle = battle
	battle.turn_started.connect(_on_turn_started)
	battle.element_matchup.connect(_on_element_matchup)
	battle.staggered.connect(_on_staggered)


func has_pending() -> bool:
	return not _queue.is_empty()


# The next tip to show, or null. Taking it marks it as seen for good.
func take_next() -> BattleTip:
	if _queue.is_empty():
		return null
	var tip: BattleTip = _queue.pop_front()
	_state.set_flag(tip.seen_flag())
	return tip


func _on_turn_started(actor: Combatant) -> void:
	if actor.team != Combatant.Team.PARTY:
		return
	_party_turns += 1
	_member_turns[actor.data_id] = _member_turns.get(actor.data_id, 0) + 1
	for tip in tips:
		if tip.trigger != BattleTip.Trigger.PARTY_TURN:
			continue
		if tip.actor_id == &"" and tip.on_turn == _party_turns:
			_add(tip)
		elif tip.actor_id == actor.data_id and tip.on_turn == _member_turns[actor.data_id]:
			_add(tip)


func _on_element_matchup(target: Combatant, _element: Element.Type, matchup: BattleRules.Matchup) -> void:
	# Only the party's attacks teach something (the enemy's are ignored).
	if matchup == BattleRules.Matchup.RESISTANT and target.team == Combatant.Team.ENEMY:
		_add_all(BattleTip.Trigger.RESISTED_HIT)


func _on_staggered(target: Combatant) -> void:
	if target.team == Combatant.Team.ENEMY:
		_add_all(BattleTip.Trigger.GUARD_BROKEN)


func _add_all(trigger: BattleTip.Trigger) -> void:
	for tip in tips:
		if tip.trigger == trigger:
			_add(tip)


# A tip goes in the queue only if it was never shown and isn't waiting yet.
func _add(tip: BattleTip) -> void:
	if tip == null or _state.has_flag(tip.seen_flag()) or _queue.has(tip):
		return
	_queue.append(tip)
