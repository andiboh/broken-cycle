# Shows ONE fighter on screen: sprite, name, HP bar, guard bar, STAGGERED,
# combo points (party) or element (enemies), DEF while defending, the
# transformation bar (members with a dragon form) and the form itself.
#
# It only READS the Combatant (the logic object) to know what to draw.
# It never changes HP or guard: that is the Battle's job.
class_name BattlerView
extends PanelContainer

# The player touched (or clicked) this fighter. The battle scene decides
# what that means: while choosing a target, it IS the choice.
signal tapped(view: BattlerView)

const DAMAGE_FLASH_COLOR := Color(1.0, 0.4, 0.4)
const DEFEATED_COLOR := Color(0.4, 0.4, 0.4)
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
const FormGlowShader := preload("res://presentation/battle/form_glow.gdshader")

# Battler sheets (Time Fantasy side-view battlers): 3 frames per row,
# one row per pose, each frame 48x48 px. The rows are in this order.
enum Pose { IDLE, IDLE_READY, WALK, ATTACK, ATTACK_2, BOW, MAGIC, ITEM, HIT, STATUS, CROUCH, CHEER, DEAD }
const FRAME_SIZE := 48
const FRAMES_PER_POSE := 3
const POSE_COUNT := 13
const FRAMES_PER_SECOND := 6.0
# A looping pose goes back and forth: 0, 1, 2, 1, 0, 1, 2...
const LOOP_CYCLE: Array[int] = [0, 1, 2, 1]

var combatant: Combatant

# Only set when the picture is a battler sheet; a single picture (like the
# magenta placeholder) is shown still.
var _atlas: AtlasTexture
var _pose: Pose = Pose.IDLE
var _pose_loops: bool = true
var _pose_time: float = 0.0
var _selectable: bool = false

@onready var _turn_marker: Label = %TurnMarker
@onready var _sprite: TextureRect = %Sprite
@onready var _name_label: Label = %NameLabel
@onready var _hp_bar: ProgressBar = %HpBar
@onready var _hp_label: Label = %HpLabel
@onready var _guard_bar: ProgressBar = %GuardBar
@onready var _staggered_label: Label = %StaggeredLabel
@onready var _defend_label: Label = %DefendLabel
# Combo points for the party, element for the enemies.
@onready var _tag_label: Label = %TagLabel
@onready var _form_bar: ProgressBar = %FormBar
@onready var _form_label: Label = %FormLabel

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
	_use_picture(AssetRegistry.get_asset(StringName("battler_%s" % target.data_id)) as Texture2D)
	# Enemies stand on the left and look right; the party looks left.
	_sprite.flip_h = target.team == Combatant.Team.ENEMY
	_hp_bar.max_value = target.stats.max_hp
	_guard_bar.max_value = maxi(target.max_guard, 1)
	_guard_bar.visible = target.has_guard()
	_form_bar.max_value = GameBalance.current().transformation_bar_max
	_form_bar.visible = target.has_transformation()
	_form_label.add_theme_color_override("font_color", form_color())
	_staggered_label.text = tr("UI_STAGGERED")
	_defend_label.text = tr("UI_DEFENDING")
	if target.team == Combatant.Team.ENEMY:
		_tag_label.add_theme_color_override("font_color", ELEMENT_COLORS.get(target.element, Color.WHITE))
	else:
		_tag_label.add_theme_color_override("font_color", COMBO_COLOR)
	# Only the panel listens to taps: its children (picture, bars, labels)
	# let them through, so a tap anywhere on the fighter counts.
	mouse_filter = Control.MOUSE_FILTER_STOP
	for child in find_children("*", "Control", true, false):
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_active(false)
	refresh()


# Redraws everything from the current state of the combatant.
func refresh() -> void:
	_hp_bar.value = combatant.hp
	_hp_label.text = "%d / %d" % [combatant.hp, combatant.stats.max_hp]
	_guard_bar.value = combatant.guard
	_staggered_label.visible = combatant.is_staggered and combatant.is_alive()
	# The same small tag says DEF while defending, SHIELD under a party
	# shield (Defend wins when both are on: it is the stronger one).
	_defend_label.visible = (combatant.is_defending or combatant.is_shielded()) and combatant.is_alive()
	_defend_label.text = tr("UI_DEFENDING") if combatant.is_defending else tr("UI_SHIELDED")
	_form_bar.value = combatant.transformation_charge
	# A full bar shines: the Transform command is ready.
	_form_bar.modulate = Color(1.6, 1.6, 1.6) if _form_bar.value >= _form_bar.max_value else Color.WHITE
	_form_label.visible = combatant.is_transformed
	_form_label.text = tr("UI_FORM_TURNS") % combatant.form_turns_left
	if combatant.team == Combatant.Team.ENEMY:
		# The element is always visible (decided with Andrea, 12 Dec 2026).
		var element_name := tr("ELEMENT_" + Element.Type.find_key(combatant.element))
		_tag_label.text = tr("UI_ELEMENT_NOTE") % [element_name, _note] if _note != "" else element_name
	else:
		_tag_label.text = tr("UI_COMBO_POINTS") % [combatant.combo_points, BattleRules.max_combo_points()]
	modulate = Color.WHITE if combatant.is_alive() else DEFEATED_COLOR
	if not combatant.is_alive():
		play_pose(Pose.DEAD, false)
	elif _pose == Pose.DEAD:
		play_pose(Pose.IDLE)


func set_active(active: bool) -> void:
	# visible=false would make the panel jump; transparent keeps its place.
	_turn_marker.modulate.a = 1.0 if active else 0.0


# While choosing a target, the fighters you can pick get a gold frame,
# so a finger knows where to tap.
func set_selectable(selectable: bool) -> void:
	_selectable = selectable
	if selectable:
		var frame := StyleBoxFlat.new()
		frame.bg_color = Color(0.3, 0.26, 0.12, 0.6)
		frame.set_border_width_all(2)
		frame.border_color = SELECTABLE_BORDER
		frame.set_content_margin_all(2)
		add_theme_stylebox_override("panel", frame)
	else:
		remove_theme_stylebox_override("panel")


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
	_sprite.pivot_offset = _sprite.size / 2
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

	var flash := create_tween()
	flash.tween_property(_sprite, "modulate", DAMAGE_FLASH_COLOR, 0.08)
	flash.tween_property(_sprite, "modulate", Color.WHITE, 0.2)

	var number := _floating_label(str(amount), Color.WHITE, Vector2(14, 0))
	var float_up := create_tween()
	float_up.set_parallel(true)
	float_up.tween_property(number, "position:y", number.position.y - 16, 0.6)
	float_up.tween_property(number, "modulate:a", 0.0, 0.6)
	float_up.chain().tween_callback(number.queue_free)


# "DEBOLE!" / "RESISTE" floating up next to the damage number.
func show_popup(text: String, color: Color) -> void:
	var popup := _floating_label(text, color, Vector2(-6, 20))
	var float_up := create_tween()
	float_up.set_parallel(true)
	float_up.tween_property(popup, "position:y", popup.position.y - 14, 0.9)
	float_up.tween_property(popup, "modulate:a", 0.0, 0.9).set_delay(0.3)
	float_up.chain().tween_callback(popup.queue_free)


# A label drawn over the sprite. top_level = true takes it out of the
# panel's automatic layout (a container would otherwise move it to the
# corner), so it can sit exactly where we put it, in screen coordinates.
func _floating_label(text: String, color: Color, offset: Vector2) -> Label:
	var label := Label.new()
	label.text = text
	label.top_level = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	add_child(label)
	label.global_position = _sprite.global_position + offset
	return label


# --- Animation -----------------------------------------------------------

# Plays a pose of the battler sheet. A pose that doesn't loop (an attack, a
# hit) plays once and then goes back to standing; DEAD stays on its frame.
func play_pose(pose: Pose, loops: bool = true) -> void:
	_pose = pose
	_pose_loops = loops
	_pose_time = 0.0
	_show_frame(0)


func play_attack() -> void:
	play_pose(Pose.ATTACK, false)


func play_victory() -> void:
	if combatant.is_alive():
		play_pose(Pose.CHEER)


func _process(delta: float) -> void:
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


func _use_picture(picture: Texture2D) -> void:
	var is_sheet := picture != null \
		and picture.get_width() == FRAME_SIZE * FRAMES_PER_POSE \
		and picture.get_height() == FRAME_SIZE * POSE_COUNT
	if not is_sheet:
		_atlas = null
		_sprite.texture = picture
		return
	# An AtlasTexture shows only one rectangle (region) of a bigger picture:
	# moving the region is how we change frame.
	_atlas = AtlasTexture.new()
	_atlas.atlas = picture
	_sprite.texture = _atlas
	play_pose(Pose.IDLE)


func _show_frame(index: int) -> void:
	if _atlas != null:
		_atlas.region = Rect2(index * FRAME_SIZE, _pose * FRAME_SIZE, FRAME_SIZE, FRAME_SIZE)
