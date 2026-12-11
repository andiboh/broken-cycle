# The skill tree of one character: a list of nodes in four branches.
# Saved as one data file per character (data/skill_trees/).
class_name SkillTree
extends Resource

@export var nodes: Array[SkillTreeNode] = []


func find_node(node_id: StringName) -> SkillTreeNode:
	for node in nodes:
		if node.id == node_id:
			return node
	return null


func nodes_in_branch(branch: SkillTreeNode.Branch) -> Array[SkillTreeNode]:
	var result: Array[SkillTreeNode] = []
	for node in nodes:
		if node.branch == branch:
			result.append(node)
	return result
