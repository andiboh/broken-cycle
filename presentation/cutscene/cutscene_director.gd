# CutsceneDirector: does on screen the steps that a CutsceneRunner (logic)
# asks for, then tells the runner when each step is over.
#
#   MoveStep      -> slides a character with a Tween
#   WaitStep      -> waits with a timer
#   DialogueStep  -> opens the dialogue and waits until it is closed
#   CameraStep    -> glides the camera to a character, or back to the player
#   FadeStep      -> darkens the screen, or brings the picture back
#   FaceStep      -> turns a character to look in a direction
#   ShowActorStep -> makes a character appear or disappear
#   EffectStep    -> sparks and a short glow on a character
#   GoToLocationStep -> darkens the screen; the trip to the other map
#                    happens when the cutscene ends
#   NarrationStep -> darkens the screen; the narration (end of the chapter)
#                    opens when the cutscene ends
#   OpenShopStep  -> opens a shop window, goes on when the player leaves
#   InnStep       -> asks "sleep here?", pays, full HP, leaves the screen dark
#   BattleStep    -> asks Game to start the battle; the map is left, and the
#                    cutscene goes on when the map is rebuilt after the fight
#
# Characters are found by their `actor_id` among the children of
# `actors_root` (the map), so the data never needs node paths.
#
# When a cutscene ends, the director tidies up what the data may have left
# behind: a dark screen comes back and the camera returns to the player.
# So a forgotten step can never leave the player walking in the dark.
class_name CutsceneDirector
extends Node

const ShopScreenScene := preload("res://presentation/shop/shop_screen.tscn")

# A night at the inn: how long the screen takes to go dark, and stays dark.
const INN_FADE_SECONDS := 0.8
const INN_NIGHT_SECONDS := 1.0
# How far the light of a long glow reaches, in pixels.
const EFFECT_LIGHT_RADIUS := 44.0
# How long the automatic tidy-up at the end of a cutscene lasts.
const TIDY_UP_SECONDS := 0.5

var runner: CutsceneRunner
var dialogue_runner: DialogueRunner
var actors_root: Node
# The map's camera. It normally follows the player (it is the player's
# child); a CameraStep can let it go and move it on its own.
var camera: Camera2D
var screen_fade: ScreenFade

var _waiting_for_dialogue: bool = false
# true once a scene has sent the party to another map: the map is about
# to change, nobody should walk any more.
var is_travelling: bool = false

# The node the camera follows when no CameraStep is moving it.
var _camera_home: Node2D
# A GoToLocationStep waiting for the end of the cutscene.
var _pending_trip: GoToLocationStep
# A NarrationStep waiting for the end of the cutscene.
var _pending_narration: NarrationStep
# The shop window, made by the first OpenShopStep (see _open_shop).
var shop_screen: ShopScreen
# The Yes/No window, made the first time the game asks something.
var choice_prompt: ChoicePrompt


func setup(cutscene_runner: CutsceneRunner, dialogues: DialogueRunner, root: Node,
		map_camera: Camera2D = null) -> void:
	runner = cutscene_runner
	dialogue_runner = dialogues
	actors_root = root
	camera = map_camera
	if camera != null:
		_camera_home = camera.get_parent() as Node2D
	screen_fade = ScreenFade.new()
	add_child(screen_fade)
	runner.step_started.connect(_on_step_started)
	runner.cutscene_finished.connect(_on_cutscene_finished)
	dialogue_runner.dialogue_finished.connect(_on_dialogue_finished)


func find_actor(actor_id: StringName) -> Node2D:
	for node in actors_root.get_children():
		if node is Node2D and node.get("actor_id") == actor_id:
			return node
	return null


# true while a CameraStep has moved the camera away from the player.
func is_camera_away() -> bool:
	return camera != null and (camera.top_level or camera.position != Vector2.ZERO)


func _on_step_started(step: CutsceneStep) -> void:
	if step is MoveStep:
		_move(step)
	elif step is WaitStep:
		get_tree().create_timer(step.seconds).timeout.connect(_step_done)
	elif step is CameraStep:
		_move_camera(step)
	elif step is FadeStep:
		screen_fade.fade(step.to_black, step.seconds, step.color)
		screen_fade.fade_finished.connect(_step_done, CONNECT_ONE_SHOT)
	elif step is FaceStep:
		_face(step)
	elif step is ShowActorStep:
		_show_actor(step)
	elif step is EffectStep:
		_play_effect(step)
	elif step is GoToLocationStep:
		_pending_trip = step
		screen_fade.fade(true, step.fade_seconds)
		screen_fade.fade_finished.connect(_step_done, CONNECT_ONE_SHOT)
	elif step is NarrationStep:
		_pending_narration = step
		screen_fade.fade(true, step.fade_seconds)
		screen_fade.fade_finished.connect(_step_done, CONNECT_ONE_SHOT)
	elif step is BattleStep:
		# No step_finished() here: the runner is left with this map, and the
		# map resumes the cutscene from the NEXT step after the battle.
		# The scene may have moved the player (MoveStep does not count as
		# walking): remember where they stand now, so the scene goes on
		# from the same spot after the fight.
		var player: Variant = actors_root.get(&"player")
		if player is Node2D:
			Game.state.field_position = player.position
			Game.state.has_field_position = true
		_enter_battle(step)
	elif step is OpenShopStep:
		_open_shop(step)
	elif step is InnStep:
		_rest_at_inn(step)
	elif step is SoloStep:
		# The map swaps who the player walks with (see field_scene.gd).
		if actors_root.has_method(&"lead_with"):
			actors_root.lead_with(step.member_id, step.take_place_of)
		else:
			push_warning("CutsceneDirector: this map can't change its leader.")
		_step_done.call_deferred()
	elif step is DialogueStep:
		_waiting_for_dialogue = true
		if not dialogue_runner.start(step.dialogue):
			push_warning("CutsceneDirector: could not start the dialogue, skipping it.")
			_waiting_for_dialogue = false
			_step_done.call_deferred()
	else:
		push_warning("CutsceneDirector: unknown step %s, skipping it." % step)
		_step_done.call_deferred()


# The way into the fight first, then the battle screen. The scene may leave
# the screen dark on purpose: then there is no picture to dissolve.
func _enter_battle(step: BattleStep) -> void:
	if not screen_fade.is_covering():
		var transition := BattleTransition.new()
		add_child(transition)
		await transition.play()
	Game.start_battle(step.battle, runner.cutscene, runner.step_index)


# The shop window is made the first time a merchant opens it, so maps
# without shops don't carry one. The scene goes on when the player leaves.
func _open_shop(step: OpenShopStep) -> void:
	if step.shop == null:
		push_warning("CutsceneDirector: OpenShopStep without a shop, skipping it.")
		_step_done.call_deferred()
		return
	if shop_screen == null:
		shop_screen = ShopScreenScene.instantiate()
		add_child(shop_screen)
	shop_screen.closed.connect(_step_done, CONNECT_ONE_SHOT)
	shop_screen.open(step.shop, Game.state, Game.database)


# A night at the inn: ask, pay (Inn.rest), the screen goes dark.
# Saying no, or not having the Scales, simply ends the step.
func _rest_at_inn(step: InnStep) -> void:
	var prompt := _get_choice_prompt()
	prompt.ask(tr("UI_INN_QUESTION") % step.price, tr("UI_YES"), tr("UI_NO"))
	if not await prompt.answered:
		_step_done()
		return
	if not Inn.rest(Game.state, step.price):
		prompt.tell(tr("UI_SHOP_NOT_ENOUGH_SCALES"), tr("UI_OK"))
		await prompt.answered
		_step_done()
		return
	if step.rested_flag != &"":
		Game.state.set_flag(step.rested_flag)
	# The screen stays dark: the next steps can tell "that night" on a
	# black screen, then a FadeStep brings the morning back (and if the
	# data forgets it, the tidy-up at the end of the cutscene does).
	screen_fade.fade(true, INN_FADE_SECONDS)
	await screen_fade.fade_finished
	await get_tree().create_timer(INN_NIGHT_SECONDS).timeout
	_step_done()


func _get_choice_prompt() -> ChoicePrompt:
	if choice_prompt == null:
		choice_prompt = ChoicePrompt.new()
		add_child(choice_prompt)
	return choice_prompt


func _move(step: MoveStep) -> void:
	var actor := _actor_or_skip(step.actor_id)
	if actor == null:
		return
	# Time = distance / speed, so a longer walk takes longer.
	var seconds := step.offset.length() / maxf(step.speed, 1.0)
	var tween := create_tween()
	tween.tween_property(actor, "position", actor.position + step.offset, seconds)
	if step.run_in_parallel:
		_step_done.call_deferred()
	else:
		tween.finished.connect(_step_done)


# The camera is let go from the player (top_level = it no longer moves with
# its parent) and glides on its own. Going back to the player, it becomes
# the player's child again at the end, so it follows them as before.
func _move_camera(step: CameraStep) -> void:
	if camera == null:
		push_warning("CutsceneDirector: this map has no camera, skipping the step.")
		_step_done.call_deferred()
		return
	var back_to_player := step.target_actor_id == &""
	var target: Node2D = _camera_home if back_to_player else _actor_or_skip(step.target_actor_id)
	if target == null:
		return
	var goal := _clamped_to_limits(target.global_position + step.offset)
	# Start from what the screen shows now: near the edge of the map the
	# camera's own position can be outside the limits.
	var start := camera.get_screen_center_position()
	camera.top_level = true
	camera.global_position = start
	var tween := create_tween()
	tween.tween_property(camera, "global_position", goal, maxf(step.seconds, 0.0))
	if back_to_player:
		tween.tween_callback(_reattach_camera.bind(step.offset))
	tween.finished.connect(_step_done)


func _reattach_camera(offset: Vector2) -> void:
	camera.top_level = false
	camera.position = offset


# The point the camera can really show: it can't look past the map's edge.
func _clamped_to_limits(point: Vector2) -> Vector2:
	var half := camera.get_viewport_rect().size / camera.zoom / 2.0
	return Vector2(
		clampf(point.x, camera.limit_left + half.x, maxf(camera.limit_right - half.x, camera.limit_left + half.x)),
		clampf(point.y, camera.limit_top + half.y, maxf(camera.limit_bottom - half.y, camera.limit_top + half.y)))


func _face(step: FaceStep) -> void:
	var actor := _actor_or_skip(step.actor_id)
	if actor == null:
		return
	if actor.has_method(&"face"):
		actor.face(step.direction)
	_step_done.call_deferred()


func _show_actor(step: ShowActorStep) -> void:
	var actor := _actor_or_skip(step.actor_id)
	if actor == null:
		return
	# Characters that know how to leave the map completely (no collision,
	# no talking) do it themselves; anything else is just hidden.
	if actor.has_method(&"set_present"):
		actor.set_present(step.visible)
	else:
		actor.visible = step.visible
	_step_done.call_deferred()


# Sparks of the step's colour burst out of the character, and the
# character glows for a moment (its colours are pushed towards the
# step's colour, then back). CPUParticles2D, like the battle aura: it works
# the same on every device, Safari on iPhone included.
func _play_effect(step: EffectStep) -> void:
	var actor := _actor_or_skip(step.actor_id)
	if actor == null:
		return
	var sparks := CPUParticles2D.new()
	sparks.texture = AssetRegistry.get_asset(&"fx_spark") as Texture2D
	sparks.one_shot = true
	sparks.explosiveness = 0.8
	sparks.amount = maxi(step.sparks, 1)
	sparks.lifetime = maxf(step.seconds, 0.2)
	sparks.position = Vector2(0, -10)
	sparks.direction = Vector2.UP
	sparks.spread = 180.0
	sparks.gravity = Vector2(0, -20)
	sparks.initial_velocity_min = 10.0
	sparks.initial_velocity_max = 30.0
	sparks.color = step.color
	actor.add_child(sparks)
	if step.hold_seconds > 0.0:
		# A long glow: the sparks keep rising instead of bursting out once.
		sparks.one_shot = false
		sparks.explosiveness = 0.0
	sparks.emitting = true
	sparks.finished.connect(sparks.queue_free)

	var normal := actor.modulate
	var tween := create_tween()
	tween.tween_property(actor, "modulate", normal.lerp(step.color * 1.6, 0.6), step.seconds * 0.3)
	if step.hold_seconds > 0.0:
		var light := SoftLight.make(EFFECT_LIGHT_RADIUS, step.color)
		light.position = sparks.position
		light.energy = 0.0
		actor.add_child(light)
		tween.parallel().tween_property(light, "energy", 1.2, step.seconds * 0.3)
		tween.tween_interval(step.hold_seconds)
		# From here the sparks still in the air finish, no new ones start.
		tween.tween_callback(sparks.set_emitting.bind(false))
		tween.tween_property(light, "energy", 0.0, step.seconds * 0.7)
		tween.parallel().tween_property(actor, "modulate", normal, step.seconds * 0.7)
		tween.tween_callback(light.queue_free)
	else:
		tween.tween_property(actor, "modulate", normal, step.seconds * 0.7)
	if step.run_in_parallel:
		_step_done.call_deferred()
	else:
		tween.finished.connect(_step_done)


# Finds the actor; if it's missing, warns, skips the step and returns null.
func _actor_or_skip(actor_id: StringName) -> Node2D:
	var actor := find_actor(actor_id)
	if actor == null:
		push_warning("CutsceneDirector: no actor '%s' on this map." % actor_id)
		_step_done.call_deferred()
	return actor


func _on_dialogue_finished(_dialogue: DialogueData) -> void:
	if _waiting_for_dialogue:
		_waiting_for_dialogue = false
		_step_done()


func _on_cutscene_finished(_cutscene: CutsceneData) -> void:
	if _pending_trip != null:
		var trip := _pending_trip
		_pending_trip = null
		# The screen is already dark: off to the other map, no tidy-up.
		if Game.travel_to(trip.location_id, trip.entry_id):
			is_travelling = true
			return
	if _pending_narration != null:
		var narration := _pending_narration.narration
		_pending_narration = null
		# Same as a trip: the map is about to go, nobody walks any more.
		is_travelling = true
		var player: Variant = actors_root.get(&"player")
		Game.end_chapter(narration, player.position if player is Node2D else Vector2.ZERO)
		return
	if screen_fade.is_covering():
		screen_fade.fade(false, TIDY_UP_SECONDS)
	if is_camera_away():
		var tween := create_tween()
		tween.tween_property(camera, "global_position",
			_clamped_to_limits(_camera_home.global_position), TIDY_UP_SECONDS)
		tween.tween_callback(_reattach_camera.bind(Vector2.ZERO))


func _step_done() -> void:
	runner.step_finished()
