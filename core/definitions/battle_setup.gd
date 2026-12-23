# Describes one battle before it starts: who fights, and how it may end.
# Encounters will be saved as data files of this type.
class_name BattleSetup
extends Resource

@export var party: Array[CharacterData] = []
@export var enemies: Array[EnemyData] = []
# Members waiting on the bench: the Swap command brings them in.
# Filled by BattleParty.prepare with everyone in the party who is not in
# the active team.
@export var bench: Array[CharacterData] = []

# Story battles that the player must lose (for example against Vesh at the
# end of the demo). There is no game over: the battle simply ends with
# Result.SCRIPTED_END once only the survivors are left standing, and the
# story scene starts.
@export var is_scripted_defeat: bool = false
# Party members who can never drop below 1 HP in a scripted defeat.
# (Enemies in a scripted defeat can never fall either.)
@export var survivor_ids: Array[StringName] = []
# Every turn an enemy takes makes the next enemy hits stronger by this much
# (0.15 = +15% of the starting damage each time). 0 = no growth.
# For scripted defeats: a party that only defends and heals could hold out
# forever, and the story would never go on. The storm that grows closes the
# fight at any level, without giving the enemy unreal stats.
@export var enemy_damage_growth: float = 0.0

# Extra rewards for winning THIS battle (bosses). Null = only what the
# enemies give. A scripted defeat never gives anything.
@export var rewards: BattleRewards

# Tutorial tips for this battle (see BattleTip). Each is shown once in the
# whole playthrough; empty = no tutorial.
@export var tips: Array[BattleTip] = []
