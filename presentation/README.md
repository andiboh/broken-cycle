# presentation/

Everything the player sees and hears: scenes, UI, animations, effects.

Presentation listens to signals from `core/` and shows what happened.
It never decides game rules. Replacing the whole art style should only
touch this folder, `assets/` and the asset registry, and the test map uses two simple tiles (grass, rock).

Controls always use input actions (`move_left`, ...), never specific keys,
because the game will also be played on phones and tablets.

## Contents

| Path | What it is |
|---|---|
| `battle/battle_scene.tscn` | The battle screen. Plays the battle started from a map (`Game.pending_battle`) or, run on its own, the one in its `setup` property. |
| `battle/battler_view.tscn` | One fighter on screen: sprite, name, HP and guard bars, STAGGERED. |
| `exploration/test_field.tscn` | A test map (the scene that starts when you press Play): tile ground with rocks, the player, a camera, random encounters. |
| `exploration/field_scene.gd` | Script for any walkable map: places the player, limits the camera, counts steps for encounters. |
| `exploration/field_npc.tscn` | Someone to talk to on a map: blocks the way, has a talk area and a list of dialogues. |
| `cutscene/cutscene_director.gd` | Does the cutscene steps on screen (walks with Tweens, waits, dialogues) and tells the runner when each is done. |
| `exploration/cutscene_trigger.gd` | An invisible zone on a map that starts a cutscene when the player walks in. |
| `game_over/game_over_screen.tscn` | Shown after losing a normal battle: Load last save, plus Retry for story battles (started by a cutscene). |
| `exploration/field_prop.gd` | A simple picture on a map (spring, sign...), looked up by asset id. |
| `dialogue/dialogue_box.tscn` | The dialogue box: name, portrait, letters appearing one by one. Goes on with `interact` or a tap. |
| `exploration/field_player.tscn` | The character you walk with: free movement through the `move_*` input actions, one step every 16 px. |

Graphics are placeholders for now: every sprite is the magenta square from
the asset registry, and the test map uses two simple tiles (grass, rock).

Controls always use input actions (`move_left`, ...), never specific keys,
because the game will also be played on phones and tablets.
