# Something on the map you examine with "interact": a glint on the ground,
# a chest, a sign, an altar. Examining it plays a cutscene, so what happens
# is pure data (a line of text, a gift, a flag...).
#
# Like an NPC's dialogues, `cutscenes` is a list: the first one whose story
# conditions hold is played. With gone_if_flag the thing disappears for
# good once the story says so (the fragment, once picked up).
class_name FieldInteractable
extends Area2D

# Cutscenes find things on the map by this id (ShowActorStep can hide it).
@export var actor_id: StringName = &""
# Empty = invisible (a spot on a wall, a sign painted on the map).
@export var sprite_id: StringName = &""
# true = the picture fades in and out gently, to catch the eye.
@export var glints: bool = false
@export var cutscenes: Array[CutsceneData] = []
@export var appears_if_flag: StringName = &""
@export var gone_if_flag: StringName = &""

var _sprite: Sprite2D


func _ready() -> void:
	if sprite_id != &"":
		_sprite = Sprite2D.new()
		_sprite.texture = AssetRegistry.get_asset(sprite_id) as Texture2D
		add_child(_sprite)
		if glints:
			var tween := create_tween().set_loops()
			tween.tween_property(_sprite, "modulate:a", 0.35, 0.8)
			tween.tween_property(_sprite, "modulate:a", 1.0, 0.8)


func get_cutscene(state: GameState) -> CutsceneData:
	for cutscene in cutscenes:
		if cutscene != null and cutscene.is_available(state):
			return cutscene
	return null


func is_in_reach(body: Node2D) -> bool:
	return is_present() and overlaps_body(body)


func should_be_present(state: GameState) -> bool:
	if appears_if_flag != &"" and not state.has_flag(appears_if_flag):
		return false
	if gone_if_flag != &"" and state.has_flag(gone_if_flag):
		return false
	return true


# Same as FieldNpc: an absent thing is hidden and out of the physics world.
func set_present(present: bool) -> void:
	visible = present
	process_mode = Node.PROCESS_MODE_INHERIT if present else Node.PROCESS_MODE_DISABLED


func is_present() -> bool:
	return visible and process_mode != Node.PROCESS_MODE_DISABLED
