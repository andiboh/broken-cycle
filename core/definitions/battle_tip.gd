# One explanation of the battle tutorial (decided with Andrea, 14 Dec 2026:
# the "mixed" style). The battle stops for a moment and shows:
#   - a line said by a character, in their own voice
#     (Lin: "Hit it until it staggers!")
#   - under it, a short box with the real rule, two lines at most.
#
# Every tip is shown ONCE in the whole playthrough, the first time it is
# needed: the game remembers it with the story flag "tip_<id>".
class_name BattleTip
extends Resource

# WHEN the tip appears:
#   PARTY_TURN   at the start of a party turn: the `on_turn`-th turn of the
#                party in this battle (1 = the first one). With `actor_id`,
#                the `on_turn`-th turn of THAT character (1 = Nemo's first).
#   RESISTED_HIT a party member's attack was resisted.
#   GUARD_BROKEN the party broke an enemy's guard (the BREACH opened).
# Tips about something that happened (resisted, guard broken) wait for the
# next party turn, so they never cut an animation in half.
enum Trigger { PARTY_TURN, RESISTED_HIT, GUARD_BROKEN }

@export var id: StringName = &""
@export var trigger: Trigger = Trigger.PARTY_TURN
@export var on_turn: int = 1
# Empty = any party member.
@export var actor_id: StringName = &""
# Who says the line (a localization key such as "CHAR_LIN_NAME"), and the
# line itself. Both empty = only the rule box.
@export var speaker_key: String = ""
@export var line_key: String = ""
# The rule, in plain words (localization key).
@export var rule_key: String = ""


func seen_flag() -> StringName:
	return StringName("tip_%s" % id)
