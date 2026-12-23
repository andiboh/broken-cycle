# assets/

Images, sounds, music and fonts.

Code never uses file paths to assets directly. Every asset is looked up by
a logical id (for example `hero_nemo_idle`) through the asset registry, so
an art upgrade only changes the registry and the files here.

## Adding an asset

1. Put the file in a subfolder here (for example `assets/heroes/nemo_idle.png`).
2. Open `asset_catalog.tres` in the Godot inspector and add an entry:
   id `hero_nemo_idle` -> path `res://assets/heroes/nemo_idle.png`.
3. In presentation code, ask for it by id:
   `AssetRegistry.get_asset(&"hero_nemo_idle")`.

A missing or unknown asset shows the magenta `placeholder` instead of crashing,
and the test `test_real_catalog_has_no_missing_files` flags broken paths.

## Original pictures

`original/` holds pictures drawn for this project (so they are tracked in git,
unlike the bought art). `original/dragon_shell.png` (id `field_dragon_shell`)
is a stand-in for the cave's centrepiece until the real art is chosen.
`original/frost_wall.png` (id `field_frost_wall`) and `original/frost_shard.png`
(id `field_frost_shard`) are stand-ins for the black frost of the Whispering
Tunnel: a wall of dark crystals that blocks the way, and a small cluster used
as decoration. `original/story_*.png` (320x120, ids `story_*`) are stand-ins for the
prologue's illustrations.

`original/ui/` holds the panels and buttons of every screen, and the turn tiles
of the battle. `original/cloud.png` is the cloud around the Nest of Winds.

## Portraits

`portraits/` holds the faces of the dialogue box: 64x64 pixels, transparent
background, few flat colours (ids `portrait_nemo`, `portrait_bram`,
`portrait_lin`, `portrait_vesh`). They were generated for this project and then
retouched by hand, so they are tracked in git. A dialogue line picks one with
`portrait_id`.

## Font

`fonts/broken_cycle_pixel.ttf` is Jersey 10 (SIL Open Font License, see
`fonts/OFL.txt`) with its grid rescaled: at size 16, or a multiple, every font
pixel is exactly one screen pixel.

## Tilesets

`tilesets/field_tiles.tres` (outdoor maps) and `tilesets/cave_tiles.tres`
(caves: dark ceiling, rock wall, floor, crystals, pebbles; walls and crystals
block the way) cut the Time Fantasy sheets into 16x16 tiles.

## Pictures cut from a sheet

`atlas/` holds `AtlasTexture` files: each one shows a rectangle of a bigger
sheet (the trees of `tiles/outside.png`, ids `field_tree_*`) without making a
new image file. See `atlas/README.md`.

## Effects

`fx/spark.png` (id `fx_spark`) is the spark of the dragon form aura, drawn
for this project. A future picture for a form can be added as
`battler_form_<character id>` (for example `battler_form_lin`): the battle
uses it automatically instead of the normal sprite with effects.
