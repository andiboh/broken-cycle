# A map the player can walk on, with random encounters.
#
# The map only does presentation work: it moves the player and shows the
# place. Deciding WHEN a fight happens is the job of EncounterSystem (logic),
# the order of dialogue lines and cutscene steps is the job of
# DialogueRunner and CutsceneRunner (logic), and changing scene is the job
# of the Game autoload.
extends Node2D

const TouchControlsScene := preload("res://presentation/touch/touch_controls.tscn")
# The fade when walking through an exit, and when the next map appears.
const EXIT_FADE_SECONDS := 0.35
# Exits ignore the player for this long after the map opens: if the player
# appears inside an exit, they must step out and back in to use it.
const EXIT_GRACE_SECONDS := 0.3
# How long the list of the controls stays on the screen.
const CONTROLS_HINT_SECONDS := 5.0

# Logical id of this place, saved in GameState.location.
@export var location_id: StringName = &""
@export var encounters: EncounterTable
# Cutscenes that start by themselves when the map opens (Nemo waking up in
# the cave). The first one whose story conditions hold plays; give it
# blocked_by_flag + flag_on_finish so it plays only once.
@export var enter_cutscenes: Array[CutsceneData] = []

var encounter_system: EncounterSystem
var dialogue_runner: DialogueRunner
var cutscene_runner: CutsceneRunner
# Joystick + Interact/Menu buttons. Null on a PC without touch screen.
var touch_controls: TouchControls
# false for a moment after the map opens (see EXIT_GRACE_SECONDS).
var exits_ready: bool = false
# true from the moment the player walks into an exit, or into a random
# fight, until the map changes.
var is_leaving: bool = false

@onready var player: FieldPlayer = %Player
@onready var _ground: TileMapLayer = %Ground
@onready var _spawn: Marker2D = %Spawn
@onready var _camera: Camera2D = %Camera
@onready var _hint_label: Label = %HintLabel
@onready var _dialogue_box: DialogueBox = %DialogueBox
@onready var _director: CutsceneDirector = %CutsceneDirector
@onready var _pause_menu: PauseMenu = %PauseMenu


func _ready() -> void:
	_show_controls_hint()
	# Phones and tablets get the on-screen controls instead of the
	# keyboard hint. Every map gets them from here, so no map can forget.
	if TouchControls.are_wanted():
		add_touch_controls()
	# Nemo, or the member walking alone in a shrine trial.
	player.use_leader(Game.state.field_leader())
	_place_player()
	# Tells the game where we are; a new place also writes the autosave.
	Game.enter_location(location_id, player.position)
	_fit_camera_to_map()

	encounter_system = EncounterSystem.new(encounters, Game.state)
	player.stepped.connect(_on_player_stepped)

	dialogue_runner = DialogueRunner.new(Game.state)
	_dialogue_box.attach(dialogue_runner)
	dialogue_runner.dialogue_finished.connect(_on_dialogue_finished)

	cutscene_runner = CutsceneRunner.new(Game.state)
	_director.setup(cutscene_runner, dialogue_runner, self, _camera)
	cutscene_runner.cutscene_finished.connect(_on_cutscene_finished)
	for trigger in find_children("*", "CutsceneTrigger", true, false):
		trigger.player_entered.connect(play_cutscene)

	_pause_menu.closed.connect(_on_pause_menu_closed)

	for exit in find_children("*", "MapExit", true, false):
		exit.player_entered.connect(_on_exit_entered)
	get_tree().create_timer(EXIT_GRACE_SECONDS).timeout.connect(func(): exits_ready = true)
	# Arrived through an exit (or a scene's trip): the picture fades in.
	if Game.arrive_with_fade:
		_director.screen_fade.fade(true, 0.0)
		_director.screen_fade.fade(false, EXIT_FADE_SECONDS)
	Game.clear_arrival()

	# Characters and things that the story has not brought here yet (or
	# has taken away) are not on the map.
	for npc in find_children("*", "FieldNpc", true, false):
		npc.set_present(npc.should_be_present(Game.state))
	for thing in find_children("*", "FieldInteractable", true, false):
		thing.set_present(thing.should_be_present(Game.state))

	# Back from a battle that a cutscene started: the scene goes on.
	if Game.paused_cutscene != null:
		var cutscene := Game.paused_cutscene
		var next_step := Game.paused_cutscene_step + 1
		Game.clear_paused_cutscene()
		if cutscene_runner.resume(cutscene, next_step):
			player.can_move = false
	else:
		# Deferred: the whole map must be ready before a scene moves things.
		_play_enter_cutscene.call_deferred()


# Where the player stands when the map opens:
#   1. arrived through an exit or a scene's trip -> at the named MapEntry
#   2. back from a battle, or a loaded save      -> exactly where they were
#   3. otherwise (a new game)                     -> at the Spawn marker
func _place_player() -> void:
	var entry := find_entry(Game.arrival_entry)
	if Game.arrival_entry != &"" and entry == null:
		push_warning("Map '%s': no MapEntry '%s', using the spawn point." % [location_id, Game.arrival_entry])
	if entry != null:
		player.position = entry.position
		player.face(entry.facing)
	elif Game.state.has_field_position:
		player.position = Game.state.field_position
	else:
		player.position = _spawn.position


func find_entry(entry_id: StringName) -> MapEntry:
	if entry_id == &"":
		return null
	for entry in find_children("*", "MapEntry", true, false):
		if entry.entry_id == entry_id:
			return entry
	return null


# A member goes on alone (SoloStep), or the party is together again.
# The player takes the look of that member; with `take_place_of` it also
# steps into the place of that actor, who leaves the map.
func lead_with(member_id: StringName, take_place_of: StringName = &"") -> void:
	if not Game.state.set_solo(member_id):
		push_warning("Map '%s': '%s' is not in the party." % [location_id, member_id])
		return
	player.use_leader(Game.state.field_leader())
	if take_place_of == &"":
		return
	var actor := _director.find_actor(take_place_of)
	if actor == null:
		push_warning("Map '%s': no actor '%s' to take the place of." % [location_id, take_place_of])
		return
	player.position = actor.position
	if actor.has_method(&"set_present"):
		actor.set_present(false)
	else:
		actor.visible = false


func _on_exit_entered(exit: MapExit) -> void:
	if not exits_ready or _is_busy():
		return
	if not exit.is_open(Game.state):
		# Closed: its scene (if any) says why, usually with a step back.
		if exit.closed_cutscene != null:
			play_cutscene(exit.closed_cutscene)
		return
	leave_through(exit)


# Walks out of the map: the player stops, the screen goes dark, then Game
# opens the other map (which writes the automatic save).
func leave_through(exit: MapExit) -> void:
	is_leaving = true
	player.can_move = false
	_director.screen_fade.fade(true, EXIT_FADE_SECONDS)
	await _director.screen_fade.fade_finished
	if not Game.travel_to(exit.target_location, exit.target_entry):
		# A mistake in the data: stay here rather than get stuck in the dark.
		is_leaving = false
		player.can_move = true
		_director.screen_fade.fade(false, EXIT_FADE_SECONDS)


func _play_enter_cutscene() -> void:
	for cutscene in enter_cutscenes:
		if cutscene != null and cutscene.is_available(Game.state):
			play_cutscene(cutscene)
			return


# The list of the controls: there when a map opens, then it fades away and
# leaves the view free.
func _show_controls_hint() -> void:
	_hint_label.text = tr("UI_MOVE_HINT")
	var tween := create_tween()
	tween.tween_interval(CONTROLS_HINT_SECONDS)
	tween.tween_property(_hint_label, "modulate:a", 0.0, 1.0)


func add_touch_controls() -> void:
	if touch_controls != null:
		return
	touch_controls = TouchControlsScene.instantiate()
	add_child(touch_controls)
	_hint_label.visible = false


# The touch controls show only when the player can walk: never during a
# dialogue (a tap on the box goes on), a cutscene or the pause menu.
func _process(_delta: float) -> void:
	if touch_controls != null:
		touch_controls.set_active(player.can_move and not _is_busy())


func _unhandled_input(event: InputEvent) -> void:
	if _is_busy():
		return
	if event.is_action_pressed(&"menu"):
		get_viewport().set_input_as_handled()
		open_pause_menu()
		return
	if not event.is_action_pressed(&"interact"):
		return
	var npc := _npc_in_reach()
	if npc != null:
		get_viewport().set_input_as_handled()
		talk_to(npc)
		return
	var thing := _interactable_in_reach()
	if thing != null:
		get_viewport().set_input_as_handled()
		examine(thing)


# Starts the NPC's dialogue and stops the player while it runs. An NPC
# with a cutscene (a merchant) plays that instead.
func talk_to(npc: FieldNpc) -> void:
	var cutscene := npc.get_cutscene(Game.state)
	if cutscene != null:
		play_cutscene(cutscene)
		return
	if dialogue_runner.start(npc.get_dialogue(Game.state)):
		player.can_move = false


# Examining something on the map plays its cutscene (if one is available).
func examine(thing: FieldInteractable) -> void:
	var cutscene := thing.get_cutscene(Game.state)
	if cutscene != null:
		play_cutscene(cutscene)


# Plays a cutscene (if its story conditions allow it) and stops the player.
func play_cutscene(cutscene: CutsceneData) -> void:
	if not _is_busy() and cutscene_runner.start(cutscene):
		player.can_move = false


# The pause menu opens only when nothing else is going on: never during a
# dialogue or a cutscene (and there is no map at all during a battle).
# That is what makes "save anywhere, but not in battle or in a scene" true.
func open_pause_menu() -> void:
	if _is_busy():
		return
	player.can_move = false
	_pause_menu.open(player.position)


func _on_pause_menu_closed() -> void:
	player.can_move = true


func _on_dialogue_finished(_dialogue: DialogueData) -> void:
	# A dialogue inside a cutscene: the scene is not over yet.
	player.can_move = not cutscene_runner.is_running()


func _on_cutscene_finished(_cutscene: CutsceneData) -> void:
	# A scene that ends with a trip leaves the player still: the map is
	# about to change.
	player.can_move = not _director.is_travelling


func _is_busy() -> bool:
	return is_leaving or _director.is_travelling or dialogue_runner.is_running() or cutscene_runner.is_running() \
		or _pause_menu.is_open()


func _interactable_in_reach() -> FieldInteractable:
	for thing in find_children("*", "FieldInteractable", true, false):
		if thing.is_in_reach(player):
			return thing
	return null


func _npc_in_reach() -> FieldNpc:
	for npc in find_children("*", "FieldNpc", true, false):
		if npc.is_in_reach(player):
			return npc
	return null


func _on_player_stepped() -> void:
	Game.state.field_position = player.position
	Game.state.has_field_position = true
	var battle := encounter_system.take_step()
	if battle != null:
		_enter_random_battle(battle)


# is_leaving keeps the menu, the exits and everything else quiet while the
# picture dissolves.
func _enter_random_battle(battle: BattleSetup) -> void:
	is_leaving = true
	player.can_move = false
	var transition := BattleTransition.new()
	add_child(transition)
	await transition.play()
	Game.start_battle(battle)


# The camera follows the player but never shows what is outside the map.
func _fit_camera_to_map() -> void:
	var used := _ground.get_used_rect()
	var tile_size := _ground.tile_set.tile_size
	_camera.limit_left = used.position.x * tile_size.x
	_camera.limit_top = used.position.y * tile_size.y
	_camera.limit_right = used.end.x * tile_size.x
	_camera.limit_bottom = used.end.y * tile_size.y
