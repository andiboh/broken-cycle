# Someone (or something) on the map you can talk to.
#
# It blocks the way like a rock, and when the player stands close enough
# (inside TalkArea) and presses "interact", the map asks it what to say.
# What it says is pure data: a list of DialogueData, the first one whose
# story conditions hold is used.
class_name FieldNpc
extends StaticBody2D

# Cutscenes find characters by this id (see CutsceneDirector).
@export var actor_id: StringName = &""
@export var sprite_id: StringName = &"placeholder"
@export var dialogues: Array[DialogueData] = []

@onready var _sprite: Sprite2D = %Sprite
@onready var _talk_area: Area2D = %TalkArea


func _ready() -> void:
	_sprite.texture = AssetRegistry.get_asset(sprite_id) as Texture2D


func is_in_reach(body: Node2D) -> bool:
	return _talk_area.overlaps_body(body)


func get_dialogue(state: GameState) -> DialogueData:
	return DialogueData.pick(dialogues, state)
