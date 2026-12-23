# A small bar drawn pixel by pixel: dark frame, coloured fill with a light
# edge on top, and a pale "ghost" that shrinks slowly after a loss, so the
# eye sees how much was lost. Used for HP, guard, dragon form and squad bar.
class_name PixelBar
extends Control

const FRAME_COLOR := Color(0.04, 0.035, 0.08)
const EMPTY_COLOR := Color(0.17, 0.17, 0.26)
const GHOST_COLOR := Color(1, 0.93, 0.8)
const GHOST_TIME := 0.5

@export var fill_color: Color = Color(0.35, 0.8, 0.4):
	set(new_color):
		fill_color = new_color
		queue_redraw()
@export var max_value: float = 100.0:
	set(new_max):
		max_value = maxf(new_max, 1.0)
		queue_redraw()
@export var value: float = 0.0:
	set(new_value):
		var old := value
		value = clampf(new_value, 0.0, max_value)
		if is_inside_tree() and value < old:
			_start_ghost(maxf(old, _ghost))
		elif value >= _ghost:
			_ghost = value
		queue_redraw()

var _ghost: float = 0.0
var _ghost_tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func is_full() -> bool:
	return value >= max_value


func _start_ghost(from: float) -> void:
	if _ghost_tween != null:
		_ghost_tween.kill()
	_ghost_tween = create_tween()
	_ghost_tween.tween_method(_set_ghost, from, value, GHOST_TIME).set_delay(0.25)
	_ghost = from


func _set_ghost(new_ghost: float) -> void:
	_ghost = new_ghost
	queue_redraw()


func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size.floor())
	draw_rect(area, FRAME_COLOR)
	var inside := area.grow(-1)
	draw_rect(inside, EMPTY_COLOR)
	_draw_part(inside, _ghost, GHOST_COLOR)
	_draw_part(inside, value, fill_color)
	if value > 0.0 and inside.size.y >= 3:
		var width := _width_of(value, inside.size.x)
		draw_rect(Rect2(inside.position, Vector2(width, 1)), fill_color.lightened(0.45))
		draw_rect(Rect2(inside.position + Vector2(0, inside.size.y - 1), Vector2(width, 1)), fill_color.darkened(0.3))


func _draw_part(inside: Rect2, amount: float, color: Color) -> void:
	if amount > 0.0:
		draw_rect(Rect2(inside.position, Vector2(_width_of(amount, inside.size.x), inside.size.y)), color)


# At least one pixel while something is left: 1 HP must not look like 0.
func _width_of(amount: float, full_width: float) -> float:
	return maxf(1.0, roundf(full_width * minf(amount / max_value, 1.0)))
