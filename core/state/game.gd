# Game: the autoload that holds the playthrough in progress.
#
# Any scene can read or change the current state:
#     Game.state.set_flag(&"met_bram")
#     Game.save(1)
# The state itself (GameState) is plain logic; this node only keeps it
# alive between scenes and counts the play time.
extends Node

const NEW_GAME_PATH := "res://data/new_game.tres"
const BATTLE_SCENE := "res://presentation/battle/battle_scene.tscn"
# Location id -> the scene that shows that place. Every scene path the
# game jumps to lives here, in one place.
const LOCATION_SCENES: Dictionary[StringName, String] = {
	&"test_field": "res://presentation/exploration/test_field.tscn",
}

var state: GameState
var saves := SaveSystem.new()
# The battle to play when the battle scene opens. Null when no battle was
# started from a map (for example when you run the battle scene by itself).
var pending_battle: BattleSetup


func _ready() -> void:
	new_game()


func _process(delta: float) -> void:
	state.play_time_seconds += delta


func new_game() -> void:
	state = GameState.from_new_game(load(NEW_GAME_PATH) as NewGameData)


func save(slot: int) -> bool:
	return saves.save_game(state, slot)


# --- Moving between scenes ------------------------------------------------

func start_battle(battle: BattleSetup) -> void:
	pending_battle = battle
	get_tree().change_scene_to_file.call_deferred(BATTLE_SCENE)


# After a battle started from a map: back to that map.
func finish_battle() -> void:
	pending_battle = null
	go_to_location(state.location)


func go_to_location(location_id: StringName) -> void:
	if not LOCATION_SCENES.has(location_id):
		push_error("Game: no scene for location '%s'." % location_id)
		return
	# A different map: the saved spot belongs to the old one, forget it.
	if location_id != state.location:
		state.has_field_position = false
	get_tree().change_scene_to_file.call_deferred(LOCATION_SCENES[location_id])


# Returns false (and keeps the current game) if the slot can't be loaded.
func load_slot(slot: int) -> bool:
	var loaded := saves.load_game(slot)
	if loaded == null:
		return false
	state = loaded
	return true
