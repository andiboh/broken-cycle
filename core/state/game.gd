# Game: the autoload that holds the playthrough in progress.
#
# Any scene can read or change the current state:
#     Game.state.set_flag(&"met_bram")
#     Game.save(1)
# The state itself (GameState) is plain logic; this node only keeps it
# alive between scenes and counts the play time.
extends Node

const NEW_GAME_PATH := "res://data/new_game.tres"

var state: GameState
var saves := SaveSystem.new()


func _ready() -> void:
	new_game()


func _process(delta: float) -> void:
	state.play_time_seconds += delta


func new_game() -> void:
	state = GameState.from_new_game(load(NEW_GAME_PATH) as NewGameData)


func save(slot: int) -> bool:
	return saves.save_game(state, slot)


# Returns false (and keeps the current game) if the slot can't be loaded.
func load_slot(slot: int) -> bool:
	var loaded := saves.load_game(slot)
	if loaded == null:
		return false
	state = loaded
	return true
