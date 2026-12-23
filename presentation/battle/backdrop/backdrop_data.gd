# The scenery of a battle: sky, rows of scenery, ground, light and particles.
# Every place has its own file in data/backdrops/, so a new backdrop needs
# no code: duplicate a file, change it in the Inspector, and add its id
# ("backdrop_<location id>") to the asset catalog.
class_name BackdropData
extends Resource

@export_group("Sky")
@export var sky_top: Color = Color(0.1, 0.2, 0.25)
@export var sky_bottom: Color = Color(0.5, 0.7, 0.6)

# Little stars in the upper sky. 0 = none.
@export var star_amount: int = 0

@export_group("Scenery")
@export var layers: Array[BackdropLayer] = []
# Same number = same random arrangement every time.
@export var random_seed: int = 1

@export_group("Ground")
# The tile sheet (id in the AssetRegistry) and the 16x16 cells to use.
@export var ground_sheet_id: StringName = &"tiles_terrain"
@export var horizon_y: float = 50.0
# One cell per row of ground, from the horizon down; the last one repeats.
# Dark tiles first make the ground sink into the distance.
@export var ground_rows: Array[Vector2i] = []
# Colour multiplied on the ground. A quiet ground makes the fighters stand out.
@export var ground_tint: Color = Color.WHITE
# Flowers, stones, tufts: scattered on the plain rows.
@export var detail_cells: Array[Vector2i] = []
@export_range(0.0, 1.0) var detail_chance: float = 0.08

@export_group("Light")
# Slanted rays of light from above. Alpha 0 = none.
@export var ray_color: Color = Color(1, 1, 0.8, 0)
# Darkness at the edges of the screen, to bring the eye to the middle.
@export var vignette: Color = Color(0.02, 0.04, 0.1, 0.55)
# Colour multiplied on the fighters, so they belong to the place
# (bluish at night, warm at sunset).
@export var fighters_tint: Color = Color.WHITE

@export_group("Particles")
# Pollen, fireflies, snow... 0 = none.
@export var particle_amount: int = 0
@export var particle_color: Color = Color.WHITE
@export var particle_velocity: Vector2 = Vector2(6, -4)
