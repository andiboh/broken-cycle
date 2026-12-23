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
| `chest_closed.tres`, `chest_open.tres` | `tiles/outside.png` | Stand-in chests (a banded crate, an open box): the bought packs have no real chest yet |
| `sign_wood.tres` | `tiles/outside.png` | A wooden signpost |
| `spring_pool.tres` | `tiles/water.png` | A small pond, the healing spring of the open area |
| `statue_chosen_a.tres`, `statue_chosen_b.tres` | `tiles/dungeon.png` | Two winged stone statues: the chosen of the failed cycle on the Hollen monument (stand-ins) |
| `tree_wind_a.tres`, `tree_wind_b.tres` | `tiles/outside.png` | The teal trees of the Nest of Winds |
| `home_*.tres` | `tiles/inside.png` | Furniture of the brothers' house |
