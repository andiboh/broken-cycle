# The picture of a character walking on a map (player, NPCs, cutscene actors).
#
# It uses a "walk sheet": 3 columns x 4 rows of frames.
#   rows:    0 = facing down, 1 = left, 2 = right, 3 = up
#   columns: 0 = left foot, 1 = standing, 2 = right foot
# (This is the layout of the Time Fantasy character sheets.)
#
# It does not need to be told when to walk: every frame it looks at how much
# its parent moved. Moving -> walk animation facing that way; still -> stand.
# So the same sprite works when the player moves it, when a cutscene Tween
# moves it, or when an NPC will walk on its own one day.
class_name WalkSprite
extends Sprite2D

enum Facing { DOWN, LEFT, RIGHT, UP }

const COLUMNS := 3
const ROWS := 4
# Steps of the walk cycle, as columns: left foot, stand, right foot, stand.
const WALK_CYCLE: Array[int] = [0, 1, 2, 1]
const STAND_COLUMN := 1
const FRAMES_PER_SECOND := 8.0
# Sheets come in different sizes (a wolf is wider, a brute is taller), but the
# feet always touch the last line of the frame: this many pixels below the
# point where the character "is" on the map.
const FEET_BELOW_ORIGIN := 6.0

var facing: Facing = Facing.DOWN

var _is_sheet: bool = false
var _cycle_time: float = 0.0
var _last_position: Vector2


# Sets the picture by asset id, for example &"field_nemo".
func use_asset(sprite_id: StringName) -> void:
	texture = AssetRegistry.get_asset(sprite_id) as Texture2D
	# A missing asset gives the small magenta placeholder, which is a single
	# picture, not a sheet: then we show it as it is, without animation.
	_is_sheet = texture != null and texture.get_width() % COLUMNS == 0 \
		and texture.get_height() % ROWS == 0 and texture.get_height() >= 64
	hframes = COLUMNS if _is_sheet else 1
	vframes = ROWS if _is_sheet else 1
	if _is_sheet:
		offset.y = FEET_BELOW_ORIGIN - texture.get_height() / float(ROWS) / 2.0
	_show_frame(STAND_COLUMN)


func face(direction: Facing) -> void:
	facing = direction
	_show_frame(STAND_COLUMN)


func _ready() -> void:
	_last_position = _parent_position()


func _process(delta: float) -> void:
	var moved := _parent_position() - _last_position
	_last_position = _parent_position()
	if not _is_sheet:
		return
	if moved.length() < 0.01:
		_cycle_time = 0.0
		_show_frame(STAND_COLUMN)
		return
	facing = _facing_for(moved)
	_cycle_time += delta
	var step := int(_cycle_time * FRAMES_PER_SECOND) % WALK_CYCLE.size()
	_show_frame(WALK_CYCLE[step])


# The stronger axis wins: walking mostly right shows the "right" row.
static func _facing_for(moved: Vector2) -> Facing:
	if absf(moved.x) > absf(moved.y):
		return Facing.RIGHT if moved.x > 0 else Facing.LEFT
	return Facing.DOWN if moved.y > 0 else Facing.UP


func _show_frame(column: int) -> void:
	if _is_sheet:
		frame_coords = Vector2i(column, facing)


func _parent_position() -> Vector2:
	var parent := get_parent() as Node2D
	return parent.global_position if parent != null else global_position
