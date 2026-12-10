# Shows ONE fighter on screen: sprite, name, HP bar, guard bar, STAGGERED.
#
# It only READS the Combatant (the logic object) to know what to draw.
# It never changes HP or guard: that is the Battle's job.
class_name BattlerView
extends PanelContainer

const DAMAGE_FLASH_COLOR := Color(1.0, 0.4, 0.4)
const DEFEATED_COLOR := Color(0.4, 0.4, 0.4)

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

@onready var _turn_marker: Label = %TurnMarker
@onready var _sprite: TextureRect = %Sprite
@onready var _name_label: Label = %NameLabel
@onready var _hp_bar: ProgressBar = %HpBar
@onready var _hp_label: Label = %HpLabel
@onready var _guard_bar: ProgressBar = %GuardBar
@onready var _staggered_label: Label = %StaggeredLabel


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
	_staggered_label.text = tr("UI_STAGGERED")
	set_active(false)
	refresh()


# Redraws everything from the current state of the combatant.
func refresh() -> void:
	_hp_bar.value = combatant.hp
	_hp_label.text = "%d / %d" % [combatant.hp, combatant.stats.max_hp]
	_guard_bar.value = combatant.guard
	_staggered_label.visible = combatant.is_staggered and combatant.is_alive()
	modulate = Color.WHITE if combatant.is_alive() else DEFEATED_COLOR
	if not combatant.is_alive():
		play_pose(Pose.DEAD, false)
	elif _pose == Pose.DEAD:
		play_pose(Pose.IDLE)


func set_active(active: bool) -> void:
	# visible=false would make the panel jump; transparent keeps its place.
	_turn_marker.modulate.a = 1.0 if active else 0.0


# A red flash and a number that floats up and fades away.
func show_damage(amount: int) -> void:
	play_pose(Pose.HIT, false)
	refresh()

	var flash := create_tween()
	flash.tween_property(_sprite, "modulate", DAMAGE_FLASH_COLOR, 0.08)
	flash.tween_property(_sprite, "modulate", Color.WHITE, 0.2)

	var number := Label.new()
	number.text = str(amount)
	number.position = _sprite.position
	add_child(number)
	var float_up := create_tween()
	float_up.set_parallel(true)
	float_up.tween_property(number, "position:y", number.position.y - 16, 0.6)
	float_up.tween_property(number, "modulate:a", 0.0, 0.6)
	float_up.chain().tween_callback(number.queue_free)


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
