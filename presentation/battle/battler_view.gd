# Shows ONE fighter on screen: sprite, name, HP bar, guard bar, STAGGERED.
#
# It only READS the Combatant (the logic object) to know what to draw.
# It never changes HP or guard: that is the Battle's job.
class_name BattlerView
extends PanelContainer

const DAMAGE_FLASH_COLOR := Color(1.0, 0.4, 0.4)
const DEFEATED_COLOR := Color(0.4, 0.4, 0.4)

var combatant: Combatant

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
	_sprite.texture = AssetRegistry.get_asset(StringName("battler_%s" % target.data_id)) as Texture2D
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


func set_active(active: bool) -> void:
	# visible=false would make the panel jump; transparent keeps its place.
	_turn_marker.modulate.a = 1.0 if active else 0.0


# A red flash and a number that floats up and fades away.
func show_damage(amount: int) -> void:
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
