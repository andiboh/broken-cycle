# core/

Pure game logic: battle rules, stats, turn order, progression, story state.

**Rule:** nothing in this folder may know about sprites, animations, sounds or
visual nodes. Logic talks to the outside world only through signals.
Everything here must be testable without graphics (see `tests/`).

## Contents

| Path | What it is |
|---|---|
| `definitions/` | Resource classes for game data (characters, enemies, skills, battle setups). |
| `game_database.gd` | Loads all data in `res://data/` and finds it by id. |
| `battle/` | The battle rules: `Battle`, `Combatant`, `TurnTimeline`, `BattleRules`, `EnemyAI`. |
| `exploration/` | `EncounterSystem`: counts steps and decides when a random encounter starts (and which one). Repellents too. |
| `state/` | The playthrough: `GameState` (party, active team, story flags, location, play time), `SaveSystem` (JSON saves in `user://saves/`) and the `Game` autoload that holds the current state and moves between maps and battles. |
