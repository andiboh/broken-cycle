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
const NARRATION_SCENE := "res://presentation/narration/narration_screen.tscn"
const GAME_OVER_SCENE := "res://presentation/game_over/game_over_screen.tscn"
# Location id -> the scene that shows that place. Every scene path the
# game jumps to lives here, in one place.
const LOCATION_SCENES: Dictionary[StringName, String] = {
	&"test_field": "res://presentation/exploration/test_field.tscn",
	&"test_clearing": "res://presentation/exploration/test_clearing.tscn",
	# Chapter I. The game starts in the cave where Nemo wakes up.
	&"nameless_cave": "res://presentation/exploration/maps/nameless_cave.tscn",
	# The small meadow between the cave and the village: no fights there.
	&"cave_meadow": "res://presentation/exploration/maps/cave_meadow.tscn",
	# Brenna, the village of Bram and Lin, and their house.
	&"brenna": "res://presentation/exploration/maps/brenna.tscn",
	&"brenna_brothers_house": "res://presentation/exploration/maps/brenna_brothers_house.tscn",
	# The open area between Brenna and the next town: two maps with
	# random encounters.
	&"brenna_woods": "res://presentation/exploration/maps/brenna_woods.tscn",
	&"hollen_hills": "res://presentation/exploration/maps/hollen_hills.tscn",
	# Hollen, the town past the hills: shops, an inn and the monument to
	# the failed cycle.
	&"hollen": "res://presentation/exploration/maps/hollen.tscn",
	# The Whispering Tunnel, the only way from Hollen to the Wind shrine:
	# two stretches of tunnel and the great hall where the boss waits.
	&"whispering_tunnel_1": "res://presentation/exploration/maps/whispering_tunnel_1.tscn",
	&"whispering_tunnel_2": "res://presentation/exploration/maps/whispering_tunnel_2.tscn",
	&"whispering_tunnel_hall": "res://presentation/exploration/maps/whispering_tunnel_hall.tscn",
	# The Nest of Winds, Lin's shrine, in the open on top of the ridge.
	&"nest_of_winds": "res://presentation/exploration/maps/nest_of_winds.tscn",
}
const TITLE_SCENE := "res://presentation/title/title_screen.tscn"

var state: GameState
# Slot 0 is the automatic save, written when entering a new place.
const AUTOSAVE_SLOT := 0
# The slots the player saves in by hand, from the pause menu
# (decided with Andrea, 11 Dec 2026: 3 slots + the automatic one).
const MANUAL_SLOTS: Array[int] = [1, 2, 3]

var saves := SaveSystem.new()
# Device settings (see GameSettings): not part of any save slot.
var settings := GameSettings.new()
# The slot written most recently (by hand or automatically): Game Over's
# "Load last save" uses it.
var last_save_slot: int = AUTOSAVE_SLOT
# Tests turn this off, so they never write real save files.
var autosave_enabled: bool = true
# Tests turn this off too, so a trip between maps doesn't really replace
# the running scene; the map that WOULD open is kept in requested_scene.
var scene_changes_enabled: bool = true
var requested_scene: String = ""
# The battle to play when the battle scene opens. Null when no battle was
# started from a map (for example when you run the battle scene by itself).
var pending_battle: BattleSetup
# A cutscene paused by a battle, and the step that started that battle.
# The map picks it up again when the battle is over.
var paused_cutscene: CutsceneData
var paused_cutscene_step: int = -1
# The narration to show when the narration screen opens (see play_narration).
var pending_narration: NarrationData
# Set by travel_to: the MapEntry where the player appears on the next map,
# and whether that map should open with a fade from black. The map reads
# them when it opens and clears them. Not saved: a save always stores the
# exact spot instead.
var arrival_entry: StringName = &""
var arrive_with_fade: bool = false
# All characters, enemies and skills, to build the team for a battle.
var database: GameDatabase


func _ready() -> void:
	database = GameDatabase.load_from()
	settings.load_file()
	new_game()


func _process(delta: float) -> void:
	state.play_time_seconds += delta


func new_game() -> void:
	state = GameState.from_new_game(load(NEW_GAME_PATH) as NewGameData)


func save(slot: int) -> bool:
	var saved := saves.save_game(state, slot)
	if saved:
		last_save_slot = slot
	return saved


# The pause menu's Save. Saving is allowed anywhere on a map, never in
# battle or during a scene: the menu only opens on a map when nothing is
# running, so that rule is kept by WHERE the menu can open.
# The player's spot is stored too, so loading puts them back right there.
func save_on_map(slot: int, player_position: Vector2) -> bool:
	state.field_position = player_position
	state.has_field_position = true
	return save(slot)


# The title screen's "New game".
func start_new_game() -> void:
	pending_battle = null
	clear_paused_cutscene()
	clear_arrival()
	new_game()
	var prologue := (load(NEW_GAME_PATH) as NewGameData).prologue
	if prologue != null:
		play_narration(prologue)
	else:
		go_to_location(state.location)


# The title screen's "Load" (and Game Over's "Load last save").
# Returns false (and stays where it is) if the slot can't be loaded.
func continue_from(slot: int) -> bool:
	pending_battle = null
	clear_paused_cutscene()
	clear_arrival()
	if not load_slot(slot):
		return false
	last_save_slot = slot
	go_to_location(state.location)
	return true


# Every map calls this when it opens. Entering a DIFFERENT place than the
# current one writes the automatic save (a safety net for players who
# forget to save). Coming back from a battle to the same map does not.
func enter_location(location_id: StringName, player_position: Vector2) -> void:
	var is_new_place := location_id != state.location or not saves.has_save(AUTOSAVE_SLOT)
	state.location = location_id
	if is_new_place and autosave_enabled:
		state.field_position = player_position
		state.has_field_position = true
		save(AUTOSAVE_SLOT)


# The touch controls call this the first time the player uses the
# joystick: the "where to touch" hint is never shown again on this device.
func mark_touch_hint_seen() -> void:
	if settings.touch_hint_seen:
		return
	settings.touch_hint_seen = true
	settings.save_file()


# --- Moving between scenes ------------------------------------------------

# `cutscene` and `step` are given when a cutscene starts the battle, so it
# can go on afterwards.
func start_battle(battle: BattleSetup, cutscene: CutsceneData = null, step: int = -1) -> void:
	pending_battle = battle
	paused_cutscene = cutscene
	paused_cutscene_step = step
	# Tests switch scene changes off: the battle that WOULD open is kept in
	# pending_battle and requested_scene, and the test plays it by itself.
	requested_scene = BATTLE_SCENE
	if scene_changes_enabled:
		get_tree().change_scene_to_file.call_deferred(BATTLE_SCENE)


# Retry on Game Over only for story battles (started by a cutscene, which
# is how bosses start too). Random encounters send you back to the last
# save, so exploring keeps its weight. (Decided with Andrea, 10 Dec 2026.)
func can_retry() -> bool:
	return pending_battle != null and paused_cutscene != null


# From the Game Over screen: back to the last save (manual or automatic).
func load_last_save() -> void:
	if not continue_from(last_save_slot):
		# No save at all (should not happen thanks to the autosave):
		# back to the title screen.
		new_game()
		get_tree().change_scene_to_file.call_deferred(TITLE_SCENE)


# The battle screen calls this once, when a battle started from the game
# is won, to show the rewards on the results panel:
#     {"experience": [...see BattleParty.award_experience...],
#      "loot": {...see BattleParty.award_loot...}}
func reward_victory(battle: Battle) -> Dictionary:
	var experience: Array[Dictionary] = []
	if battle.result == Battle.Result.VICTORY:
		experience = BattleParty.award_experience(battle, state, database)
	# award_loot gives nothing by itself if the battle was not won.
	return {"experience": experience, "loot": BattleParty.award_loot(battle, state, database)}


# The battle screen calls this when the player presses Continue.
#   defeat              -> Game Over (the state is untouched, so a retry
#                          starts exactly like the first try)
#   victory / scripted  -> keep the HP, the transformation bars and the
#                          used items, back to the map
func finish_battle(battle: Battle) -> void:
	if battle.result == Battle.Result.DEFEAT:
		get_tree().change_scene_to_file.call_deferred(GAME_OVER_SCENE)
		return
	BattleParty.store_hp(battle, state)
	BattleParty.store_transformation(battle, state)
	BattleParty.store_used_items(battle, state)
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


# Walking through a MapExit, or a GoToLocationStep at the end of a scene:
# open another map, with the player at the named MapEntry. Entering a new
# place writes the automatic save (see enter_location), so every trip
# between maps leaves a safe point behind.
# Returns false (and goes nowhere) if the place has no scene.
func travel_to(location_id: StringName, entry_id: StringName) -> bool:
	if not LOCATION_SCENES.has(location_id):
		push_error("Game: no scene for location '%s'." % location_id)
		return false
	arrival_entry = entry_id
	arrive_with_fade = true
	go_to_location(location_id)
	return true


# Opens the narration screen: the prologue, the end of a chapter.
func play_narration(narration: NarrationData) -> void:
	pending_narration = narration
	requested_scene = NARRATION_SCENE
	if scene_changes_enabled:
		get_tree().change_scene_to_file.call_deferred(NARRATION_SCENE)


# The narration screen calls this after the last page (or when skipped).
func finish_narration(narration: NarrationData) -> void:
	pending_narration = null
	if narration != null and narration.next == NarrationData.Next.TITLE:
		requested_scene = TITLE_SCENE
		if scene_changes_enabled:
			get_tree().change_scene_to_file.call_deferred(TITLE_SCENE)
		return
	go_to_location(state.location)


# A scene closes the chapter: the automatic save remembers it, so loading
# puts the party where the chapter ended instead of before the last fight.
func end_chapter(narration: NarrationData, player_position: Vector2) -> void:
	if autosave_enabled:
		save_on_map(AUTOSAVE_SLOT, player_position)
	play_narration(narration)


# The map calls this once it has used the arrival data.
func clear_arrival() -> void:
	arrival_entry = &""
	arrive_with_fade = false


func go_to_location(location_id: StringName) -> void:
	if not LOCATION_SCENES.has(location_id):
		push_error("Game: no scene for location '%s'." % location_id)
		return
	# A different map: the saved spot belongs to the old one, forget it.
	if location_id != state.location:
		state.has_field_position = false
	requested_scene = LOCATION_SCENES[location_id]
	if scene_changes_enabled:
		get_tree().change_scene_to_file.call_deferred(requested_scene)


# Returns false (and keeps the current game) if the slot can't be loaded.
func load_slot(slot: int) -> bool:
	var loaded := saves.load_game(slot)
	if loaded == null:
		return false
	state = loaded
	return true
