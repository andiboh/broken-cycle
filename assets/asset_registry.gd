# AssetRegistry: the only place in the game that turns an asset id into a file.
#
# Registered as an autoload (a script Godot creates once at startup and keeps
# alive for the whole game), so any scene can write:
#     var texture := AssetRegistry.get_asset(&"hero_nemo_idle") as Texture2D
#
# Only presentation code uses this. Game logic in `core/` never touches assets.
extends Node

const DEFAULT_CATALOG_PATH := "res://assets/asset_catalog.tres"

# Shown instead of any asset that is missing, so the game keeps running
# while the art is not ready yet.
const PLACEHOLDER_ID := &"placeholder"

var _catalog: AssetCatalog


func _ready() -> void:
	use_catalog(load(DEFAULT_CATALOG_PATH) as AssetCatalog)


# Swaps the catalog in use. The game calls this once at startup;
# tests call it to work with a small catalog of their own.
func use_catalog(catalog: AssetCatalog) -> void:
	_catalog = catalog


func has_asset(id: StringName) -> bool:
	return _catalog != null and _catalog.entries.has(id)


# Returns the file path for an id, or an empty string if the id is unknown.
func get_asset_path(id: StringName) -> String:
	if not has_asset(id):
		return ""
	return _catalog.entries[id]


# Loads and returns the asset for an id.
# Godot keeps loaded resources in memory, so asking twice for the same id is cheap.
# An unknown id, or an id whose file is missing, returns the placeholder
# and prints a warning, instead of crashing the game.
func get_asset(id: StringName) -> Resource:
	var path := get_asset_path(id)
	if path.is_empty():
		push_warning("AssetRegistry: unknown asset id '%s'." % id)
		return _load_placeholder()
	if not ResourceLoader.exists(path):
		push_warning("AssetRegistry: asset '%s' points to a missing file: %s" % [id, path])
		return _load_placeholder()
	return load(path)


# Lists every id whose file does not exist. A test runs this on the real
# catalog, so a broken path is caught before anyone plays the game.
func find_missing_files() -> Array[StringName]:
	var missing: Array[StringName] = []
	if _catalog == null:
		return missing
	for id in _catalog.entries:
		if not ResourceLoader.exists(_catalog.entries[id]):
			missing.append(id)
	return missing


func _load_placeholder() -> Resource:
	if has_asset(PLACEHOLDER_ID) and ResourceLoader.exists(_catalog.entries[PLACEHOLDER_ID]):
		return load(_catalog.entries[PLACEHOLDER_ID])
	return null
