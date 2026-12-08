# Tests for the AssetRegistry autoload.
# Each test builds its own small catalog, so the results never depend on
# which art happens to be in the project.
extends GutTest

const RegistryScript := preload("res://assets/asset_registry.gd")
const PLACEHOLDER_PATH := "res://assets/placeholder/placeholder.svg"

var registry: RegistryScript


func before_each() -> void:
	# A fresh registry for every test, not the global autoload,
	# so tests cannot affect each other.
	registry = autofree(RegistryScript.new())
	var catalog := AssetCatalog.new()
	catalog.entries = {
		&"placeholder": PLACEHOLDER_PATH,
		&"hero_test_idle": PLACEHOLDER_PATH,
		&"hero_broken": "res://assets/does_not_exist.png",
	}
	registry.use_catalog(catalog)


func test_known_id_returns_its_path() -> void:
	assert_eq(registry.get_asset_path(&"hero_test_idle"), PLACEHOLDER_PATH)


func test_unknown_id_returns_empty_path() -> void:
	assert_false(registry.has_asset(&"nobody"))
	assert_eq(registry.get_asset_path(&"nobody"), "")


func test_known_id_loads_the_asset() -> void:
	var asset := registry.get_asset(&"hero_test_idle")
	assert_true(asset is Texture2D, "An SVG file should load as a texture.")


func test_unknown_id_falls_back_to_placeholder() -> void:
	var asset := registry.get_asset(&"nobody")
	assert_eq(asset, load(PLACEHOLDER_PATH))


func test_missing_file_falls_back_to_placeholder() -> void:
	var asset := registry.get_asset(&"hero_broken")
	assert_eq(asset, load(PLACEHOLDER_PATH))


func test_find_missing_files_reports_broken_entries() -> void:
	assert_eq(registry.find_missing_files(), [&"hero_broken"] as Array[StringName])


func test_real_catalog_has_no_missing_files() -> void:
	# The most useful test of all: checks the catalog the game really uses.
	registry.use_catalog(load("res://assets/asset_catalog.tres"))
	assert_eq(registry.find_missing_files(), [] as Array[StringName],
		"Every id in asset_catalog.tres must point to an existing file.")


func test_autoload_is_available() -> void:
	assert_not_null(AssetRegistry, "AssetRegistry should be registered as an autoload.")
	assert_true(AssetRegistry.has_asset(&"placeholder"))
