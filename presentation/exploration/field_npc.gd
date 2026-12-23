# Someone (or something) on the map you can talk to.
#
# It blocks the way like a rock, and when the player stands close enough
# (inside TalkArea) and presses "interact", the map asks it what to say.
# What it says is pure data: a list of DialogueData, the first one whose
# story conditions hold is used. Someone who must DO something when you
# talk to them (a merchant opening the shop) has `cutscenes` too: an
# available cutscene comes before the dialogues.
class_name FieldNpc
extends StaticBody2D

# Cutscenes find characters by this id (see CutsceneDirector).
@export var actor_id: StringName = &""
@export var sprite_id: StringName = &"placeholder"
# Where the character looks when the map opens.
@export var starts_facing: WalkSprite.Facing = WalkSprite.Facing.DOWN
@export var dialogues: Array[DialogueData] = []
# Played instead of a dialogue when one of them is available (first wins).
@export var cutscenes: Array[CutsceneData] = []
# Whether the character is on the map at all depends on the story:
#   appears_if_flag = &"feast_attacked" -> there only after the attack
#   gone_if_flag    = &"bram_joined"    -> gone once Bram joined the party
# Empty = no condition. The map checks these when it opens; a cutscene can
# also make the character appear or disappear (ShowActorStep).
@export var appears_if_flag: StringName = &""
@export var gone_if_flag: StringName = &""

@onready var _sprite: WalkSprite = %Sprite
@onready var _talk_area: Area2D = %TalkArea


func _ready() -> void:
	_sprite.use_asset(sprite_id)
	_sprite.face(starts_facing)


func is_in_reach(body: Node2D) -> bool:
	return is_present() and _talk_area.overlaps_body(body)


func get_dialogue(state: GameState) -> DialogueData:
	return DialogueData.pick(dialogues, state)


func get_cutscene(state: GameState) -> CutsceneData:
	for cutscene in cutscenes:
		if cutscene != null and cutscene.is_available(state):
			return cutscene
	return null


func should_be_present(state: GameState) -> bool:
	if appears_if_flag != &"" and not state.has_flag(appears_if_flag):
		return false
	if gone_if_flag != &"" and state.has_flag(gone_if_flag):
		return false
	return true


# An absent character is hidden AND taken out of the game world: no
# collision (process_mode DISABLED removes it from physics), no talking.
func set_present(present: bool) -> void:
	visible = present
	process_mode = Node.PROCESS_MODE_INHERIT if present else Node.PROCESS_MODE_DISABLED


func is_present() -> bool:
	return visible and process_mode != Node.PROCESS_MODE_DISABLED


# Cutscenes (FaceStep) turn the character without moving them.
# `direction` uses the order of WalkSprite.Facing: down, left, right, up.
func face(direction: int) -> void:
	_sprite.face(direction as WalkSprite.Facing)
