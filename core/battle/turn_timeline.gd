# The turn timeline, in the style of Final Fantasy X.
#
# Every fighter has a "next turn" time on a shared clock, counted in ticks.
# The fighter with the smallest time acts. After acting, its next turn moves
# forward by a delay that depends on its speed: fast fighters wait less, so
# they act more often.
class_name TurnTimeline
extends RefCounted

# Combatant -> tick of its next turn.
var _next_turn: Dictionary[Combatant, int] = {}
# Order in which fighters were added; breaks ties (party before enemies).
var _order: Array[Combatant] = []


func add(combatant: Combatant) -> void:
	_order.append(combatant)
	# Everyone starts one delay away from zero, so faster fighters go first.
	_next_turn[combatant] = BattleRules.turn_delay(combatant.stats.speed)


func remove(combatant: Combatant) -> void:
	_order.erase(combatant)
	_next_turn.erase(combatant)


func has(combatant: Combatant) -> bool:
	return _next_turn.has(combatant)


# Someone takes another fighter's place (a swap): the newcomer gets the
# SAME spot on the clock, so it acts right away if the other one was
# about to act.
func replace(old: Combatant, newcomer: Combatant) -> void:
	var index := _order.find(old)
	if index == -1:
		add(newcomer)
		return
	_order[index] = newcomer
	_next_turn[newcomer] = _next_turn[old]
	_next_turn.erase(old)


# Who acts now, without changing anything.
func peek() -> Combatant:
	return _earliest(_next_turn)


# Moves a fighter's next turn forward after it has acted (or lost its turn).
func advance(combatant: Combatant) -> void:
	_next_turn[combatant] += BattleRules.turn_delay(combatant.stats.speed)


# The next `count` turns, in order. This is what the timeline bar at the top
# of the screen will show. It works on a copy, so nothing really changes.
func preview(count: int) -> Array[Combatant]:
	var simulated := _next_turn.duplicate()
	var result: Array[Combatant] = []
	for i in count:
		var next := _earliest(simulated)
		if next == null:
			break
		result.append(next)
		simulated[next] += BattleRules.turn_delay(next.stats.speed)
	return result


func _earliest(times: Dictionary) -> Combatant:
	var best: Combatant = null
	for combatant in _order:
		if not times.has(combatant):
			continue
		# Strict "<" keeps the earlier-added fighter when times are equal.
		if best == null or times[combatant] < times[best]:
			best = combatant
	return best
