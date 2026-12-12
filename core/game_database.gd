# GameDatabase: reads every data file in `res://data/` once and lets the game
# find characters, enemies, skills and items by id.
#
#     var db := GameDatabase.load_from()
#     var bram := db.get_character(&"bram")
#
# It is plain logic (no nodes, no graphics), so tests can use it directly.
class_name GameDatabase
extends RefCounted

const DEFAULT_ROOT := "res://data"

var characters: Dictionary[StringName, CharacterData] = {}
var enemies: Dictionary[StringName, EnemyData] = {}
var skills: Dictionary[StringName, SkillData] = {}
# Every item, whatever its category: potions, equipment, materials...
var items: Dictionary[StringName, ItemData] = {}
# The squad attacks (one per trio; one for any trio in the demo).
var team_attacks: Dictionary[StringName, TeamAttackData] = {}


static func load_from(root: String = DEFAULT_ROOT) -> GameDatabase:
	var db := GameDatabase.new()
	for resource in _load_all(root.path_join("skills")):
		db._add(db.skills, resource as SkillData)
	for resource in _load_all(root.path_join("characters")):
		db._add(db.characters, resource as CharacterData)
	for resource in _load_all(root.path_join("enemies")):
		db._add(db.enemies, resource as EnemyData)
	for resource in _load_all(root.path_join("team_attacks")):
		db._add(db.team_attacks, resource as TeamAttackData)
	# Items live in one sub-folder per category (data/items/consumables/,
	# data/items/equipment/...): read them all.
	var items_root := root.path_join("items")
	for folder in DirAccess.get_directories_at(items_root):
		for resource in _load_all(items_root.path_join(folder)):
			db._add(db.items, resource as ItemData)
	return db


func get_character(id: StringName) -> CharacterData:
	return characters.get(id)


func get_enemy(id: StringName) -> EnemyData:
	return enemies.get(id)


func get_skill(id: StringName) -> SkillData:
	return skills.get(id)


func get_item(id: StringName) -> ItemData:
	return items.get(id)


# Every squad attack, for Battle.team_attacks.
func all_team_attacks() -> Array[TeamAttackData]:
	var list: Array[TeamAttackData] = []
	list.assign(team_attacks.values())
	return list


# Adds one entry, refusing broken data loudly instead of hiding it.
func _add(table: Dictionary, entry: Resource) -> void:
	if entry == null:
		push_error("GameDatabase: a data file has the wrong type for its folder.")
		return
	if entry.id == &"":
		push_error("GameDatabase: %s has an empty id." % entry.resource_path)
		return
	if table.has(entry.id):
		push_error("GameDatabase: duplicate id '%s' in %s." % [entry.id, entry.resource_path])
		return
	table[entry.id] = entry


# Loads every .tres file in a folder.
static func _load_all(folder: String) -> Array[Resource]:
	var result: Array[Resource] = []
	for file_name in DirAccess.get_files_at(folder):
		# In an exported game, Godot renames data files to "name.tres.remap".
		file_name = file_name.trim_suffix(".remap")
		if file_name.ends_with(".tres"):
			result.append(load(folder.path_join(file_name)))
	return result
