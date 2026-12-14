# A map the player can walk on, with random encounters.
#
# The map only does presentation work: it moves the player and shows the
# place. Deciding WHEN a fight happens is the job of EncounterSystem (logic),
# the order of dialogue lines and cutscene steps is the job of
# DialogueRunner and CutsceneRunner (logic), and changing scene is the job
# of the Game autoload.
extends Node2D

const TouchControlsScene := preload("res://presentation/touch/touch_controls.tscn")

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

@onready var player: FieldPlayer = %Player
@onready var _ground: TileMapLayer = %Ground
@onready var _spawn: Marker2D = %Spawn
@onready var _camera: Camera2D = %Camera
@onready var _hint_label: Label = %HintLabel
@onready var _dialogue_box: DialogueBox = %DialogueBox
@onready var _director: CutsceneDirector = %CutsceneDirector
@onready var _pause_menu: PauseMenu = %PauseMenu


func _ready() -> void:
	_hint_label.text = tr("UI_MOVE_HINT")
	# Phones and tablets get the on-screen controls instead of the
	# keyboard hint. Every map gets them from here, so no map can forget.
	if TouchControls.are_wanted():
		add_touch_controls()
	# Coming back from a battle (or a loaded save): stand where you were.
	if Game.state.has_field_position:
		player.position = Game.state.field_position
	else:
		player.position = _spawn.position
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

	# Characters that the story has not brought here yet (or has taken
	# away) are not on the map.
	for npc in find_children("*", "FieldNpc", true, false):
		npc.set_present(npc.should_be_present(Game.state))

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


func _play_enter_cutscene() -> void:
	for cutscene in enter_cutscenes:
		if cutscene != null and cutscene.is_available(Game.state):
			play_cutscene(cutscene)
			return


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


# Starts the NPC's dialogue and stops the player while it runs.
func talk_to(npc: FieldNpc) -> void:
	if dialogue_runner.start(npc.get_dialogue(Game.state)):
		player.can_move = false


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
	player.can_move = true


func _is_busy() -> bool:
	return dialogue_runner.is_running() or cutscene_runner.is_running() or _pause_menu.is_open()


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
