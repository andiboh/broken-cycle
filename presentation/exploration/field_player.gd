# The character the player walks around with on a map (free movement).
#
# It moves with the "move_*" actions of the Input Map (arrows/WASD, D-pad,
# left stick; a touch joystick can drive the same actions later) and slides
# along walls. It never asks about a specific key.
# Every STEP_LENGTH pixels actually walked it emits `stepped`: the map uses
# that to count steps for random encounters. Pushing against a wall does
# not count, because the character doesn't really move.
class_name FieldPlayer
extends CharacterBody2D

signal stepped

# One "step" = one tile (16 px), the same unit the encounter tables use.
const STEP_LENGTH := 16.0

# Cutscenes find characters by this id (see CutsceneDirector).
@export var actor_id: StringName = &"nemo"
@export var speed: float = 80.0
var can_move: bool = true

var _distance_walked: float = 0.0

@onready var _sprite: WalkSprite = %Sprite


func _ready() -> void:
	use_leader(actor_id)


# Shows the player as a party member (field_<id> in the asset registry):
# Nemo almost always, Lin alone in his shrine. Cutscenes then find the
# player by that member's id.
func use_leader(member_id: StringName) -> void:
	actor_id = member_id
	_sprite.use_asset(StringName("field_%s" % member_id))


func _physics_process(_delta: float) -> void:
	var direction := Vector2.ZERO
	if can_move:
		# get_vector reads 4 actions and returns a direction of length <= 1,
		# so moving diagonally is not faster than moving straight, and a
		# stick pushed halfway walks at half speed.
		direction = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	velocity = direction * speed

	var before := position
	move_and_slide()
	_count_steps(position.distance_to(before))


func _count_steps(distance: float) -> void:
	_distance_walked += distance
	while _distance_walked >= STEP_LENGTH:
		_distance_walked -= STEP_LENGTH
		stepped.emit()


# Cutscenes (FaceStep) turn the player without moving them.
# `direction` uses the order of WalkSprite.Facing: down, left, right, up.
func face(direction: int) -> void:
	_sprite.face(direction as WalkSprite.Facing)
