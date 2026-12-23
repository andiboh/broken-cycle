# assets/time_fantasy/

Pixel art from the **Time Fantasy** packs by finalbossblues
(https://finalbossblues.itch.io), bought for this project.

**License:** usable and editable in this game (commercial use too), but the
files must NOT be redistributed or shared on their own.

**The images are not in git.** This folder is in `.gitignore` (only this
README is tracked), so the repository never contains the bought art and can
become public one day. Each copy of the project gets the images separately:

1. Get `time_fantasy.zip` from the project's private shared folder.
2. Extract it inside `assets/`, so you get `assets/time_fantasy/tiles`,
   `assets/time_fantasy/field`, `assets/time_fantasy/battlers` and
   `assets/time_fantasy/monsters`.
3. Open Godot: it imports the new images by itself.

Without the images the game still runs: missing pictures show the magenta
placeholder (the test `test_real_catalog_has_no_missing_files` will point
them out).

The files here were rearranged from the original packs so the game can use
them simply. Nothing in the code points at these files: the asset catalog
(`assets/asset_catalog.tres`) maps logical ids to them.

| Folder | What | Layout |
|---|---|---|
| `tiles/` | Map tilesets (16x16 grid) + `terrain_autotile.png` | Used by `assets/tilesets/field_tiles.tres`, the TileSet of the maps (tracked in git) |
| `field/` | One walking character per file (`hero_NN`, `npc_NN`, `military_NN`, `bonus_NN`) | 3 columns x 4 rows of 26x36 frames. Rows: down, left, right, up. Columns: left foot, standing, right foot |
| `field/monster_*` | The enemies seen on the maps during story scenes, in the same colours as in battle | Same 3 x 4 layout, frames of any size: the feet touch the last line of the frame |
| `battlers/` | One side-view battler per file (`hero_NN`), same numbers as `field/hero_NN` | 3 columns x 13 rows of 48x48 frames. Rows: idle, idle (weapon ready), walk, attack, attack 2, bow, magic, item, hit, status, crouch, cheer, dead |
| `monsters/` | One monster per file, named after our enemy, from *Time Fantasy RPG Sprites 2* (recoloured, bosses enlarged) | 3 frames side by side, looking right. `assets/battlers/<enemy>.tres` (a BattlerLook) says how to show it |

## Painting maps

`assets/tilesets/field_tiles.tres` has one terrain set with three terrains: **grass**,
**dirt** and **stone**. In the TileMap editor, open the *Terrains* tab, pick
a terrain and paint: the edges between grass and dirt or stone are chosen
automatically. Rocks and bushes (source 1) block the way; flowers don't.
Paint obstacles and decorations on the `Details` layer, above `Ground`.

## Who is who (decided)

| Character | File number |
|---|---|
| Nemo | 10 |
| Bram | 12 |
| Lin | 20 |
| Vesh | 18 (for now) |
| Traveler (test NPC) | npc 08 |
| `props/` | Village pieces put together from the tilesets: houses (roof + wall in one picture), the brazier, the hearth fire | Single pictures, used by `FieldProp` through the catalog |
