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
# More than 0 = the thing also gives off light that breathes with the glint:
# impossible to miss in a dark place. The number is the radius in pixels.
@export var light_radius: float = 0.0
@export var light_color: Color = Color(1, 0.9, 0.6)
@export var cutscenes: Array[CutsceneData] = []
@export var appears_if_flag: StringName = &""
@export var gone_if_flag: StringName = &""

# How bright the glint is now, 0 to 1: it moves the picture and its light together.
var glow: float = 1.0:
	set(value):
		glow = value
		if _sprite != null:
			_sprite.modulate.a = value
		if _light != null:
			_light.energy = LIGHT_ENERGY * value

const LIGHT_ENERGY := 1.6

var _sprite: Sprite2D
var _light: PointLight2D


func _ready() -> void:
	if sprite_id != &"":
		_sprite = Sprite2D.new()
		_sprite.texture = AssetRegistry.get_asset(sprite_id) as Texture2D
		add_child(_sprite)
		if light_radius > 0.0:
			_add_light()
		if glints:
			var tween := create_tween().set_loops()
			tween.tween_property(self, "glow", 0.35, 0.8)
			tween.tween_property(self, "glow", 1.0, 0.8)


func _add_light() -> void:
	_light = SoftLight.make(light_radius, light_color)
	_light.energy = LIGHT_ENERGY
	add_child(_light)
	# Unshaded = the picture keeps its own colours, whatever the darkness of
	# the map (CanvasModulate) does to everything around it.
	var own_light := CanvasItemMaterial.new()
	own_light.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_sprite.material = own_light
	_sprite.scale = Vector2(2, 2)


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
