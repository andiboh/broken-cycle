# One row of scenery in a battle backdrop: far trees, near trees, bushes...
# Layers are drawn in order, the first one is the farthest.
#
# All distances are in ART pixels: the backdrop is drawn on a 320x180 canvas
# and shown twice as big, so its pixels match the fighters' pixels.
class_name BackdropLayer
extends Resource

# Which pictures to repeat (ids in the AssetRegistry), picked at random.
@export var picture_ids: Array[StringName] = []
# Where the feet of the row stand.
@export var baseline_y: float = 56.0
# Average distance between two pictures, and how much it may vary.
@export var spacing: float = 24.0
@export var jitter: float = 6.0
# Fixed x positions. When filled, spacing and jitter are ignored.
@export var positions: PackedFloat32Array = []
# Walls: the pictures are put exactly side by side, never flipped or moved.
@export var is_wall: bool = false
# A light around every picture (braziers, crystals). Alpha 0 = none.
@export var glow: Color = Color(1, 0.7, 0.3, 0)
@export var glow_radius: float = 30.0
# Flames tremble, crystals don't.
@export var glow_flickers: bool = false
# Hills, mountains or clouds instead of pictures: a wavy shape of this
# colour, as high as ridge_height, with its foot on the baseline.
@export var ridge_color: Color = Color(1, 1, 1, 0)
@export var ridge_height: float = 24.0
# Length of one wave: long = gentle hills, short = clouds.
@export var ridge_wave: float = 90.0
# Pointed tops, for mountains.
@export var ridge_is_sharp: bool = false
# Colour multiplied on the pictures: darker and bluer = farther away.
@export var tint: Color = Color.WHITE
# A veil drawn over this row (and all the rows behind it). Its alpha says
# how thick the mist is at the feet of the row; it fades out upwards.
@export var mist: Color = Color(1, 1, 1, 0)
# How much the row slides when the view leans to one side:
# 0 = still (very far), 1 = moves like the ground under the fighters.
@export_range(0.0, 2.0) var depth: float = 0.5
