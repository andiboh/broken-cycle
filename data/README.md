# data/

Game data, kept out of the code: characters, enemies, skills, items,
equipment, skill trees, encounters, dialogues.

Data files are Godot Resources (`.tres`): editable in the Godot inspector,
type-checked by the engine, and still plain text for version control.
Text shown to the player lives in localization files, not in scripts.

## Layout

| Folder | Holds | Script (in `core/definitions/`) |
|---|---|---|
| `characters/` | Party members | `CharacterData` |
| `enemies/` | Enemy types | `EnemyData` |
| `skills/` | Attacks, spells, techniques | `SkillData` |
| `localization/` | `text.csv`: every visible text, one column per language | - |
| `cutscenes/` | Cutscenes: a list of steps (move, wait, dialogue, set flag, battle, heal party) and story conditions | `CutsceneData` |
| `dialogues/` | Conversations: lines (speaker, text key, portrait) and story conditions | `DialogueData` |
| `encounters/` | Random encounter tables: which battles an area can start and how many steps apart | `EncounterTable` |

Every file has a unique `id`. `GameDatabase` (in `core/`) loads all of them
and finds them by id. The numbers in the current files are placeholders.

## Adding an enemy

1. In the Godot FileSystem, right-click `data/enemies/` -> **New Resource** -> `EnemyData`.
2. Fill in `id`, `name_key`, stats and skills in the inspector.
3. Add the `name_key` to `localization/text.csv` with its text in every language.
4. Run the tests: `test_game_data.gd` checks the new file.
