# Tests for skill points, buying nodes, resetting and node bonuses.
# They use a small tree built in code, so changing the real data
# never breaks them.
extends GutTest

var tree: SkillTree
var member: PartyMemberState
var strike_skill := SkillData.new()


func before_each() -> void:
	tree = SkillTree.new()
	tree.nodes.append(_node(&"strike", 1, &""))
	tree.nodes[0].unlocks_skill = strike_skill
	tree.nodes.append(_node(&"attack_up", 2, &"strike", &"attack", 0, 10))
	tree.nodes.append(_node(&"speed_up", 3, &"attack_up", &"speed", 2))
	var soul := _node(&"soul", 1, &"")
	soul.branch = SkillTreeNode.Branch.SOUL
	soul.required_shrine_level = 1
	soul.effect = &"soul_test"
	tree.nodes.append(soul)
	member = PartyMemberState.new(&"lin")


func _node(id: StringName, cost: int, requires: StringName, stat: StringName = &"",
		flat: int = 0, percent: int = 0) -> SkillTreeNode:
	var node := SkillTreeNode.new()
	node.id = id
	node.cost = cost
	node.requires = requires
	node.stat = stat
	node.flat_bonus = flat
	node.percent_bonus = percent
	return node


func test_one_point_per_level_after_the_first() -> void:
	assert_eq(SkillTreeRules.points_earned(member), 0)
	member.level = Progression.max_level()
	assert_eq(SkillTreeRules.points_earned(member), 69)


func test_no_points_no_nodes() -> void:
	assert_eq(SkillTreeRules.check(tree, member, &"strike"), SkillTreeRules.Check.NOT_ENOUGH_POINTS)
	assert_false(SkillTreeRules.unlock(tree, member, &"strike"))


func test_unlocking_spends_points() -> void:
	member.level = 4  # 3 points
	assert_true(SkillTreeRules.unlock(tree, member, &"strike"))
	assert_true(SkillTreeRules.unlock(tree, member, &"attack_up"))
	assert_eq(SkillTreeRules.points_spent(tree, member), 3)
	assert_eq(SkillTreeRules.points_available(tree, member), 0)


func test_previous_node_comes_first() -> void:
	member.level = 10
	assert_eq(SkillTreeRules.check(tree, member, &"attack_up"), SkillTreeRules.Check.NEEDS_PREVIOUS_NODE)


func test_cannot_buy_twice() -> void:
	member.level = 10
	SkillTreeRules.unlock(tree, member, &"strike")
	assert_eq(SkillTreeRules.check(tree, member, &"strike"), SkillTreeRules.Check.ALREADY_UNLOCKED)


func test_unknown_node() -> void:
	assert_eq(SkillTreeRules.check(tree, member, &"nope"), SkillTreeRules.Check.UNKNOWN_NODE)


func test_soul_node_waits_for_the_shrine() -> void:
	member.level = 10
	assert_eq(SkillTreeRules.check(tree, member, &"soul"), SkillTreeRules.Check.NEEDS_SHRINE)
	member.shrine_level = 1
	assert_true(SkillTreeRules.unlock(tree, member, &"soul"))
	assert_true(SkillTreeRules.has_effect(tree, member, &"soul_test"))


func test_reset_gives_every_point_back() -> void:
	member.level = 10
	SkillTreeRules.unlock(tree, member, &"strike")
	SkillTreeRules.unlock(tree, member, &"attack_up")
	SkillTreeRules.reset(member)
	assert_eq(SkillTreeRules.points_available(tree, member), 9)
	assert_true(member.unlocked_nodes.is_empty())


func test_flat_then_percent_bonuses() -> void:
	member.level = 10
	for id in [&"strike", &"attack_up", &"speed_up"]:
		SkillTreeRules.unlock(tree, member, id)
	var stats := Stats.new()
	stats.attack = 25
	stats.speed = 10
	SkillTreeRules.apply_bonuses(tree, member, stats)
	assert_eq(stats.attack, 27)  # 25 + 10% = 27.5 -> 27
	assert_eq(stats.speed, 12)


func test_unlocked_skills() -> void:
	assert_true(SkillTreeRules.unlocked_skills(tree, member).is_empty())
	member.level = 2
	SkillTreeRules.unlock(tree, member, &"strike")
	assert_eq(SkillTreeRules.unlocked_skills(tree, member), [strike_skill] as Array[SkillData])
