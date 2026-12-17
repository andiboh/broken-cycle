# assets/atlas/

Single pictures cut out of a bigger sprite sheet, without making new image
files: each `.tres` is an `AtlasTexture` that points to a sheet in
`assets/time_fantasy/` and the rectangle (`region`, in pixels) to show.

They are tracked in git (they hold only a path and four numbers); the sheets
they point to are not (see `assets/time_fantasy/README.md`). The code never
uses these paths: the asset catalog maps an id such as `field_tree_oak` to
them, like every other picture.

| File | Sheet | What |
|---|---|---|
| `tree_oak.tres`, `tree_pine.tres`, `tree_small_pine.tres`, `tree_autumn.tres` | `tiles/outside.png` | Trees for the open area maps (`field_tree.tscn`) |
