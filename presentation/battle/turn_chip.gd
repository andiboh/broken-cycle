# One square of the turn order at the top of the screen: the fighter's face
# on a blue (party) or red (enemy) tile, gold and bigger for who acts now.
class_name TurnChip
extends Control

const SIZE_NOW := 34
const SIZE_NEXT := 28
# Where the head is inside one 48x48 frame of a battler sheet.
const HEAD_REGION := Rect2(12, 13, 22, 20)


func setup(combatant: Combatant, is_now: bool, number: String) -> void:
	var side := SIZE_NOW if is_now else SIZE_NEXT
	custom_minimum_size = Vector2(side, side)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tile := &"ui_chip_party" if combatant.team == Combatant.Team.PARTY else &"ui_chip_enemy"
	var frame := NinePatchRect.new()
	frame.texture = AssetRegistry.get_asset(&"ui_chip_now" if is_now else tile) as Texture2D
	for edge in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		frame.set_patch_margin(edge, 5)
	frame.size = Vector2(side, side)
	add_child(frame)
	var face := TextureRect.new()
	face.texture = _face_of(combatant)
	face.flip_h = combatant.team == Combatant.Team.ENEMY and not _is_monster(combatant)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.size = Vector2(22, 20)
	face.position = Vector2(side - 22, side - 20) / 2
	add_child(face)
	# "1", "2" tell twin enemies apart.
	if number != "":
		var label := Label.new()
		label.text = number
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 4)
		label.position = Vector2(side - 10, side - 17)
		add_child(label)
	for child in get_children():
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _face_of(combatant: Combatant) -> Texture2D:
	var look := AssetRegistry.get_asset(StringName("battler_%s" % combatant.data_id))
	if look is BattlerLook:
		return look.frame(0)
	var picture := look as Texture2D
	if not BattlerView.is_battler_sheet(picture):
		return picture
	var face := AtlasTexture.new()
	face.atlas = picture
	face.region = HEAD_REGION
	return face


# Monster pictures already look right; hero sheets look left.
func _is_monster(combatant: Combatant) -> bool:
	return AssetRegistry.get_asset(StringName("battler_%s" % combatant.data_id)) is BattlerLook
