extends Node

func _ready() -> void:
	_gen_sprites()
	_gen_tileset()
	print("[GEN] All assets generated.")
	get_tree().quit()

func _rect(w: int, h: int, fill: Color, edge: Color) -> Image:
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(fill)
	for x in range(w):
		img.set_pixel(x, 0, edge)
		img.set_pixel(x, h - 1, edge)
	for y in range(h):
		img.set_pixel(0, y, edge)
		img.set_pixel(w - 1, y, edge)
	return img

func _gen_sprites() -> void:
	var defs: Array = [
		["player",     16, 32, Color(0.00, 0.78, 1.00), Color(0.00, 0.40, 0.80)],
		["robot",      16, 32, Color(0.86, 0.31, 0.08), Color(1.00, 0.60, 0.20)],
		["turret",     32, 24, Color(0.70, 0.12, 0.12), Color(1.00, 0.30, 0.30)],
		["drone",      24, 16, Color(0.59, 0.20, 0.86), Color(0.80, 0.50, 1.00)],
		["bullet",      8,  4, Color(1.00, 0.86, 0.00), Color(1.00, 1.00, 0.60)],
		["health_pack",16, 16, Color(0.20, 0.78, 0.20), Color(0.60, 1.00, 0.60)],
		["ammo_box",   16, 16, Color(0.50, 0.50, 0.55), Color(0.80, 0.80, 0.85)],
		["keycard",    12, 16, Color(1.00, 0.78, 0.00), Color(1.00, 1.00, 0.40)],
		["trap_laser", 32,  8, Color(1.00, 0.10, 0.10), Color(1.00, 0.50, 0.50)],
		["trap_spike", 32, 12, Color(0.70, 0.35, 0.00), Color(1.00, 0.60, 0.20)],
	]
	for d in defs:
		var img: Image = _rect(d[1], d[2], d[3], d[4])
		var path: String = "res://assets/sprites/" + d[0] + ".png"
		img.save_png(path)
		print("[GEN] " + path)

func _gen_tileset() -> void:
	var tile_img: Image = _rect(32, 32, Color(0.22, 0.30, 0.47), Color(0.45, 0.60, 0.80))
	tile_img.save_png("res://assets/tilesets/sci_fi_tiles.png")
	print("[GEN] res://assets/tilesets/sci_fi_tiles.png")

	var tex: ImageTexture = ImageTexture.create_from_image(tile_img)

	var source: TileSetAtlasSource = TileSetAtlasSource.new()
	source.texture = tex
	source.texture_region_size = Vector2i(32, 32)
	source.create_tile(Vector2i(0, 0))

	var tileset: TileSet = TileSet.new()
	tileset.tile_size = Vector2i(32, 32)
	tileset.add_physics_layer(0)
	tileset.set_physics_layer_collision_layer(0, 2)
	tileset.set_physics_layer_collision_mask(0, 0)
	tileset.add_source(source, 0)

	var td: TileData = source.get_tile_data(Vector2i(0, 0), 0)
	var poly: PackedVector2Array = PackedVector2Array([
		Vector2(-16, -16), Vector2(16, -16),
		Vector2(16, 16), Vector2(-16, 16)
	])
	td.add_collision_polygon(0)
	td.set_collision_polygon_points(0, 0, poly)

	var err: Error = ResourceSaver.save(tileset, "res://resources/tilesets/sci_fi.tres")
	if err == OK:
		print("[GEN] res://resources/tilesets/sci_fi.tres saved OK")
	else:
		push_error("[GEN] TileSet save failed: " + str(err))
