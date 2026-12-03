extends "res://puzzles/spring_garden.gd"

const MEADOW_WIND := preload("res://puzzles/spring_meadow.gdshader")

func build(board) -> void:
	# Keep Eden's raised soil banks, warm stone, grass cap, and open water channel.
	block(Vector3(3.5, -1.02, 2), Vector3(9.0, 0.38, 7.0), SHADE)
	block(Vector3(1.55, -0.55, 2), Vector3(4.45, 0.62, 6.35), STONE)
	block(Vector3(1.55, -0.22, 2), Vector3(4.45, 0.08, 6.35), Color("#73943e"))
	block(Vector3(6.18, -0.55, 2), Vector3(3.50, 0.62, 6.35), STONE)
	block(Vector3(6.18, -0.22, 2), Vector3(3.50, 0.08, 6.35), Color("#73943e"))
	var stream := Kit.place(self, Kit.Piece.GARDEN_STREAM, Vector3(4.05, -0.56, 2))
	apply_water_animation(stream)
	var waterfall := Kit.place(self, Kit.Piece.GARDEN_WATERFALL, Vector3(4.05, -0.49, 5.08))
	apply_water_animation(waterfall, true)
	# The stream empties into a shallow stone basin at the south edge.
	block(Vector3(4.05, -0.65, 5.02), Vector3(0.70, 0.34, 0.10), SHADE)
	block(Vector3(4.05, -0.79, 5.20), Vector3(1.12, 0.10, 0.42), SHADE)
	var pool_water := Kit.place(self, Kit.Piece.GARDEN_POOL_WATER, Vector3(4.05, -0.735, 5.20))
	apply_water_animation(pool_water)
	block(Vector3(4.05, -0.71, 5.43), Vector3(1.42, 0.25, 0.12), TRIM)
	for x in [3.40, 4.70]:
		block(Vector3(x, -0.71, 5.18), Vector3(0.12, 0.25, 0.48), TRIM)
	# Every playable tile crossing the stream receives a real timber footbridge.
	for cell: Vector2i in board.tiles:
		if cell.x != 4:
			continue
		var at := Vector3(cell.x, board.heights[cell], cell.y)
		Kit.place_on_surface(self, Kit.Piece.TIMBER_BRIDGE, at, Vector3.ONE, Vector3(0, PI / 2, 0))
	# A carved arch frames the latched garden gate.
	var gate: Vector2i = board.tiles.find_key("G")
	Kit.place(self, Kit.Piece.STONE_ARCH, Vector3(gate.x, 1.8 * 0.78, gate.y), Vector3(0.78, 0.78, 0.78), Vector3(0, PI / 2, 0))
	# The banks and planting reuse Eden 1's animated grass, flowers, and tree shaders.
	plant_banks(board)
	orchard_tree(-0.45, 3.15, -0.18, 1.05)
	orchard_tree(7.46, 4.25, -0.18, 0.92)
	var goal: Vector3 = Vector3(board.exit.x, board.heights[board.exit], board.exit.y)
	var post := goal + Vector3(0.31, 0, -0.31)
	block(post + Vector3.UP * 0.30, Vector3(0.16, 0.60, 0.16), SHADE)
	block(post + Vector3.UP * 0.66, Vector3(0.28, 0.22, 0.28), Color("#ffcd68"))
	block(post + Vector3.UP * 0.82, Vector3(0.36, 0.10, 0.36), TILE)

func plant_banks(board) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9237
	var grass: Array[Transform3D] = []
	var daisies: Array[Transform3D] = []
	var coral: Array[Transform3D] = []
	for bank in [Vector2(-0.42, 3.58), Vector2(4.52, 7.92)]:
		for column in range(40):
			for row in range(59):
				var x: float = lerpf(bank.x, bank.y, (column + rng.randf()) / 40.0)
				var z: float = -1.12 + (row + rng.randf()) * 6.24 / 59.0
				if board.tiles.has(Vector2i(roundi(x), roundi(z))):
					continue
				var at := Vector3(x, -0.18, z)
				var wave := sin(x * 1.6 + z * 0.84) * cos(z * 1.12)
				var height := rng.randf_range(0.61, 0.89) + wave * 0.17
				if absf(x - 4.0) < 0.82:
					height *= 1.35
				var basis := Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3(0.68, height, 0.68))
				grass.append(Transform3D(basis, at))
				if wave > 0.30 and rng.randf() < 0.026:
					var blooms := daisies if x < 4.0 else coral
					blooms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)), at))
	var blades: Mesh = preload("res://art/models/coastal_grass.obj").duplicate()
	var wind := ShaderMaterial.new()
	wind.shader = MEADOW_WIND
	blades.surface_set_material(0, wind)
	plant_batch(blades, grass)
	plant_batch(flower_mesh(Color("#fff1cc")), daisies)
	plant_batch(flower_mesh(Color("#e79a89")), coral)
