extends Node3D

# Eden's spring court. World coordinates match the campaign grid.
const STONE := Color("#dcbf98")
const TRIM := Color("#e2ccaa")
const SHADE := Color("#a57960")
const WATER := Color("#52c8bb")
const MOSS := Color("#8da77a")
const LEAF := Color("#658769")
const TILE := Color("#ae6651")
var materials := {}

func solid(mesh: PrimitiveMesh, at: Vector3, color: Color) -> MeshInstance3D:
	if not materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 1.0
		material.metallic_specular = 0.05
		materials[color] = material
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = materials[color]
	item.position = at
	add_child(item)
	return item

func block(at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return solid(mesh, at, color)

func tapered(at: Vector3, bottom: float, top: float, height: float, sides: int, color: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = sides
	mesh.rings = 0
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	return solid(mesh, at, color)

func orchard_tree(x: float, z: float, ground: float, scale_factor: float) -> void:
	var model: PackedScene = load("res://art/quaternius_trees/CommonTree_1.gltf")
	var tree := model.instantiate() as Node3D
	tree.position = Vector3(x,ground+0.09*scale_factor,z)
	var model_scale := 0.36*scale_factor
	tree.scale = Vector3.ONE*model_scale
	apply_wind(tree)
	add_child(tree)

func apply_wind(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			var mesh_node := child as MeshInstance3D
			if mesh_node.mesh == null:
				continue
			for surface in mesh_node.mesh.get_surface_count():
				var source := mesh_node.get_active_material(surface) as StandardMaterial3D
				if source == null or source.albedo_texture == null:
					continue
				var wind := ShaderMaterial.new()
				wind.shader = preload("res://puzzles/tree_wind.gdshader")
				wind.set_shader_parameter("albedo_texture",source.albedo_texture)
				wind.set_shader_parameter("wind_amount",0.018 if source.resource_name.contains("Leaves") else 0.006)
				mesh_node.set_surface_override_material(surface,wind)
		apply_wind(child)
func build(board) -> void:
	# Foundations and planted banks leave a continuous channel between them.
	block(Vector3(7, -0.62, 2), Vector3(1.13, 0.88, 1.15), STONE)
	block(Vector3(6.91, -1.02, 2), Vector3(1.54, 0.38, 1.5), SHADE)
	block(Vector3(3, -1.02, 2), Vector3(7.7, 0.38, 6.8), SHADE)
	for x in [1.0, 5.0]:
		block(Vector3(x, -0.55, 2), Vector3(3.28, 0.62, 6.35), STONE)
		block(Vector3(x, -0.22, 2), Vector3(3.28, 0.08, 6.35), Color("#73943e"))
	block(Vector3(3, -0.55, 2), Vector3(0.75, 0.16, 5.87), WATER)
	# At the outfall the stream drops into a stone collecting basin.
	block(Vector3(3, -0.65, 4.95), Vector3(0.72, 0.36, 0.08), WATER)
	block(Vector3(3, -0.79, 5.12), Vector3(1.25, 0.10, 0.48), WATER)
	block(Vector3(3, -0.71, 5.4), Vector3(1.45, 0.25, 0.12), TRIM)
	for x in [2.33, 3.67]:
		block(Vector3(x, -0.71, 5.15), Vector3(0.12, 0.25, 0.5), TRIM)
	for cell: Vector2i in board.tiles:
		var y: float = board.heights[cell]
		var at := Vector3(cell.x, y, cell.y)
		if cell.x == 3:
			for plank in range(5):
				block(at + Vector3((plank-2)*0.20, -0.065, 0), Vector3(0.19, 0.13, 0.91), Color("#bc936e"))
			for rail in [-0.37, 0.37]:
				block(at + Vector3(0, -0.17, rail), Vector3(1.2, 0.15, 0.12), SHADE)
		elif board.tiles[cell] == "+":
			for step in range(4):
				var h := 0.125 + step * 0.25
				block(Vector3(cell.x - 0.375 + step * 0.25, (h-0.18)/2, cell.y), Vector3(0.25, h+0.18, 0.98), STONE if step%2 else TRIM)
		else:
			block(at - Vector3.UP*(y+0.18)/2, Vector3(0.982, y+0.18, 0.982), TRIM if (cell.x+cell.y)%3 else STONE)
	# The spring emerges from a shaded niche below a tiled canopy.
	var source := Vector3(3, 0, -0.90)
	block(source + Vector3(0, -0.50, -0.17), Vector3(1.54, 0.68, 0.76), STONE)
	block(source + Vector3(0, 0.46, -0.41), Vector3(1.5, 1.72, 0.24), SHADE)
	block(source + Vector3(0, -0.10, 0.12), Vector3(0.48, 0.10, 0.61), WATER)
	block(source + Vector3(0, -0.29, 0.42), Vector3(0.47, 0.41, 0.07), WATER)
	for dx in [-0.65, 0.65]:
		block(source + Vector3(dx, 0.46, 0.22), Vector3(0.22, 1.69, 0.23), TRIM)
		block(source + Vector3(dx, -0.26, 0.22), Vector3(0.34, 0.35, 0.34), STONE)
	block(source + Vector3(0, 1.33, -0.1), Vector3(1.76, 0.18, 1.1), TRIM)
	# Wedge-shaped stones carry the lintel over the spring opening.
	for i in range(9):
		var angle := PI*(i+0.5)/9.0
		var arch_stone := block(source+Vector3(cos(angle)*0.63, 0.70+sin(angle)*0.63, 0.22), Vector3(0.20,0.245,0.24), STONE if i%2 else TRIM)
		arch_stone.rotation.z = angle
	for dx in [-0.65,0.65]:
		block(source+Vector3(dx,0.7,0.22),Vector3(0.32,0.11,0.31),STONE)
	var roof := tapered(source + Vector3(0, 1.69, -0.1), 1.32, 0.24, 0.57, 4, TILE)
	roof.rotation.y = PI/4
	roof.scale.z = 0.75
	tapered(source + Vector3(0,2.03,-0.1),0.14,0.08,0.13,6,TRIM)
	for z in [-0.05,1.9,3.8,4.7]:
		block(Vector3(3.12,-0.465,z),Vector3(0.20,0.013,0.035),Color("#8ad8bf"))
	for entry in [[5.5,-0.6,1.13]]:
		orchard_tree(entry[0],entry[1],-0.18,entry[2])
	plant_banks(board)
	# Hearth-colored lantern marks the destination at the end of the path.
	var goal := Vector3(board.exit.x, board.heights[board.exit], board.exit.y)
	var post := goal + Vector3(0.31,0, -0.31)
	block(post + Vector3.UP*0.30, Vector3(0.16,0.60,0.16), SHADE)
	block(post + Vector3.UP*0.66, Vector3(0.28,0.22,0.28), Color("#ffcd68"))
	block(post + Vector3.UP*0.82, Vector3(0.36,0.10,0.36), TILE)
	var note: Vector2i = board.tiles.find_key("X")
	block(Vector3(note.x+0.24,0.035,note.y),Vector3(0.28,0.055,0.20),Color("#fff5d5"))

# Jitter a fine grid so the meadow closes over the soil without dense piles
# of overlapping roots. The same seed preserves the planting across resets.
func plant_banks(board) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8714
	var grass: Array[Transform3D] = []
	var daisies: Array[Transform3D] = []
	var coral: Array[Transform3D] = []
	for bank_x in [1.0, 5.0]:
		for column in range(35):
			for row in range(67):
				var x: float = bank_x - 1.59 + (column + rng.randf()) * 3.18 / 35
				var z := -1.12 + (row + rng.randf()) * 6.24 / 67
				if board.tiles.has(Vector2i(roundi(x),roundi(z))):
					continue
				var at := Vector3(x,-0.18,z)
				var wave := sin(x*1.6 + z*0.84) * cos(z*1.12)
				var height := rng.randf_range(0.61,0.89) + wave*0.17
				if absf(x-3.0) < 0.78:
					height *= 1.35
				var basis := Basis(Vector3.UP,rng.randf_range(-PI,PI)).scaled(Vector3(0.68,height,0.68))
				grass.append(Transform3D(basis,at))
				if wave > 0.30 and rng.randf() < 0.026:
					var flowers := daisies if x < 3.0 else coral
					flowers.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)),at))
	var blades: Mesh = preload("res://art/models/coastal_grass.obj").duplicate()
	var wind := ShaderMaterial.new()
	wind.shader = preload("res://puzzles/spring_meadow.gdshader")
	blades.surface_set_material(0,wind)
	plant_batch(blades,grass)
	plant_batch(flower_mesh(Color("#fff1cc")),daisies)
	plant_batch(flower_mesh(Color("#e79a89")),coral)

func flower_mesh(petals: Color) -> Mesh:
	var flower: Mesh = preload("res://art/models/coastal_daisy.obj").duplicate()
	for index in flower.get_surface_count():
		var original := flower.surface_get_material(index) as StandardMaterial3D
		var wind := ShaderMaterial.new()
		wind.shader = preload("res://art/meadow_flower_wind.gdshader")
		var tint := original.albedo_color
		if original.resource_name.to_lower().contains("petal"):
			tint = petals
		wind.set_shader_parameter("tint",tint)
		flower.surface_set_material(index,wind)
	return flower

func plant_batch(mesh: Mesh, transforms: Array[Transform3D]) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = transforms.size()
	for i in transforms.size():
		batch.set_instance_transform(i,transforms[i])
	var plants := MultiMeshInstance3D.new()
	plants.multimesh = batch
	add_child(plants)