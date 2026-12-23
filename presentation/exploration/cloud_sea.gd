# Clouds that drift slowly from left to right inside a rectangle, forever: the
# sea of clouds around a map that stands high in the mountains.
#
# Decoration only. The same script does the far clouds (in a CanvasLayer behind
# the map, where follows_camera gives them a slower scroll than the ground:
# parallax) and the mist at the foot of the cliffs.
class_name CloudSea
extends Node2D

const PICTURE_ID := &"field_cloud"

@export var area := Rect2(0, 0, 640, 360)
@export var amount: int = 12
# Pixels per second of the average cloud.
@export var drift: float = 6.0
@export var color := Color(1, 1, 1, 0.9)
@export var random_seed: int = 1
# Only for clouds in a CanvasLayer: 0 = still on the screen, 1 = as the ground.
@export_range(0.0, 1.0) var follows_camera: float = 0.0
# Left and right edge of a stretch kept free of clouds (where people walk).
@export var gap := Vector2.ZERO

var _clouds: Array[Sprite2D] = []
var _speeds: Array[float] = []
# Exact positions; the sprites get them rounded, or pixel art would shimmer.
var _spots: Array[Vector2] = []


func _ready() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = random_seed
	var picture := AssetRegistry.get_asset(PICTURE_ID) as Texture2D
	for i in amount:
		var cloud := Sprite2D.new()
		cloud.texture = picture
		cloud.flip_h = random.randf() < 0.5
		cloud.modulate = color
		add_child(cloud)
		_clouds.append(cloud)
		_speeds.append(drift * random.randf_range(0.6, 1.4))
		# One slice of the width each, so that they never bunch up.
		_spots.append(Vector2(area.position.x + area.size.x * (i + random.randf()) / amount,
			random.randf_range(area.position.y, area.end.y)))
	_process(0.0)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	var scroll := Vector2.ZERO
	if camera != null and follows_camera > 0.0:
		var top_left := camera.get_screen_center_position() - get_viewport_rect().size / 2.0
		scroll = -top_left * follows_camera
	for i in _clouds.size():
		_spots[i].x += _speeds[i] * delta
		if _spots[i].x > area.end.x:
			_spots[i].x -= area.size.x
		_clouds[i].position = (_spots[i] + scroll).round()
		_clouds[i].modulate.a = color.a * _visibility(_spots[i].x)


# Fades a cloud out near the ends of the area and at the gap.
func _visibility(x: float) -> float:
	var shown := clampf(minf(x - area.position.x, area.end.x - x) / 40.0, 0.0, 1.0)
	if gap != Vector2.ZERO:
		shown *= clampf(maxf(gap.x - x, x - gap.y) / 40.0, 0.0, 1.0)
	return shown
