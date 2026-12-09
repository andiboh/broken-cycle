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
const GAME_OVER_SCENE := "res://presentation/game_over/game_over_screen.tscn"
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
# A cutscene paused by a battle, and the step that started that battle.
# The map picks it up again when the battle is over.
var paused_cutscene: CutsceneData
var paused_cutscene_step: int = -1
# All characters, enemies and skills, to build the team for a battle.
var database: GameDatabase


func _ready() -> void:
	database = GameDatabase.load_from()
	new_game()


func _process(delta: float) -> void:
	state.play_time_seconds += delta


func new_game() -> void:
	state = GameState.from_new_game(load(NEW_GAME_PATH) as NewGameData)


func save(slot: int) -> bool:
	return saves.save_game(state, slot)


# --- Moving between scenes ------------------------------------------------

# `cutscene` and `step` are given when a cutscene starts the battle, so it
# can go on afterwards.
func start_battle(battle: BattleSetup, cutscene: CutsceneData = null, step: int = -1) -> void:
	pending_battle = battle
	paused_cutscene = cutscene
	paused_cutscene_step = step
	get_tree().change_scene_to_file.call_deferred(BATTLE_SCENE)


# The battle screen calls this when the player presses Continue.
#   defeat              -> Game Over (the state is untouched, so a retry
#                          starts exactly like the first try)
#   victory / scripted  -> keep the HP, back to the map
func finish_battle(battle: Battle) -> void:
	if battle.result == Battle.Result.DEFEAT:
		get_tree().change_scene_to_file.call_deferred(GAME_OVER_SCENE)
		return
	BattleParty.store_hp(battle, state)
	pending_battle = null
	go_to_location(state.location)


# From the Game Over screen: the same battle again.
func retry_battle() -> void:
	get_tree().change_scene_to_file.call_deferred(BATTLE_SCENE)


# The map calls this after picking the paused cutscene up again, so it
# can't play twice.
func clear_paused_cutscene() -> void:
	paused_cutscene = null
	paused_cutscene_step = -1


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
