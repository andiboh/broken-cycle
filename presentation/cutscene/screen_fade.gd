# A colored sheet over the whole map, used by FadeStep to darken the screen
# and bring the picture back.
#
# It sits on layer 8: above the map, the HUD and the touch controls (5),
# but BELOW the dialogue box (10). So a scene can go black and still show
# text, like the openings of the old Final Fantasy games.
# The sheet never catches clicks or touches.
class_name ScreenFade
extends CanvasLayer

signal fade_finished

var _sheet: ColorRect
var _tween: Tween


func _init() -> void:
	layer = 8
	_sheet = ColorRect.new()
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.color = Color(0, 0, 0, 0)
	add_child(_sheet)


# true while some of the color is on screen (even halfway through a fade).
func is_covering() -> bool:
	return _sheet.color.a > 0.0


# to_black = true: the color covers the screen; false: it goes away.
# `seconds` = 0 changes it at once. `fade_finished` is emitted at the end
# (on the next frame when it is instant, so a listener always gets it).
func fade(to_black: bool, seconds: float, color: Color = Color.BLACK) -> void:
	if _tween != null:
		_tween.kill()
	# The color can change (black, white...), the transparency fades.
	var start_alpha := _sheet.color.a
	_sheet.color = Color(color, start_alpha)
	var end_alpha := 1.0 if to_black else 0.0
	if seconds <= 0.0:
		_sheet.color.a = end_alpha
		fade_finished.emit.call_deferred()
		return
	_tween = create_tween()
	_tween.tween_property(_sheet, "color:a", end_alpha, seconds)
	_tween.finished.connect(fade_finished.emit)
