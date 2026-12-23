# Draws a BackdropData behind the fighters.
#
# Each row of scenery is a child node that draws itself once; Godot keeps the
# drawing, so moving a row afterwards costs almost nothing (good for phones).
# lean() slides the rows by different amounts: near things move more than far
# ones, and the flat picture gains depth. This trick is called parallax.
class_name BattleBackdrop
extends Node2D

# The art canvas, and how many screen pixels one art pixel takes.
const CANVAS := Vector2(320, 180)
const PIXEL_SCALE := 2.0
# Extra scenery past the edges, so leaning never uncovers a hole.
const OVERSCAN := 24.0
const TILE := 16
const LEAN_TIME := 0.6

var data: BackdropData

# The nodes that slide, with their depth.
var _sliding: Dictionary[Node2D, float] = {}
var _lean_tween: Tween
var _lean: float = 0.0


func show_backdrop(new_data: BackdropData) -> void:
	data = new_data
	scale = Vector2.ONE * PIXEL_SCALE
	_sliding.clear()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	if data == null:
		return
	var random := RandomNumberGenerator.new()
	random.seed = data.random_seed
	_add_gradient(data.sky_top, data.sky_bottom, Rect2(Vector2.ZERO, Vector2(CANVAS.x, data.horizon_y + 8)))
	# Rows standing behind the horizon line come before the ground, the
	# others stand on it.
	for layer in data.layers:
		if layer.baseline_y <= data.horizon_y:
			_add_layer(layer, random)
	_add_ground(random)
	for layer in data.layers:
		if layer.baseline_y > data.horizon_y:
			_add_layer(layer, random)
	if data.ray_color.a > 0.0:
		_add_rays(random)
	if data.particle_amount > 0:
		_add_particles()
	_add_vignette()


# Leans the view: -1 = towards the enemies, 1 = towards the party.
func lean(side: float) -> void:
	if _lean_tween != null:
		_lean_tween.kill()
	_lean_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_lean_tween.tween_method(_set_lean, _lean, side, LEAN_TIME)


func _set_lean(value: float) -> void:
	_lean = value
	for node in _sliding:
		# Whole pixels only: half pixels make pixel art shimmer.
		node.position.x = roundf(-value * 6.0 * _sliding[node])


# --- Building the picture --------------------------------------------------

func _add_layer(layer: BackdropLayer, random: RandomNumberGenerator) -> void:
	var pictures: Array[Texture2D] = []
	for id in layer.picture_ids:
		pictures.append(AssetRegistry.get_asset(id) as Texture2D)
	if pictures.is_empty():
		return
	var spots: Array[float] = []
	if not layer.positions.is_empty():
		spots.assign(layer.positions)
	else:
		var x := -OVERSCAN
		while x < CANVAS.x + OVERSCAN:
			spots.append(x + random.randf_range(-layer.jitter, layer.jitter))
			x += maxf(layer.spacing, 1.0)
	var row := Node2D.new()
	row.modulate = layer.tint
	for x in spots:
		var sprite := Sprite2D.new()
		sprite.texture = pictures[random.randi_range(0, pictures.size() - 1)]
		sprite.centered = false
		sprite.flip_h = random.randf() < 0.5
		var lift := 0.0 if not layer.positions.is_empty() else random.randf_range(0.0, 3.0)
		sprite.position = Vector2(x - sprite.texture.get_width() / 2.0, layer.baseline_y - lift - sprite.texture.get_height()).round()
		row.add_child(sprite)
	add_child(row)
	_sliding[row] = layer.depth
	if layer.mist.a > 0.0:
		_add_gradient(Color(layer.mist, 0.0), layer.mist, Rect2(0, 0, CANVAS.x, layer.baseline_y))


func _add_ground(random: RandomNumberGenerator) -> void:
	if data.ground_rows.is_empty():
		return
	var sheet := AssetRegistry.get_asset(data.ground_sheet_id) as Texture2D
	var ground := Node2D.new()
	ground.modulate = data.ground_tint
	var rows := ceili((CANVAS.y - data.horizon_y) / TILE)
	var columns := ceili((CANVAS.x + OVERSCAN * 2) / TILE)
	for row in rows:
		for column in columns:
			var cell := data.ground_rows[mini(row, data.ground_rows.size() - 1)]
			# No flowers on the first rows: they are far away.
			if row >= 2 and not data.detail_cells.is_empty() and random.randf() < data.detail_chance:
				cell = data.detail_cells[random.randi_range(0, data.detail_cells.size() - 1)]
			var tile := Sprite2D.new()
			tile.texture = sheet
			tile.centered = false
			tile.region_enabled = true
			tile.region_rect = Rect2(cell * TILE, Vector2.ONE * TILE)
			tile.position = Vector2(column * TILE - OVERSCAN, data.horizon_y + row * TILE)
			ground.add_child(tile)
	add_child(ground)
	_sliding[ground] = 1.0


# A soft vertical fade from one colour to another.
func _add_gradient(top: Color, bottom: Color, area: Rect2) -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, top)
	gradient.set_color(1, bottom)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 4
	texture.height = 64
	texture.fill_to = Vector2(0, 1)
	var sprite := TextureRect.new()
	sprite.texture = texture
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.position = area.position
	sprite.size = area.size
	sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sprite)


func _add_rays(random: RandomNumberGenerator) -> void:
	var rays := Node2D.new()
	# "Add" blending sums the colours: it looks like light, not like paint.
	var light := CanvasItemMaterial.new()
	light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for i in 5:
		var x := 20.0 + i * 66.0 + random.randf_range(-14, 14)
		var width := random.randf_range(9, 24)
		var ray := Polygon2D.new()
		ray.material = light
		ray.polygon = PackedVector2Array([Vector2(x, -4), Vector2(x + width, -4), Vector2(x + width * 1.7 - 46, 128), Vector2(x - 46, 128)])
		var faded := Color(data.ray_color, 0.0)
		ray.vertex_colors = PackedColorArray([data.ray_color, data.ray_color, faded, faded])
		rays.add_child(ray)
		# Each ray breathes at its own pace.
		var breathe := ray.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		breathe.tween_property(ray, "modulate:a", 0.45, random.randf_range(2.0, 3.5))
		breathe.tween_property(ray, "modulate:a", 1.0, random.randf_range(2.0, 3.5))
	add_child(rays)
	_sliding[rays] = 0.6


func _add_particles() -> void:
	var motes := CPUParticles2D.new()
	motes.amount = data.particle_amount
	motes.lifetime = 7.0
	motes.preprocess = 7.0
	motes.position = Vector2(CANVAS.x / 2, 74)
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(CANVAS.x / 2, 60)
	motes.direction = data.particle_velocity.normalized()
	motes.spread = 25.0
	motes.gravity = Vector2.ZERO
	motes.initial_velocity_min = data.particle_velocity.length() * 0.5
	motes.initial_velocity_max = data.particle_velocity.length() * 1.5
	# Fade in, shine, fade out.
	var fade := Gradient.new()
	fade.set_color(0, Color(data.particle_color, 0.0))
	fade.set_color(1, Color(data.particle_color, 0.0))
	fade.add_point(0.5, data.particle_color)
	motes.color_ramp = fade
	add_child(motes)


func _add_vignette() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(data.vignette, 0.0))
	gradient.set_color(1, data.vignette)
	gradient.set_offset(0, 0.45)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.45)
	texture.fill_to = Vector2(1.05, 1.0)
	texture.width = 160
	texture.height = 90
	var shade := TextureRect.new()
	shade.texture = texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.size = CANVAS
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
