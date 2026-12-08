# The list of every asset in the game: logical id -> file path.
#
# This is data, not code. The real catalog is the file
# `res://assets/asset_catalog.tres`, which you can edit in the Godot inspector.
# Upgrading the art (new sprites, HD-2D, an artist's work) means changing the
# paths in that file, never the game code.
class_name AssetCatalog
extends Resource

# Keys are logical ids such as &"hero_nemo_idle".
# Values are file paths inside the project, such as "res://assets/heroes/nemo_idle.png".
@export var entries: Dictionary[StringName, String] = {}
