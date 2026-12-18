# A night at the inn, in the middle of a cutscene. The game asks "Sleep
# here for N Scales?": on yes the party pays (Inn.rest), everyone gets full
# HP and the screen goes dark. It STAYS dark: the steps after this one can
# tell what happens that night, then a FadeStep brings the morning back.
#
# `rested_flag` is set every time the party sleeps here. The steps after
# this one can use it: a scene that plays only on the first night simply
# has only_if_flag = rested_flag and skip_if_flag = its own "seen" flag.
class_name InnStep
extends CutsceneStep

# What a night costs, in Scales. Each inn has its own price.
@export var price: int = 20
@export var rested_flag: StringName = &""
