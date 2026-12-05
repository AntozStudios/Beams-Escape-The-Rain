extends Node3D

# Eden's spring court. World coordinates match the campaign grid.
const Kit := preload("res://scripts/level_kit.gd")
const WATER_SHADER := preload("res://puzzles/garden_water.gdshader")
const WATERFALL_SHADER := preload("res://puzzles/garden_waterfall.gdshader")
const MEADOW_TEXTURE := preload("res://art/textures/meadow_surface.png")
const MeadowMaterials := preload("res://scripts/meadow_materials.gd")
const SPRING_GRASS_COLOR := Color(0.49, 0.69, 0.19)
const STONE := Color("#dcbf98")
const TRIM := Color("#e2ccaa")
const SHADE := Color("#a57960")
const WATER := Color("#52c8bb")
const MOSS := Color("#8da77a")
const LEAF := Color("#658769")
const TILE := Color("#ae6651")
var song_garden := ""
var materials := {}
var meadow_blade_material: ShaderMaterial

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

var shrine_footprint := Rect2()
var banks: Array[Rect2] = []
var grass_clearings: Array[Rect2] = []
var tree_sites: Array[Vector2i] = []
var reserved_ground: Array[Rect2] = []

# Only grass caps supply planting sites. Reject paths, props and cropped edge cells.
func meadow_cap(board, center: Vector3, size: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := MeadowMaterials.make_ground_material(MEADOW_TEXTURE, meadow_blade_material, Vector2(size.x / 2.4, size.z / 2.4))
	var cap := MeshInstance3D.new()
	cap.mesh = mesh
	cap.material_override = material
	cap.position = center
	add_child(cap)
	var bank := Rect2(Vector2(center.x-size.x/2, center.z-size.z/2), Vector2(size.x,size.z))
	banks.append(bank)
	for x in range(ceili(bank.position.x+0.5), floori(bank.end.x-0.5)+1):
		for z in range(ceili(bank.position.y+0.5), floori(bank.end.y-0.5)+1):
			var cell := Vector2i(x,z)
			if board.tiles.has(cell):
				continue
			var occupied := false
			for footprint in reserved_ground:
				if footprint.grow(0.35).has_point(Vector2(cell)):
					occupied = true
					break
			if not occupied:
				tree_sites.append(cell)

func orchard_tree(x: float, z: float, ground: float, scale_factor: float) -> Node3D:
	if tree_sites.is_empty():
		return null
	var preferred := Vector2(x,z)
	var nearest := 0
	for i in range(1,tree_sites.size()):
		if preferred.distance_squared_to(Vector2(tree_sites[i])) < preferred.distance_squared_to(Vector2(tree_sites[nearest])):
			nearest = i
	var site := tree_sites[nearest]
	tree_sites.remove_at(nearest)
	var model: PackedScene = load("res://art/quaternius_trees/CommonTree_1.gltf")
	var tree := model.instantiate() as Node3D
	tree.position = Vector3(site.x,ground+0.09*scale_factor,site.y)
	var model_scale := 0.36*scale_factor
	tree.scale = Vector3.ONE*model_scale
	apply_wind(tree)
	add_child(tree)
	tree.add_to_group("garden_trees")
	return tree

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
				if song_garden == "grove" and source.resource_name.to_lower().contains("bark"):
					var bark := ShaderMaterial.new()
					bark.shader = preload("res://puzzles/birch_bark.gdshader")
					mesh_node.set_surface_override_material(surface, bark)
					continue
				var wind := ShaderMaterial.new()
				wind.shader = preload("res://puzzles/tree_wind.gdshader")
				wind.set_shader_parameter("albedo_texture",source.albedo_texture)
				wind.set_shader_parameter("wind_amount",0.018 if source.resource_name.contains("Leaves") else 0.006)
				mesh_node.set_surface_override_material(surface,wind)
		apply_wind(child)

func apply_water_animation(instance: MeshInstance3D, waterfall := false) -> void:
	for surface in instance.mesh.get_surface_count():
		var source := instance.get_active_material(surface) as StandardMaterial3D
		if source == null or source.albedo_texture == null or not source.albedo_texture.resource_path.contains("garden_water"):
			continue
		var animated := ShaderMaterial.new()
		var falling_water: bool = waterfall or source.resource_name.to_lower().contains("waterfall")
		animated.shader = WATERFALL_SHADER if falling_water else WATER_SHADER
		animated.set_shader_parameter("albedo_texture", source.albedo_texture)
		instance.set_surface_override_material(surface, animated)

func build(board) -> void:
	meadow_blade_material = ShaderMaterial.new()
	meadow_blade_material.shader = preload("res://puzzles/spring_meadow.gdshader")
	meadow_blade_material.set_shader_parameter("green", SPRING_GRASS_COLOR)
	# Foundations and planted banks leave a continuous channel between them.
	block(Vector3(7, -0.62, 2), Vector3(1.13, 0.88, 1.15), STONE)
	block(Vector3(6.91, -1.02, 2), Vector3(1.54, 0.38, 1.5), SHADE)
	block(Vector3(3, -1.02, 2), Vector3(7.7, 0.38, 6.8), SHADE)
	reserved_ground.append(Rect2(2.05,-1.62,1.9,1.44))
	for x in [1.0, 5.0]:
		block(Vector3(x, -0.55, 2), Vector3(3.28, 0.62, 6.35), STONE)
		meadow_cap(board, Vector3(x, -0.22, 2), Vector3(3.28, 0.08, 6.35))
	var stream := Kit.place(self, Kit.Piece.GARDEN_STREAM, Vector3(3, -0.55, 2))
	apply_water_animation(stream)
	var waterfall := Kit.place(self, Kit.Piece.GARDEN_WATERFALL, Vector3(3, -0.49, 5.015))
	apply_water_animation(waterfall, true)
	# At the outfall the stream drops into a stone collecting basin.
	block(Vector3(3, -0.65, 4.95), Vector3(0.72, 0.36, 0.08), SHADE)
	block(Vector3(3, -0.79, 5.12), Vector3(1.25, 0.10, 0.48), SHADE)
	var pool_water := Kit.place(self, Kit.Piece.GARDEN_POOL_WATER, Vector3(3, -0.735, 5.12))
	apply_water_animation(pool_water)
	block(Vector3(3, -0.71, 5.4), Vector3(1.45, 0.25, 0.12), TRIM)
	for x in [2.33, 3.67]:
		block(Vector3(x, -0.71, 5.15), Vector3(0.12, 0.25, 0.5), TRIM)
	for cell: Vector2i in board.tiles:
		var y: float = board.heights[cell]
		var at := Vector3(cell.x, y, cell.y)
		if cell.x == 3:
			Kit.place_on_surface(self, Kit.Piece.TIMBER_BRIDGE, at, Vector3.ONE, Vector3(0, PI / 2, 0))
		elif board.tiles[cell] == "+":
			for step in range(4):
				var h := 0.125 + step * 0.25
				block(Vector3(cell.x - 0.375 + step * 0.25, (h-0.18)/2, cell.y), Vector3(0.25, h+0.18, 0.98), STONE if step%2 else TRIM)
		else:
			block(at - Vector3.UP*(y+0.18)/2, Vector3(0.982, y+0.18, 0.982), TRIM if (cell.x+cell.y)%3 else STONE)
	# The spring shrine is a textured, reusable OBJ with its own inset water bowl.
	var shrine_at := Vector3(3, -0.18, -0.90)
	Kit.place(self, Kit.Piece.SPRING_SHRINE, shrine_at)
	var spring_water := Kit.place(self, Kit.Piece.GARDEN_WELL_WATER, shrine_at)
	for surface in spring_water.mesh.get_surface_count():
		var source := spring_water.get_active_material(surface) as StandardMaterial3D
		if source == null:
			continue
		var still := source.duplicate() as StandardMaterial3D
		still.roughness = 0.3
		spring_water.set_surface_override_material(surface, still)
	for z in [-0.05,1.9,3.8,4.7]:
		block(Vector3(3.12,-0.465,z),Vector3(0.20,0.013,0.035),Color("#8ad8bf"))
	for entry in [[5.5,-0.6,1.13]]:
		orchard_tree(entry[0],entry[1],-0.18,entry[2])
	shrine_footprint = reserved_ground[0].grow(0.13)
	plant_banks(board)
	var note: Vector2i = board.tiles.find_key("X")
	block(Vector3(note.x+0.24,0.035,note.y),Vector3(0.28,0.055,0.20),Color("#fff5d5"))

# Jitter a fine grid so the meadow closes over the soil without dense piles
# of overlapping roots. The same seed preserves the planting across resets.
func plant_banks(board, planting_seed := 8714, river_x := 3.0, petals := Color("#fff1cc")) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = planting_seed
	var grass: Array[Transform3D] = []
	var daisies: Array[Transform3D] = []
	var coral: Array[Transform3D] = []
	for bank in banks:
		var columns := ceili(bank.size.x / 0.093)
		var rows := ceili(bank.size.y / 0.093)
		for column in columns:
			for row in rows:
				var x := bank.position.x + (column + rng.randf_range(0.2, 0.8)) * bank.size.x / columns
				var z := bank.position.y + (row + rng.randf_range(0.2, 0.8)) * bank.size.y / rows
				var root := Vector2(x, z)
				if ground_blocked(board, root):
					continue
				var at := Vector3(x,-0.18,z)
				var wave := sin(x*1.6 + z*0.84) * cos(z*1.12)
				var height := rng.randf_range(0.61,0.89) + wave*0.17
				if absf(x-river_x) < 0.8:
					height *= 1.35
				var basis := Basis(Vector3.UP,rng.randf_range(-PI,PI)).scaled(Vector3(0.68,height,0.68))
				grass.append(Transform3D(basis,at))
				if wave > 0.30 and rng.randf() < 0.026:
					var flowers := daisies if x < river_x else coral
					flowers.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)),at))
	var blades: Mesh = preload("res://art/models/coastal_grass.obj").duplicate()
	blades.surface_set_material(0, meadow_blade_material)
	plant_batch(blades,grass)
	plant_batch(flower_mesh(petals),daisies)
	plant_batch(flower_mesh(Color("#e79a89")),coral)

# Elliptical footprints follow the placed objects, leaving grass between them.
func clear_grass(at: Vector3, radii: Vector2) -> void:
	grass_clearings.append(Rect2(Vector2(at.x, at.z) - radii, radii * 2.0))

func ground_blocked(board, root: Vector2) -> bool:
	var cell := Vector2i(root.round())
	if board.tiles.has(cell):
		if board.heights[cell] < 1.0:
			return true
		# Raised slabs leave open ground between their support columns.
		for side: Vector2i in board.DIRECTIONS:
			if board.heights.get(cell + side, -1.0) >= board.heights[cell]:
				continue
			if root.distance_to(Vector2(cell) + Vector2(side) * 0.37) < 0.13:
				return true
	for area in grass_clearings:
		if ((root - area.get_center()) / area.size).length_squared() < 0.25:
			return true
	return shrine_footprint.has_point(root)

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
