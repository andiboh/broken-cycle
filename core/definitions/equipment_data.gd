# A piece of equipment: a weapon, an armour, an accessory.
#
# Rules (decided with Andrea, 11 Dec 2026):
#   - equipment is about 1/3 of a character's total stat (example: Lin at
#     level 10 has Attack 26; her weapon gives +10 to +15),
#   - rarity changes mostly the effects, the stats only a little
#     (common +10, uncommon +11, rare +12, epic +13, legendary +15),
#   - each rarity of a weapon is its own data file. A random drop simply
#     picks one of those files: the bag only ever stores ids.
class_name EquipmentData
extends ItemData

# Where it is worn. One item per slot. Weapon, armour, accessory: confirmed
# with Andrea for now (11 Dec 2026).
enum Slot { WEAPON, ARMOR, ACCESSORY }
enum Rarity { COMMON, UNCOMMON, RARE, EPIC, LEGENDARY }

@export var slot: Slot = Slot.WEAPON
@export var rarity: Rarity = Rarity.COMMON
# Who can wear it. Empty = everyone.
@export var allowed_characters: Array[StringName] = []

@export_group("Stats")
# Flat bonuses added to the character's stats while it is worn.
@export var max_hp: int = 0
@export var attack: int = 0
@export var defense: int = 0
@export var magic: int = 0
@export var resistance: int = 0
@export var speed: int = 0

@export_group("Effects")
@export var effects: Array[EquipmentEffect] = []

const STAT_NAMES: Array[StringName] = [&"max_hp", &"attack", &"defense", &"magic", &"resistance", &"speed"]


func _init() -> void:
	category = Category.EQUIPMENT


func can_be_worn_by(character_id: StringName) -> bool:
	return allowed_characters.is_empty() or allowed_characters.has(character_id)
