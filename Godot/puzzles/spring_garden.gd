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
	material.set_shader_parameter("continuous", true)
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
	tree.position = Vector3(site.x,ground + ground_height(Vector2(site)) + 0.18 + 0.09*scale_factor,site.y)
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

const GRASS_SPACING := 0.093

func meadow_wave(at: Vector3) -> float:
	return sin(at.x*1.6 + at.z*0.84) * cos(at.z*1.12)

func grass_pose(at: Vector3, wave: float, river_x: float, rng: RandomNumberGenerator) -> Transform3D:
	var height := rng.randf_range(0.61,0.89) + wave*0.17
	if absf(at.x-river_x) < 0.8:
		height *= 1.35
	return Transform3D(Basis(Vector3.UP,rng.randf_range(-PI,PI)).scaled(Vector3(0.68,height,0.68)),at)

var mountains: Node3D

func build_back_mountains(board, flowing := true, autumn := 0.5) -> void:
	mountains = Node3D.new()
	add_child(mountains)
	var cliffs := MeshInstance3D.new()
	cliffs.mesh = preload("res://art/models/eden_ravine.obj")
	add_child(cliffs)
	var peaks := MeshInstance3D.new()
	peaks.mesh = preload("res://art/models/eden_peaks.obj")
	mountains.add_child(peaks)
	dress_ledges(cliffs, board)
	dress_ledges(peaks, board)
	for site in [[1.55,3.1,-4.78,0.63],[-0.55,2.15,-3.88,0.57],[0.51,2.19,-3.15,0.64],[-0.84,0.91,-2.57,0.7],[0.37,0.42,-2.2,0.52],[4.45,2.42,-4.78,0.55],[6.55,1.48,-3.88,0.45],[5.49,1.51,-3.15,0.51],[6.84,0.54,-2.57,0.48]]:
		var tree := preload("res://art/quaternius_trees/CommonTree_1.gltf").instantiate() as Node3D
		tree.position = Vector3(site[0],site[1],site[2])
		tree.scale = Vector3.ONE * (0.46 * float(site[3]))
		tree.rotation.y = site[0]
		apply_wind(tree)
		for branch in tree.find_children("*","MeshInstance3D",true,false):
			for i in branch.mesh.get_surface_count():
				var leaves := branch.get_surface_override_material(i) as ShaderMaterial
				if leaves:
					leaves.set_shader_parameter("autumn", clampf(autumn + 0.35*sin(float(site[0])*3.1),0.0,1.0))
		mountains.add_child(tree)
	# Cross sections in downstream order: z, elevation, half-width, lateral bend.
	var profile := [[-5.16,2.78,0.42,0],[-3.89,2.75,0.6,-0.08],[-3.68,2.59,0.66,-0.08],[-3.52,1.16,0.76,-0.04],[-3.12,1.13,0.51,0.14],[-2.79,1.12,0.63,0.19],[-2.58,0.93,0.69,0.17],[-2.35,-0.39,0.82,0],
		[-1.15,-0.39,0.37,0],[5.18,-0.39,0.37,0],[5.82,-0.43,0.42,0],[6.12,-0.73,0.44,0],[6.34,-3.4,0.49,0]]
	if not flowing:
		return
	var join := 7
	watercourse(mountains, profile, 0, join)
	watercourse(self, profile, join, profile.size()-1)

# Plant only on the flat turf faces of the authored cliff meshes.
func inside_bank(root: Vector2) -> bool:
	for bank in banks:
		if bank.has_point(root):
			return true
	return false

func dress_ledges(cliff: MeshInstance3D, board) -> void:
	var grass: Array[Transform3D] = []
	var blooms: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 421
	var turf := MeadowMaterials.make_ground_material(MEADOW_TEXTURE, meadow_blade_material, Vector2.ONE)
	turf.set_shader_parameter("continuous", true)
	# Sample the uppermost turf once per grid cell, even where ledges overlap.
	var roots := {}
	for surface in cliff.mesh.get_surface_count():
		var mat := cliff.get_active_material(surface) as StandardMaterial3D
		if mat == null or mat.albedo_color.g <= mat.albedo_color.b * 1.25:
			continue
		cliff.set_surface_override_material(surface, turf)
		var arrays := cliff.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for i in range(0,indices.size(),3):
			var a := vertices[indices[i]]
			var b := vertices[indices[i+1]]
			var c := vertices[indices[i+2]]
			var low := a.min(b).min(c) / GRASS_SPACING
			var high := a.max(b).max(c) / GRASS_SPACING
			for x in range(floori(low.x),ceili(high.x)):
				for z in range(floori(low.z),ceili(high.z)):
					var key := Vector2i(x,z)
					var jitter := Vector2(hash(key)%101,hash(key+Vector2i.UP)%101)*0.006
					var root := (Vector2(key)+Vector2.ONE*0.2+jitter)*GRASS_SPACING
					var board_root := Vector2(root.x * scale.x + position.x, root.y * scale.z + position.z)
					if inside_bank(root) or ground_blocked(board,board_root):
						continue
					if absf(root.x-3.0) < (0.85 if root.y < -1.36 else 0.42):
						continue
					var hit = Geometry3D.ray_intersects_triangle(Vector3(root.x,10,root.y),Vector3.DOWN,a,b,c)
					if hit != null and (not roots.has(key) or hit.y > roots[key].y):
						roots[key] = hit
	for at: Vector3 in roots.values():
		var wave := meadow_wave(at)
		grass.append(grass_pose(at,wave,3.0,rng))
		if wave > 0.30 and rng.randf() < 0.026:
			blooms.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU),at))
	var blades: Mesh = preload("res://art/models/coastal_grass.obj").duplicate()
	blades.surface_set_material(0, meadow_blade_material)
	plant_batch(blades, grass, cliff)
	plant_batch(flower_mesh(Color("#ffdc99")), blooms, cliff)

func _process(_delta: float) -> void:
	if mountains != null:
		var view := get_viewport().get_camera_3d()
		if view:
			mountains.visible = view.global_transform.basis.z.z > -0.28

# Both meshes share the same cross section and flow distance at the mountain foot.
func watercourse(parent: Node3D, sections: Array, first: int, last: int) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centers := PackedVector3Array()
	for row in sections:
		centers.append(Vector3(3.0+row[3],row[1],row[0]))
	var distance := 0.0
	const DEPTH := 0.22
	const SAMPLES := 25
	const RING := SAMPLES * 2 + 2
	for i in range(last+1):
		var center := centers[i]
		var incoming := center - centers[maxi(0,i-1)]
		distance += incoming.length()
		if i < first:
			continue
		var outgoing := centers[mini(i+1,centers.size()-1)] - center
		incoming.x = 0.0
		outgoing.x = 0.0
		var tangent := (incoming.normalized()+outgoing.normalized()).normalized()
		var inward := Vector3(0,-tangent.z,tangent.y) * DEPTH
		# Top strip, then a second strip wrapping the sides and underside.
		for j in RING:
			var lower := j >= SAMPLES
			var edge := j == SAMPLES or j == RING-1
			var column := clampi(j-SAMPLES-1,0,SAMPLES-1) if lower else j
			var u := float(column)/(SAMPLES-1)
			var point := center + Vector3((2*u-1)*sections[i][2],0,0.04*sin(column*1.7)+0.09*sin(PI*u))
			mesh.set_uv(Vector2(u if not edge else (-0.25 if column == 0 else 1.25),distance))
			mesh.add_vertex(point + (inward if lower and not edge else Vector3.ZERO))
			if i == first or j == 0 or j == SAMPLES:
				continue
			var k := (i-first)*RING+j
			var face := [k-RING-1,k-RING,k,k-RING-1,k,k-1]
			if lower:
				face.reverse()
			for index in face:
				mesh.add_index(index)
	mesh.generate_normals()
	var flow := ShaderMaterial.new()
	flow.shader = preload("res://puzzles/eden_cascade.gdshader")
	var ribbon := MeshInstance3D.new()
	ribbon.mesh = mesh.commit()
	ribbon.material_override = flow
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ribbon)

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
		meadow_cap(board, Vector3(x + signf(x-3.0)*0.21, -0.22, 2.08), Vector3(3.70, 0.08, 6.88))
	build_back_mountains(board)
	for cell: Vector2i in board.tiles:
		var y: float = board.heights[cell]
		var at := Vector3(cell.x, y, cell.y)
		if board.tiles[cell] in ["H","B"]:
			continue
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
	for entry in [[6.0,-0.6,1.0]]:
		orchard_tree(entry[0],entry[1],-0.18,entry[2])
	shrine_footprint = reserved_ground[0].grow(0.13)
	# A small fern bed follows the damp side of the spring shrine.
	for site in [Vector3(2.1,-0.18,-1.02), Vector3(1.84,-0.18,-0.78), Vector3(1.66,-0.18,-1.08)]:
		var fern := MeshInstance3D.new()
		fern.mesh = preload("res://art/models/eden_fern.obj")
		fern.position = site
		fern.scale = Vector3.ONE*0.52
		fern.rotation.y = site.x*3.0
		add_child(fern)
		clear_grass(site,Vector2.ONE*0.19)
	plant_banks(board)
	var note: Vector2i = board.tiles.find_key("X")
	block(Vector3(note.x+0.24,0.035,note.y),Vector3(0.28,0.055,0.20),Color("#fff5d5"))

# Jitter a fine grid so the meadow closes over the soil without dense piles
# of overlapping roots. The same seed preserves the planting across resets.
func ground_height(_at: Vector2) -> float:
	return -0.18

func plant_banks(board, planting_seed := 8714, river_x := 3.0, petals := Color("#fff1cc")) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = planting_seed
	var grass: Array[Transform3D] = []
	var daisies: Array[Transform3D] = []
	var coral: Array[Transform3D] = []
	for bank in banks:
		var columns := ceili(bank.size.x / GRASS_SPACING)
		var rows := ceili(bank.size.y / GRASS_SPACING)
		for column in columns:
			for row in rows:
				var x := bank.position.x + (column + rng.randf_range(0.2, 0.8)) * bank.size.x / columns
				var z := bank.position.y + (row + rng.randf_range(0.2, 0.8)) * bank.size.y / rows
				var root := Vector2(x, z)
				if ground_blocked(board, root):
					continue
				var at := Vector3(x,ground_height(root),z)
				var wave := meadow_wave(at)
				grass.append(grass_pose(at,wave,river_x,rng))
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

func plant_batch(mesh: Mesh, transforms: Array[Transform3D], host: Node3D = null) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = transforms.size()
	for i in transforms.size():
		batch.set_instance_transform(i,transforms[i])
	var plants := MultiMeshInstance3D.new()
	plants.multimesh = batch
	if host:
		host.add_child(plants)
	else:
		add_child(plants)
