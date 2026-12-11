# SkillTreeRules: spending skill points, checking what can be bought,
# resetting the tree, and turning unlocked nodes into bonuses.
#
# Rules (decided with Andrea, 11 Dec 2026):
#   - 1 skill point per level after the first: 69 points at level 70.
#   - Four branches for everyone: Combo, Magic, Support, Soul.
#   - A node needs the node before it, and enough free points.
#   - Some Soul nodes also need a shrine level.
#   - The tree can be reset: every point comes back.
class_name SkillTreeRules
extends RefCounted

# Why a node can or cannot be bought. The skills menu will turn these
# into messages for the player.
enum Check { OK, UNKNOWN_NODE, ALREADY_UNLOCKED, NEEDS_PREVIOUS_NODE, NEEDS_SHRINE, NOT_ENOUGH_POINTS }


static func points_earned(member: PartyMemberState) -> int:
	return member.level - 1


static func points_spent(tree: SkillTree, member: PartyMemberState) -> int:
	var spent := 0
	for node_id in member.unlocked_nodes:
		var node := tree.find_node(node_id)
		if node != null:
			spent += node.cost
	return spent


static func points_available(tree: SkillTree, member: PartyMemberState) -> int:
	return points_earned(member) - points_spent(tree, member)


static func check(tree: SkillTree, member: PartyMemberState, node_id: StringName) -> Check:
	var node := tree.find_node(node_id)
	if node == null:
		return Check.UNKNOWN_NODE
	if member.unlocked_nodes.has(node_id):
		return Check.ALREADY_UNLOCKED
	if node.requires != &"" and not member.unlocked_nodes.has(node.requires):
		return Check.NEEDS_PREVIOUS_NODE
	if member.shrine_level < node.required_shrine_level:
		return Check.NEEDS_SHRINE
	if points_available(tree, member) < node.cost:
		return Check.NOT_ENOUGH_POINTS
	return Check.OK


# Buys a node. Returns false (and changes nothing) if it is not allowed.
static func unlock(tree: SkillTree, member: PartyMemberState, node_id: StringName) -> bool:
	if check(tree, member, node_id) != Check.OK:
		return false
	member.unlocked_nodes.append(node_id)
	return true


# Every point comes back. (Whether a reset will cost Scales is not
# decided yet: for now it is free.)
static func reset(member: PartyMemberState) -> void:
	member.unlocked_nodes.clear()


# Adds the stat bonuses of the unlocked nodes to `stats`:
# first all the flat bonuses, then the percent ones (rounded down).
static func apply_bonuses(tree: SkillTree, member: PartyMemberState, stats: Stats) -> void:
	var percents: Dictionary[StringName, int] = {}
	for node in _unlocked(tree, member):
		if node.stat == &"":
			continue
		stats.set(node.stat, stats.get(node.stat) + node.flat_bonus)
		percents[node.stat] = percents.get(node.stat, 0) + node.percent_bonus
	for stat_name in percents:
		stats.set(stat_name, stats.get(stat_name) * (100 + percents[stat_name]) / 100)


static func unlocked_skills(tree: SkillTree, member: PartyMemberState) -> Array[SkillData]:
	var skills: Array[SkillData] = []
	for node in _unlocked(tree, member):
		if node.unlocks_skill != null:
			skills.append(node.unlocks_skill)
	return skills


# True if an unlocked node carries this passive effect tag.
static func has_effect(tree: SkillTree, member: PartyMemberState, effect: StringName) -> bool:
	for node in _unlocked(tree, member):
		if node.effect == effect:
			return true
	return false


# Every special effect of the unlocked nodes (for example &"better_defend"),
# for the battle.
static func unlocked_effects(tree: SkillTree, member: PartyMemberState) -> Array[StringName]:
	var result: Array[StringName] = []
	for node in _unlocked(tree, member):
		if node.effect != &"" and not result.has(node.effect):
			result.append(node.effect)
	return result


static func _unlocked(tree: SkillTree, member: PartyMemberState) -> Array[SkillTreeNode]:
	var result: Array[SkillTreeNode] = []
	for node_id in member.unlocked_nodes:
		var node := tree.find_node(node_id)
		if node != null:
			result.append(node)
	return result
