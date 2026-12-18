# UiText: small helpers that turn game data into the words on screen.
#
# Several screens (pause menu, title screen, save slots) need the same
# words: a member's name, a place's name, the play time. Writing them once
# here keeps them identical everywhere.
class_name UiText
extends RefCounted

const STAT_KEYS: Dictionary[StringName, String] = {
	&"max_hp": "STAT_MAX_HP",
	&"attack": "STAT_ATTACK",
	&"defense": "STAT_DEFENSE",
	&"magic": "STAT_MAGIC",
	&"resistance": "STAT_RESISTANCE",
	&"speed": "STAT_SPEED",
}


# 3725 seconds -> "1:02:05" (hours:minutes:seconds).
static func play_time(seconds: float) -> String:
	var total := int(seconds)
	return "%d:%02d:%02d" % [total / 3600, (total / 60) % 60, total % 60]


# `state` decides names that the story has not revealed yet (Nemo is
# "???" until Bram names him). Without a state the real name is shown.
static func member_name(id: StringName, database: GameDatabase, state: GameState = null) -> String:
	var data := database.get_character(id) if database != null else null
	return tr_key(data.name_key_for(state) if state != null else data.name_key) if data != null else String(id)


# Every place has a key LOCATION_<ID> in text.csv: "test_field" ->
# LOCATION_TEST_FIELD.
static func location_name(id: StringName) -> String:
	return tr_key("LOCATION_" + String(id).to_upper())


static func item_name(id: StringName, database: GameDatabase) -> String:
	var item := database.get_item(id) if database != null else null
	return tr_key(item.name_key) if item != null else String(id)


static func stat_name(stat: StringName) -> String:
	return tr_key(STAT_KEYS.get(stat, String(stat)))


# What a piece of equipment gives and who can wear it, for the shop:
#     "Attack +6 · Max HP +5% · For: Nemo"
static func equipment_summary(item: EquipmentData, database: GameDatabase) -> String:
	var parts: PackedStringArray = []
	for stat in EquipmentData.STAT_NAMES:
		var value: int = item.get(stat)
		if value != 0:
			parts.append("%s %+d" % [stat_name(stat), value])
	for effect in item.effects:
		if effect.description_key != "":
			parts.append(tr_key(effect.description_key))
		elif effect.kind == EquipmentEffect.Kind.STAT_PERCENT:
			parts.append("%s %+d%%" % [stat_name(effect.stat), effect.value])
	if item.allowed_characters.is_empty():
		parts.append(tr_key("UI_FOR_EVERYONE"))
	else:
		var names: PackedStringArray = []
		for id in item.allowed_characters:
			names.append(member_name(id, database))
		parts.append(tr_key("UI_FOR_WHO") % ", ".join(names))
	return " · ".join(parts)


# One line describing a save slot, for the Save page and the Load screen:
#     "Slot 1 · Test meadow · Nemo Lv 3 · 0:12:05"
static func slot_line(slot: int, summary: Dictionary, database: GameDatabase) -> String:
	var slot_label := tr_key("UI_SLOT_AUTO") if slot == 0 else tr_key("UI_SLOT_N") % slot
	if summary.is_empty():
		return "%s · %s" % [slot_label, tr_key("UI_SLOT_EMPTY")]
	return "%s · %s · %s · %s" % [
		slot_label,
		location_name(summary.location),
		tr_key("UI_SLOT_LEVEL") % [member_name(summary.leader_id, database), summary.leader_level],
		play_time(summary.play_time_seconds),
	]


# tr() belongs to Object instances; static functions reach the same
# translations through the TranslationServer.
static func tr_key(key: String) -> String:
	return TranslationServer.translate(key)
