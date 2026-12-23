# FragmentRules: what transformation fragments do.
#
# Rules decided with Andrea (19 Dec 2026):
#   - Bosses drop fragments into the PARTY's bag (GameState): normal ones
#     from story bosses, rare "pure" ones from secret bosses.
#   - In their own shrine, a chosen one OFFERS fragments to their dragon,
#     who purifies them: from then on they belong to that member.
#   - The FIRST fragment a member offers gives birth to the dragon form
#     (shrine level 1, the form lasts the base 3 turns) and fills the form
#     bar, so the new form can be tried in the very next battle.
#   - Every fragment after that climbs one step of a ladder of 5:
#       step 1: +1 turn   step 2: +1 turn   step 3: first skin (later)
#       step 4: +1 turn   step 5: final skin +1 turn (needs a PURE fragment)
#     The turns of each step are in the balance file
#     (GameBalance.fragment_step_extra_turns); skins are not made yet.
#   - Shrine trials give POWER (stats and skills of the form), fragments
#     give DURATION (and skins): each thing has one job.
#
# Plain logic with static functions: no nodes, easy to test.
class_name FragmentRules
extends RefCounted

enum Kind { NONE, NORMAL, PURE }

# Offerings a member can make in all: the one that unlocks the form plus
# the 5 steps of the ladder.
const MAX_OFFERINGS := 6


# Which kind of fragment the member's dragon asks for next.
# NONE = the ladder is complete.
static func next_kind(member: PartyMemberState) -> Kind:
	if member.offered_fragments >= MAX_OFFERINGS:
		return Kind.NONE
	# The last step of the ladder needs a pure fragment.
	if member.offered_fragments == MAX_OFFERINGS - 1:
		return Kind.PURE
	return Kind.NORMAL


static func can_offer(state: GameState, member_id: StringName) -> bool:
	var member := state.find_member(member_id)
	if member == null:
		return false
	match next_kind(member):
		Kind.NORMAL:
			return state.transformation_fragments > 0
		Kind.PURE:
			return state.pure_fragments > 0
	return false


# Moves one fragment from the party's bag to the member. The first one
# gives birth to the dragon form. Returns false if there is nothing to
# offer (no fragment of the right kind, or the ladder is complete).
static func offer(state: GameState, member_id: StringName) -> bool:
	if not can_offer(state, member_id):
		return false
	var member := state.find_member(member_id)
	if next_kind(member) == Kind.PURE:
		state.pure_fragments -= 1
	else:
		state.transformation_fragments -= 1
	member.offered_fragments += 1
	if member.offered_fragments == 1:
		member.shrine_level = maxi(member.shrine_level, 1)
		member.transformation_charge = GameBalance.current().transformation_bar_max
	return true


# The turns added to the form by the fragments offered so far. The first
# offering only unlocks the form, so the steps start from the second.
static func extra_turns(offered_fragments: int, balance: GameBalance) -> int:
	var turns := 0
	var steps := offered_fragments - 1
	for i in mini(steps, balance.fragment_step_extra_turns.size()):
		turns += balance.fragment_step_extra_turns[i]
	return turns
