# presentation/

Everything the player sees and hears: scenes, UI, animations, effects.

Presentation listens to signals from `core/` and shows what happened.
It never decides game rules. Replacing the whole art style should only
touch this folder, `assets/` and the asset registry.

Controls always use input actions (`move_left`, `interact`, `menu`, `cancel`...), never specific keys,
because the game will also be played on phones and tablets.

## Contents

| Path | What it is |
|---|---|
| `battle/battle_scene.tscn` | The battle screen. Plays the battle started from a map (`Game.pending_battle`) or, run on its own, the one in its `setup` property. |
| `battle/battler_view.tscn` | One fighter on the field: animated sprite, shadow, attack and hit movements, tags over the head (BREACH, DEF, form turns), the dragon form look (`form_glow.gdshader`, halo, sparks) and, for enemies, the plate with name, HP, guard and element. |
| `battle/battler_look.gd` | `BattlerLook`: how a monster is drawn (picture, frames). One file per enemy in `assets/battlers/`. |
| `battle/party_status_row.gd`, `battle/turn_chip.gd` | One line of the party panel; one face of the turn order. |
| `battle/backdrop/` | The scenery behind the fighters (and behind the title: `backdrop_title`). `BackdropData` (files in `data/backdrops/`) describes a place, `BattleBackdrop` draws it with parallax. The battle looks up `backdrop_<location id>` in the asset catalog, or `backdrop_default`. |
| `ui/pixel_bar.gd` | `PixelBar`: the bar used for HP, guard, dragon form and squad. |
| `title/title_screen.tscn` | The title screen (the scene that starts when you press Play): New game, and Load with the automatic slot and the three manual ones. |
| `narration/narration_screen.tscn` | A picture with text that writes itself, page after page: the prologue and the end of the chapter. Plays `Game.pending_narration`. |
| `menu/pause_menu.tscn` | The pause menu, opened on a map with the `menu` action: Items, Equipment, Skills, Squad, Status, Save. Each page is a script in `menu/pages/`, built in code from the current state. |
| `ui/game_theme.tres` | The look of every screen: pixel font (sizes 16, 32, 48...), panels, buttons, scroll bars. It is the project's default theme (Project Settings, GUI > Theme > Custom), so scenes get it by themselves. |
| `ui/ui_text.gd` | `UiText`: the same words everywhere (names, places, play time, save slot lines). |
| `exploration/test_field.tscn` | A test map: tile ground with rocks, the player, a camera, random encounters. |
| `exploration/field_scene.gd` | Script for any walkable map: places the player, limits the camera, counts steps for encounters, shows only the characters the story allows, plays the map's opening scene. |
| `exploration/field_npc.tscn` | Someone to talk to on a map: blocks the way, has a talk area and a list of dialogues. |
| `cutscene/cutscene_director.gd` | Does the cutscene steps on screen (walks, waits, dialogues, camera moves, fades, turning, appearing) and tells the runner when each is done (`EffectStep`: sparks and a short glow on a character); at the end it brings back the light and the camera. |
| `cutscene/screen_fade.gd` | The colored sheet used for fades: above the map, below the dialogue box. |
| `exploration/map_exit.gd` | An invisible zone that leads to another map (the end of a road, a door): walking in is enough. It names the place and the arrival spot there, and can stay closed until a story flag is set. |
| `exploration/map_entry.gd` | A named spot where the player appears when arriving on a map, and which way they look. |
| `exploration/maps/` | The real maps of the game, one scene per place (`nameless_cave.tscn`: Chapter I's opening cave; `brenna.tscn`: the village of Bram and Lin, night and morning; `brenna_brothers_house.tscn`: their house; `brenna_woods.tscn` and `hollen_hills.tscn`: the open area east of Brenna, with random encounters, two chests, a signpost and a healing spring; their root node sorts by height (Y Sort), so Nemo walks behind the trees). |
| `exploration/field_interactable.gd` | Something on the map you examine with the interact button (a glint, a chest, a sign): it plays the first available cutscene from its list. |
| `exploration/test_clearing.tscn` | A second, small test map linked to the test field. |
| `exploration/cutscene_trigger.gd` | An invisible zone on a map that starts a cutscene when the player walks in. Two triggers on the same spot with opposite story conditions make a "soft gate" (Brenna's square: first find the brothers). |
| `exploration/story_visibility.gd` | Shows or hides its parent (a night tint, a group of lights) depending on story flags, when the map opens and again whenever one of its flags changes (an opened chest shows its open lid at once). |
| `game_over/game_over_screen.tscn` | Shown after losing a normal battle: Load last save, plus Retry for story battles (started by a cutscene). |
| `exploration/field_prop.gd` | A simple picture on a map (spring, sign...), looked up by asset id. |
| `exploration/field_furniture.gd` | `FieldFurniture`: a piece of furniture. Its position is the middle of its feet; if solid, it blocks the way with its lower part, sized from the picture. |
| `exploration/cloud_sea.gd` | `CloudSea`: clouds that drift inside a rectangle (the sky around the Nest of Winds, the mist at the foot of its cliffs). |
| `exploration/field_tree.tscn` | A tree for the maps: a `FieldProp` picture (`field_tree_oak`, `field_tree_pine`...) with a small collision on the trunk only. |
| `dialogue/dialogue_box.tscn` | The dialogue box: name, portrait, letters appearing one by one. Goes on with `interact` or a tap. |
| `touch/touch_controls.tscn` | The on-screen controls for phones and tablets, added by every map when the device has a touch screen: a floating joystick (appears under the left thumb, left half of the screen) and the Interact and Menu buttons on the right, plus a first-time hint. They press the same input actions as the keyboard. To try them on a PC with the mouse, turn on `broken_cycle/debug/touch_controls_on_pc` in the Project Settings (Advanced Settings). |
| `exploration/field_player.tscn` | The character you walk with: free movement through the `move_*` input actions, one step every 16 px. |
