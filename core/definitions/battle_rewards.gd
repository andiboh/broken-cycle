# Special rewards for winning one particular battle: a boss.
#
# Decided with Andrea (11 Dec 2026): a boss gives experience worth about
# three battles of its area (that number goes in the boss's EnemyData),
# plus special rewards: transformation fragments, one fixed piece of
# equipment, many Scales. They are described here and attached to the
# boss's BattleSetup. Battles you are meant to lose give nothing.
class_name BattleRewards
extends Resource

@export var scales: int = 0
# One entry = one item. Put the same item twice to give two.
@export var items: Array[ItemData] = []
# Fragments go to the party's bag; a chosen one offers them to their dragon
# in the shrine (see FragmentRules). Pure ones come only from secret bosses.
@export var transformation_fragments: int = 0
@export var pure_fragments: int = 0
