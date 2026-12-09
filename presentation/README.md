# presentation/

Everything the player sees and hears: scenes, UI, animations, effects.

Presentation listens to signals from `core/` and shows what happened.
It never decides game rules. Replacing the whole art style should only
touch this folder, `assets/` and the asset registry.

## Contents

| Path | What it is |
|---|---|
| `battle/battle_scene.tscn` | The battle screen (the scene that starts when you press Play). Plays the battle set in its `setup` property. |
| `battle/battler_view.tscn` | One fighter on screen: sprite, name, HP and guard bars, STAGGERED. |

Graphics are placeholders for now: every sprite is the magenta square from
the asset registry.
