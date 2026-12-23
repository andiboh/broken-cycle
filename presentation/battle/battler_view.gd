# Shows ONE fighter standing on the battlefield: the animated sprite, its
# shadow, short tags over the head (BREACH!, DEF, form turns) and, for the
# enemies, a small plate under the feet with name, HP, guard and element.
# The numbers of the party are in the panel at the bottom (PartyStatusRow).
#
# It only READS the Combatant (the logic object) to know what to draw.
# It never changes HP or guard: that is the Battle's job.
class_name BattlerView
extends Control

# The player touched (or clicked) this fighter. The battle scene decides
# what that means: while choosing a target, it IS the choice.
signal tapped(view: BattlerView)
# This view was redrawn: whoever shows the same fighter should do it too.
signal refreshed

const DAMAGE_FLASH_COLOR := Color(1.0, 0.4, 0.4)
const DEFEATED_COLOR := Color(0.55, 0.55, 0.6)
# The art is shown twice as big, like the backdrop.
const PIXEL_SCALE := 2
# The part of the screen that belongs to a fighter (and can be tapped).
# A sheet frame is 96 px wide on screen, but the body fills only the middle.
const BODY_SIZE := Vector2(64, 64)
# Empty pixels under the feet in a sheet frame.
const FRAME_FEET_MARGIN := 3
# Gold frame around the fighters you can pick right now.
const SELECTABLE_BORDER := Color(1, 0.85, 0.45)
# Popup colours: a weakness in gold, a resistance in grey-blue.
const WEAK_COLOR := Color(1, 0.85, 0.3)
const RESIST_COLOR := Color(0.65, 0.75, 0.9)
const COMBO_COLOR := Color(1, 0.85, 0.45)
# One colour per element, so the enemy's element reads at a glance.
const ELEMENT_COLORS: Dictionary[Element.Type, Color] = {
	Element.Type.NONE: Color(0.75, 0.75, 0.75),
	Element.Type.WATER: Color(0.4, 0.65, 1),
	Element.Type.FIRE: Color(1, 0.5, 0.35),
	Element.Type.ICE: Color(0.65, 0.95, 1),
	Element.Type.LIGHTNING: Color(1, 0.95, 0.4),
	Element.Type.WIND: Color(0.55, 1, 0.65),
	Element.Type.EARTH: Color(0.85, 0.65, 0.4),
	Element.Type.PRIMORDIAL: Color(1, 1, 1),
	Element.Type.ANTI: Color(0.6, 0.45, 0.8),
}

# The colour of each dragon form: the colour of its element, a little
# brighter. Wind is green-silver (decided with Andrea, 12 Dec 2026).
const FORM_COLORS: Dictionary[Element.Type, Color] = {
	Element.Type.WATER: Color(0.45, 0.75, 1),
	Element.Type.FIRE: Color(1, 0.55, 0.3),
	Element.Type.ICE: Color(0.75, 0.97, 1),
	Element.Type.LIGHTNING: Color(1, 0.95, 0.45),
	Element.Type.WIND: Color(0.72, 1, 0.86),
	Element.Type.EARTH: Color(0.95, 0.75, 0.45),
	Element.Type.PRIMORDIAL: Color(1, 1, 1),
}
# Healing is always this green, whoever gets it.
const HEAL_COLOR := Color(0.55, 1.0, 0.55)
const HEAL_LIGHT_COLOR := Color(0.7, 1.7, 0.8)
const FormGlowShader := preload("res://presentation/battle/form_glow.gdshader")

# Battler sheets (Time Fantasy side-view battlers): 3 frames per row,
# one row per pose, each frame 48x48 px. The rows are in this order.
enum Pose { IDLE, IDLE_READY, WALK, ATTACK, ATTACK_2, BOW, MAGIC, ITEM, HIT, STATUS, CROUCH, CHEER, DEAD }
const FRAME_SIZE := 48
const FRAMES_PER_POSE := 3
const POSE_COUNT := 13
const FRAMES_PER_SECOND := 6.0
# Monsters step on the spot, slowly: they look alive, not in a hurry.
const MONSTER_FRAMES_PER_SECOND := 3.5
# A looping pose goes back and forth: 0, 1, 2, 1, 0, 1, 2...
const LOOP_CYCLE: Array[int] = [0, 1, 2, 1]

var combatant: Combatant

# Only set when the picture is a battler sheet; a single picture (like the
# magenta placeholder) is shown still.
var _atlas: AtlasTexture
# Only set for monsters (see BattlerLook).
var _look: BattlerLook
var _pose: Pose = Pose.IDLE
var _pose_loops: bool = true
var _pose_time: float = 0.0
var _selectable: bool = false

@onready var _turn_marker: Polygon2D = %TurnMarker
@onready var _sprite: TextureRect = %Sprite
@onready var _plate: Control = %Plate
@onready var _name_label: Label = %NameLabel
@onready var _hp_bar: PixelBar = %HpBar
@onready var _guard_bar: PixelBar = %GuardBar
@onready var _staggered_label: Label = %StaggeredLabel
@onready var _defend_label: Label = %DefendLabel
@onready var _tag_label: Label = %TagLabel
@onready var _form_label: Label = %FormLabel
# Where the sprite rests; attacks and hits move it and bring it back.
var _sprite_home: Vector2
var _motion: Tween

# The form effects, made when the member transforms (see set_transformed).
var _glow: ShaderMaterial
var _aura: CPUParticles2D
var _halo: TextureRect
var _normal_picture: Texture2D

# While a target is being chosen: what the bestiary knows about the chosen
# skill's element on this enemy ("debole" / "resiste"). Empty otherwise.
var _note: String = ""


# Called by the battle scene right after the view is added to the tree.
func setup(target: Combatant, display_name: String) -> void:
	combatant = target
	_name_label.text = display_name
	# The sprite is asked for by id: "battler_bram", "battler_corrupted_beast"...
	# Enemies stand on the left and look right; the party looks left.
	_sprite.flip_h = target.team == Combatant.Team.ENEMY
	var look := AssetRegistry.get_asset(StringName("battler_%s" % target.data_id))
	if look is BattlerLook:
		_use_look(look)
	else:
		_use_picture(look as Texture2D)
	_plate.visible = target.team == Combatant.Team.ENEMY
	_hp_bar.max_value = target.stats.max_hp
	_guard_bar.max_value = maxi(target.max_guard, 1)
	_guard_bar.visible = target.has_guard()
	_form_label.add_theme_color_override("font_color", form_color())
	_staggered_label.text = tr("UI_STAGGERED")
	_defend_label.text = tr("UI_DEFENDING")
	_tag_label.add_theme_color_override("font_color", ELEMENT_COLORS.get(target.element, Color.WHITE))
	# Only the view itself listens to taps: its children (picture, bars, labels)
	# let them through, so a tap anywhere on the fighter counts.
	mouse_filter = Control.MOUSE_FILTER_STOP
	for child in find_children("*", "Control", true, false):
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bob := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	bob.tween_property(_turn_marker, "position:y", _turn_marker.position.y + 4, 0.4)
	bob.tween_property(_turn_marker, "position:y", _turn_marker.position.y, 0.4)
	set_active(false)
	refresh()


# Redraws everything from the current state of the combatant.
func refresh() -> void:
	_hp_bar.value = combatant.hp
	_guard_bar.value = combatant.guard
	_staggered_label.visible = combatant.is_staggered and combatant.is_alive()
	# The same small tag says DEF while defending, SHIELD under a party
	# shield (Defend wins when both are on: it is the stronger one).
	_defend_label.visible = (combatant.is_defending or combatant.is_shielded()) and combatant.is_alive()
	_defend_label.text = tr("UI_DEFENDING") if combatant.is_defending else tr("UI_SHIELDED")
	_form_label.visible = combatant.is_transformed
	_form_label.text = tr("UI_FORM_TURNS") % combatant.form_turns_left
	# HP and element of an enemy. The element is always visible (decided
	# with Andrea, 12 Dec 2026).
	var element_name := tr("ELEMENT_" + Element.Type.find_key(combatant.element))
	_tag_label.text = tr("UI_ELEMENT_NOTE") % [element_name, _note] if _note != "" else element_name
	if not combatant.is_alive():
		play_pose(Pose.DEAD, false)
		_fall()
	elif _pose == Pose.DEAD:
		play_pose(Pose.IDLE)
		modulate = Color.WHITE
	queue_redraw()
	refreshed.emit()


# A fallen enemy fades away; a fallen party member stays on the ground.
func _fall() -> void:
	set_active(false)
	if combatant.team == Combatant.Team.PARTY:
		modulate = DEFEATED_COLOR
	elif modulate.a == 1.0:
		var fade := create_tween()
		fade.tween_interval(0.3)
		fade.tween_property(self, "modulate", Color(0.4, 0.3, 0.6, 0.0), 0.5)


# Puts the feet of the fighter on a point of the battlefield.
func stand_at(feet: Vector2) -> void:
	position = (feet - Vector2(size.x / 2, size.y)).round()


func set_active(active: bool) -> void:
	_turn_marker.visible = active


# While choosing a target, the fighters you can pick get a gold frame,
# so a finger knows where to tap.
func set_selectable(selectable: bool) -> void:
	_selectable = selectable
	queue_redraw()


# The shadow on the ground, and the four gold corners of a possible target.
func _draw() -> void:
	if _look == null or not _look.has_painted_shadow:
		draw_set_transform(Vector2(size.x / 2, size.y - 2), 0.0, Vector2(1.0, 0.28))
		draw_circle(Vector2.ZERO, size.x * 0.38, Color(0.02, 0.03, 0.08, 0.45))
		draw_set_transform(Vector2.ZERO)
	if not _selectable:
		return
	var frame := Rect2(Vector2.ZERO, size).grow(2)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var point: Vector2 = frame.position + frame.size * corner
		var inward := Vector2.ONE - corner * 2
		for thickness: Array in [[4.0, Color.BLACK], [2.0, SELECTABLE_BORDER]]:
			draw_line(point, point + Vector2(inward.x * 12, 0), thickness[1], thickness[0])
			draw_line(point, point + Vector2(0, inward.y * 12), thickness[1], thickness[0])


func is_selectable() -> bool:
	return _selectable


# A short note next to the element while choosing a target, for example
# "debole" when the bestiary already knows this enemy is weak to the skill.
func set_note(note: String) -> void:
	_note = note
	refresh()


# --- Dragon form ---------------------------------------------------------
# For the demo the form is the SAME sprite with Godot effects on top
# (decided with Andrea, 12 Dec 2026): the colour of the element, a glowing
# outline (form_glow.gdshader), an aura of rising sparks, a flash when it
# starts. If the catalog one day has a picture "battler_form_<id>", it is
# used instead of the normal sprite: new art needs no code change.

func form_color() -> Color:
	return FORM_COLORS.get(combatant.element, Color.WHITE)


func set_transformed(on: bool) -> void:
	if on:
		_enter_form_look()
	else:
		_leave_form_look()
	refresh()


func _enter_form_look() -> void:
	var color := form_color()
	var form_id := StringName("battler_form_%s" % combatant.data_id)
	if AssetRegistry.has_asset(form_id):
		_normal_picture = _atlas.atlas if _atlas != null else _sprite.texture
		_use_picture(AssetRegistry.get_asset(form_id) as Texture2D)
	_glow = ShaderMaterial.new()
	_glow.shader = FormGlowShader
	_glow.set_shader_parameter(&"glow_color", color)
	_sprite.material = _glow
	_halo = _make_halo(color)
	_sprite.add_child(_halo)
	_aura = _make_aura(color)
	_sprite.add_child(_aura)
	# The flash: the sprite grows for a moment and the glow starts at full.
	var pop := create_tween()
	pop.tween_property(_sprite, "scale", Vector2(1.35, 1.35), 0.12)
	pop.tween_property(_sprite, "scale", Vector2.ONE, 0.25)


func _leave_form_look() -> void:
	if _normal_picture != null:
		_use_picture(_normal_picture)
		_normal_picture = null
	_sprite.material = null
	_glow = null
	if _aura != null:
		_aura.queue_free()
		_aura = null
	if _halo != null:
		_halo.queue_free()
		_halo = null


# A soft circle of light behind the character, breathing slowly.
# GradientTexture2D draws the gradient by itself: no image file needed.
func _make_halo(color: Color) -> TextureRect:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(color, 0.75))
	gradient.set_color(1, Color(color, 0.0))
	var circle := GradientTexture2D.new()
	circle.gradient = gradient
	circle.fill = GradientTexture2D.FILL_RADIAL
	circle.fill_from = Vector2(0.5, 0.5)
	circle.fill_to = Vector2(1.0, 0.5)
	circle.width = 72
	circle.height = 72
	var halo := TextureRect.new()
	halo.texture = circle
	halo.show_behind_parent = true
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	halo.size = Vector2(72, 72)
	halo.position = (_sprite.size - halo.size) / 2
	var breathe := halo.create_tween().set_loops()
	breathe.tween_property(halo, "modulate:a", 0.55, 0.8)
	breathe.tween_property(halo, "modulate:a", 1.0, 0.8)
	return halo


# Sparks of the element colour rising around the character. CPUParticles2D
# is used (not GPUParticles2D) because it works the same everywhere,
# Safari on iPhone included.
func _make_aura(color: Color) -> CPUParticles2D:
	var aura := CPUParticles2D.new()
	aura.texture = AssetRegistry.get_asset(&"fx_spark") as Texture2D
	aura.amount = 30
	aura.lifetime = 1.1
	# Behind the sprite, around its feet and body.
	aura.show_behind_parent = true
	aura.position = Vector2(_sprite.size.x / 2, _sprite.size.y * 0.75)
	aura.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	aura.emission_rect_extents = Vector2(18, 14)
	aura.direction = Vector2.UP
	aura.spread = 15.0
	aura.gravity = Vector2(0, -40)
	aura.initial_velocity_min = 12.0
	aura.initial_velocity_max = 24.0
	aura.scale_amount_min = 0.8
	aura.scale_amount_max = 1.6
	# The sparks fade out while they rise.
	var fade := Gradient.new()
	fade.set_color(0, Color(color, 0.9))
	fade.set_color(1, Color(color, 0.0))
	aura.color_ramp = fade
	return aura


func is_showing_form() -> bool:
	return _glow != null


# A tap on a phone arrives as a left mouse click too (Godot turns the
# first finger into a mouse), so one check covers mouse and touch.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		tapped.emit(self)


# A red flash and a number that floats up and fades away.
func show_damage(amount: int) -> void:
	play_pose(Pose.HIT, false)
	refresh()
	# Knocked back, away from the attacker.
	_move_sprite(-_forward() * 8, 0.05, 0.25)

	var flash := create_tween()
	flash.tween_property(_sprite, "modulate", DAMAGE_FLASH_COLOR, 0.08)
	flash.tween_property(_sprite, "modulate", Color.WHITE, 0.2)

	_show_number(str(amount), Color.WHITE)


# Healing: a soft green light on the body, sparks rising, a green number.
# At full HP nothing was given back: no number, only the bars are redrawn.
func show_heal(amount: int) -> void:
	refresh()
	if amount <= 0:
		return
	var light := create_tween()
	light.tween_property(_sprite, "modulate", HEAL_LIGHT_COLOR, 0.2)
	light.tween_property(_sprite, "modulate", Color.WHITE, 0.6)

	var sparks := _make_aura(HEAL_COLOR)
	sparks.show_behind_parent = false
	sparks.one_shot = true
	sparks.explosiveness = 0.5
	_sprite.add_child(sparks)
	sparks.emitting = true
	sparks.finished.connect(sparks.queue_free)
	_show_number("+%d" % amount, HEAL_COLOR)


# A big number over the fighter: it jumps up, falls back, then fades.
func _show_number(text: String, color: Color) -> void:
	var number := _floating_label(text, color, 24)
	number.add_theme_font_size_override("font_size", 32)
	var top := number.position.y
	var jump := create_tween()
	jump.tween_property(number, "position:y", top - 16, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	jump.tween_property(number, "position:y", top, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	jump.tween_interval(0.35)
	jump.tween_property(number, "modulate:a", 0.0, 0.25)
	jump.tween_callback(number.queue_free)


# "DEBOLE!" / "RESISTE" floating up next to the damage number.
func show_popup(text: String, color: Color) -> void:
	var popup := _floating_label(text, color, 0)
	var float_up := create_tween()
	float_up.set_parallel(true)
	float_up.tween_property(popup, "position:y", popup.position.y - 14, 0.9)
	float_up.tween_property(popup, "modulate:a", 0.0, 0.9).set_delay(0.3)
	float_up.chain().tween_callback(popup.queue_free)


# A label centred over the fighter, `height` pixels below the top of its body.
# top_level = true draws it above every other fighter, in screen coordinates.
func _floating_label(text: String, color: Color, height: float) -> Label:
	var label := Label.new()
	label.text = text
	label.top_level = true
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(160, 0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	add_child(label)
	label.position = global_position + Vector2(size.x / 2 - 80, height - 8)
	return label


# --- Animation -----------------------------------------------------------

# Plays a pose of the battler sheet. A pose that doesn't loop (an attack, a
# hit) plays once and then goes back to standing; DEAD stays on its frame.
func play_pose(pose: Pose, loops: bool = true) -> void:
	_pose = pose
	_pose_loops = loops
	if _look == null:
		_pose_time = 0.0
	_show_frame(0)


func play_attack() -> void:
	play_pose(Pose.ATTACK, false)
	_move_sprite(_forward() * 26, 0.12, 0.3)


# Towards the other team: enemies look right, the party looks left.
func _forward() -> Vector2:
	return Vector2.RIGHT if combatant.team == Combatant.Team.ENEMY else Vector2.LEFT


# A quick step and back. Still pictures get life this way too.
func _move_sprite(offset: Vector2, go_time: float, back_time: float) -> void:
	if _motion != null:
		_motion.kill()
	_motion = create_tween().set_trans(Tween.TRANS_QUAD)
	_motion.tween_property(_sprite, "position", _sprite_home + offset, go_time).set_ease(Tween.EASE_OUT)
	_motion.tween_property(_sprite, "position", _sprite_home, back_time).set_ease(Tween.EASE_IN_OUT)


func play_victory() -> void:
	if combatant.is_alive():
		play_pose(Pose.CHEER)


func _process(delta: float) -> void:
	if _look != null and combatant.is_alive() and not combatant.is_staggered:
		_pose_time += delta
		var step_now := int(_pose_time * MONSTER_FRAMES_PER_SECOND)
		_atlas.region.position.x = LOOP_CYCLE[step_now % LOOP_CYCLE.size()] % _look.frame_count * _look.frame_size().x
		return
	if _atlas == null or _pose == Pose.DEAD:
		return
	_pose_time += delta
	var step := int(_pose_time * FRAMES_PER_SECOND)
	if _pose_loops:
		_show_frame(LOOP_CYCLE[step % LOOP_CYCLE.size()])
	elif step < FRAMES_PER_POSE:
		_show_frame(step)
	else:
		play_pose(Pose.IDLE)


static func is_battler_sheet(picture: Texture2D) -> bool:
	return picture != null \
		and picture.get_width() == FRAME_SIZE * FRAMES_PER_POSE \
		and picture.get_height() == FRAME_SIZE * POSE_COUNT


func _use_look(look: BattlerLook) -> void:
	_look = look
	_atlas = look.frame(1 % look.frame_count)
	_sprite.texture = _atlas
	_sprite.flip_h = _sprite.flip_h != look.looks_right
	# Twins don't move in step.
	_pose_time = randf() * 2.0
	_fit_body(look.frame_size() * PIXEL_SCALE, 0)


func _use_picture(picture: Texture2D) -> void:
	if not is_battler_sheet(picture):
		_atlas = null
		_sprite.texture = picture
		_fit_body(picture.get_size() * PIXEL_SCALE if picture != null else BODY_SIZE, 0)
		return
	# An AtlasTexture shows only one rectangle (region) of a bigger picture:
	# moving the region is how we change frame.
	_atlas = AtlasTexture.new()
	_atlas.atlas = picture
	_sprite.texture = _atlas
	_fit_body(Vector2.ONE * FRAME_SIZE * PIXEL_SCALE, FRAME_FEET_MARGIN * PIXEL_SCALE)
	play_pose(Pose.IDLE)


# Sizes the view around the sprite: feet on the bottom edge, centred. A sheet
# frame is wider than the body, so it sticks out of the view on purpose.
func _fit_body(sprite_size: Vector2, feet_margin: float) -> void:
	size = BODY_SIZE if is_battler_sheet(_atlas.atlas if _atlas != null else null) else sprite_size.max(BODY_SIZE)
	_sprite.size = sprite_size
	_sprite.pivot_offset = Vector2(sprite_size.x / 2, sprite_size.y - feet_margin)
	_sprite_home = Vector2((size.x - sprite_size.x) / 2, size.y - sprite_size.y + feet_margin).round()
	_sprite.position = _sprite_home
	_plate.position = Vector2(size.x / 2 - _plate.size.x / 2, size.y + 3).round()
	_turn_marker.position = Vector2(size.x / 2, -14)


func _show_frame(index: int) -> void:
	if _atlas != null and _look == null:
		_atlas.region = Rect2(index * FRAME_SIZE, _pose * FRAME_SIZE, FRAME_SIZE, FRAME_SIZE)
