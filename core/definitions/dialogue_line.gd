# One line of a dialogue: who speaks, what they say, which face to show.
#
# Only KEYS are stored here, never the words themselves: the text lives in
# data/localization/text.csv, so every line can be translated.
class_name DialogueLine
extends Resource

# Localization key of the speaker's name (e.g. "CHAR_BRAM_NAME").
# Empty = narrator: the box shows no name.
@export var speaker_key: String = ""
# Localization key of what is said (e.g. "DLG_TEST_TRAVELER_HELLO_1").
@export var text_key: String = ""
# Asset id of the portrait (e.g. &"portrait_bram"). Empty = no portrait.
@export var portrait_id: StringName = &""
