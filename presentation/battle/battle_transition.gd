# The way into a fight: a flash, then the picture of the map breaks into
# bigger and bigger blocks while the screen goes dark. The battle scene then
# opens with a short fade of its own (see battle_scene.gd).
#
#     var transition := BattleTransition.new()
#     add_child(transition)
#     await transition.play()
#
# It covers everything, so whoever plays it must stop the player first and
# change scene right after.
class_name BattleTransition
extends CanvasLayer

const TransitionShader := preload("res://presentation/battle/battle_transition.gdshader")
const FLASH_SECONDS := 0.2
const BREAK_SECONDS := 0.55

var _sheet: ColorRect
var _material: ShaderMaterial


func _init() -> void:
	# Above the map, its HUD, the touch controls and the dialogue box.
	layer = 30
	_material = ShaderMaterial.new()
	_material.shader = TransitionShader
	_material.set_shader_parameter(&"flash", 0.0)
	_material.set_shader_parameter(&"progress", 0.0)
	_sheet = ColorRect.new()
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Unlike ScreenFade, it stops taps: the fight has already begun.
	_sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	_sheet.material = _material
	add_child(_sheet)


# Returns when the screen is completely dark.
func play() -> void:
	var tween := create_tween()
	# One soft flash only: many quick ones can hurt sensitive eyes.
	tween.tween_property(_material, "shader_parameter/flash", 0.7, FLASH_SECONDS * 0.4).from(0.0)
	tween.tween_property(_material, "shader_parameter/flash", 0.0, FLASH_SECONDS * 0.6)
	tween.tween_property(_material, "shader_parameter/progress", 1.0, BREAK_SECONDS) \
		.from(0.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tween.finished
