# data/

Game data, kept out of the code: characters, enemies, skills, items,
equipment, skill trees, encounters, dialogues.

Data files are Godot Resources (`.tres`): editable in the Godot inspector,
type-checked by the engine, and still plain text for version control.
Text shown to the player lives in localization files, not in scripts.

## Layout

| Folder | Holds | Script (in `core/definitions/`) |
|---|---|---|
| `characters/` | Party members: level 1 stats, growth per level, skills, skill tree, personal trait, dragon form | `CharacterData`, `StatGrowth` |
| `enemies/` | Enemy types, with the experience and Scales they give, and extra resisted elements for armoured ones | `EnemyData` |
| `battles/chapter_1/` | The story battles of Chapter I, with their tutorial tips | `BattleSetup`, `BattleTip` |
| `battles/open_zone/` | The enemy groups of the open zone after Brenna, used by its random encounter table | `BattleSetup` |
| `items/` | One sub-folder per bag pocket: `consumables/` (potions), `equipment/` (one file per rarity), `materials/`, `key_items/` | `ItemData`, `ConsumableData`, `EquipmentData`, `EquipmentEffect` |
| `shops/` | What a merchant sells and which material trades it offers | `ShopData`, `BarterOffer` |
| `skills/` | Attacks, spells, techniques (the ones listed in a character's `skills` are innate: known from level 1, outside the tree) | `SkillData` |
| `combos/` | Secret combos: skills in a precise order that end in a powered-up finisher | `ComboSequence` |
| `balance/` | `game_balance.tres`: EVERY general rule number of the game: battle (element multipliers, Defend, combo points and technique costs, transformation bar and duration, squad bar), levels and experience curve, bag and shop rules, effects per equipment rarity. The numbers of one single thing (a character's stats, a sword's attack) stay in that thing's own file | `GameBalance` |
| `transformations/` | Dragon forms: per shrine level, the stat bonus, the form's skills and extra turns | `TransformationData`, `TransformationLevel` |
| `team_attacks/` | Squad attacks: the trio they belong to (empty = any trio) and the skill they use | `TeamAttackData` |
| `skill_trees/` | One skill tree per character: nodes in four branches (Combo, Magic, Support, Soul), with cost, previous node, shrine level and rewards | `SkillTree`, `SkillTreeNode` |
| `new_game.tres` | How a new game starts: party, place, Scales, items and prologue | `NewGameData` |
| `localization/` | `text.csv`: every visible text, one column per language | - |
| `cutscenes/chapter_1/`, `dialogues/chapter_1/` | The scenes and lines of Chapter I (the test ones stay in the parent folders) | `CutsceneData`, `DialogueData` |
| `cutscenes/` | Cutscenes: a list of steps (move, wait, dialogue, set flag, battle, heal party, camera, fade, face, show/hide a character, join the party, give items, go to another map, open a narration) and story conditions; each step can also depend on a flag | `CutsceneData` |
| `dialogues/` | Conversations: lines (speaker, text key, portrait) and story conditions | `DialogueData` |
| `narrations/` | Pages of picture and text shown outside any map: the prologue, the end of the chapter | `NarrationData`, `NarrationPage` |
| `encounters/` | Random encounter tables: which battles an area can start and how many steps apart | `EncounterTable` |

Every file has a unique `id`. `GameDatabase` (in `core/`) loads all of them
and finds them by id. The numbers in the current files are placeholders.

## Adding an enemy

1. In the Godot FileSystem, right-click `data/enemies/` -> **New Resource** -> `EnemyData`.
2. Fill in `id`, `name_key`, stats and skills in the inspector.
3. Add the `name_key` to `localization/text.csv` with its text in every language.
4. Run the tests: `test_game_data.gd` checks the new file.
