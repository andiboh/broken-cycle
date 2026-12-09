# Starts a battle in the middle of a cutscene. After a win (or the end of a
# scripted defeat) the cutscene goes on from the next step.
# A normal defeat leads to Game Over.
class_name BattleStep
extends CutsceneStep

@export var battle: BattleSetup
