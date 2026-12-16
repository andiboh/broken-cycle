# core/

Pure game logic: battle rules, stats, turn order, progression, story state.

**Rule:** nothing in this folder may know about sprites, animations, sounds or
visual nodes. Logic talks to the outside world only through signals.
Everything here must be testable without graphics (see `tests/`).

## Contents

| Path | What it is |
|---|---|
| `definitions/` | Resource classes for game data (characters, stat growth, skill trees, enemies, skills, items, equipment and its effects, shops and barter offers, boss rewards, battle setups, encounters, dialogues, cutscenes and their steps, secret combo sequences, dragon forms and their levels, squad attacks, and `GameBalance`, the class of the balance file with every general rule number). |
| `game_database.gd` | Loads all data in `res://data/` and finds it by id. |
| `battle/` | The battle rules: `Battle` (turns, skills, items, Defend, combo points, secret combos, transformation, squad bar and squad attack, swapping with the bench), `Combatant`, `TurnTimeline`, `BattleRules` (the formulas: damage, elements and the extra resistances of armoured enemies, guard, Defend, the party shield; the numbers come from `GameBalance`), `EnemyAI`. |
| `state/game.gd` → `travel_to` | Opens another map with the player at a named entry and a fade; the new place writes the automatic save. |
| `tutorial/` | `BattleTutorial`: listens to a battle and queues its tutorial tips (`BattleTip`: a line said by a character + the rule) when they are needed; each tip is shown once in the whole playthrough. |
| `cutscene/` | `CutsceneRunner`: goes through the steps of a cutscene in order, skips the steps whose story flags don't allow them, and does the steps that only change the story (flags, healing, companions joining, gifts). |
| `dialogue/` | `DialogueRunner`: plays a dialogue line by line and sets its story flag at the end. |
| `exploration/` | `EncounterSystem`: counts steps and decides when a random encounter starts (and which one). Repellents too. |
| `state/battle_party.gd` | `BattleParty`: who fights (the current team, at its level, when a battle file has no party), HP and transformation bars that carry over between battles, the bench, and experience, Scales and boss rewards after a win, items used in battle. |
| `inventory/` | `Inventory` (the shared bag: items by id, at most 99 each, and the Scales), `EquipmentRules` (wearing and removing equipment, its stat bonuses and effects), `ItemUse` (potions used outside battle, from the menu) and `Shop` (buy, sell at half price, barter). |
| `input/` | `VirtualStick`: the maths of the touch joystick (thumb position -> strength of each `move_*` action), tested without a screen. |
| `progression/` | `Progression` (max level, experience curve, stats per level, the character sheet as it is now) and `SkillTreeRules` (skill points, buying nodes, reset, node bonuses). |
| `state/` | The playthrough: `GameState` (party, active team, story flags, location, play time, `Bestiary` with the weaknesses found, `ComboBook` with the secret combos pulled off), `SaveSystem` (JSON saves in `user://saves/`), `GameSettings` (device settings in `user://settings.cfg`, separate from the saves) and the `Game` autoload that holds the current state and moves between maps and battles. |
