# A map the player can walk on, with random encounters.
#
# The map only does presentation work: it moves the player and shows the
# place. Deciding WHEN a fight happens is the job of EncounterSystem (logic);
# changing scene is the job of the Game autoload.
extends Node2D

# Logical id of this place, saved in GameState.location.
@export var location_id: StringName = &""
@export var encounters: EncounterTable

var encounter_system: EncounterSystem

@onready var player: FieldPlayer = %Player
@onready var _ground: TileMapLayer = %Ground
@onready var _spawn: Marker2D = %Spawn
@onready var _camera: Camera2D = %Camera
@onready var _hint_label: Label = %HintLabel


func _ready() -> void:
	_hint_label.text = tr("UI_MOVE_HINT")
	Game.state.location = location_id
	# Coming back from a battle: stand where the fight started.
	if Game.state.has_field_position:
		player.position = Game.state.field_position
	else:
		player.position = _spawn.position
	_fit_camera_to_map()

	encounter_system = EncounterSystem.new(encounters, Game.state)
	player.stepped.connect(_on_player_stepped)


func _on_player_stepped() -> void:
	Game.state.field_position = player.position
	Game.state.has_field_position = true
	var battle := encounter_system.take_step()
	if battle != null:
		player.can_move = false
		Game.start_battle(battle)


# The camera follows the player but never shows what is outside the map.
func _fit_camera_to_map() -> void:
	var used := _ground.get_used_rect()
	var tile_size := _ground.tile_set.tile_size
	_camera.limit_left = used.position.x * tile_size.x
	_camera.limit_top = used.position.y * tile_size.y
	_camera.limit_right = used.end.x * tile_size.x
	_camera.limit_bottom = used.end.y * tile_size.y
