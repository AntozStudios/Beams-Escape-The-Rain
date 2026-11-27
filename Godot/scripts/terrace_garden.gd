extends Node3D

const Kit := preload("res://scripts/level_kit.gd")
const SHORE_GRID := 128
var terrain_heights := PackedFloat32Array()
var terrain_middle := 0.0

func build(plan, level: int, earth: bool) -> void:
	var middle := 3.5 - float(plan.centers.size()-1)*0.5
	position = Vector3(0,-5.35,middle)
	var islet := Vector3(7.0,0.24,-2.0)
	var lake := place_mesh(create_shore_mesh(middle,float(level)*0.57),Vector3.ZERO,Vector3(100,1,100))
	var wash := ShaderMaterial.new()
	wash.shader = preload("res://art/lakeshore.gdshader")
	wash.set_shader_parameter("phase",float(level)*0.57)
	var shore_center := to_global(islet)
	wash.set_shader_parameter("islet_center",Vector2(shore_center.x,shore_center.z))
	build_meadows(level,middle,plan.centers.size()+20.0)
	lake.material_override = wash
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Kit.place_on_surface(self,Kit.Piece.TERRACE,islet,Vector3(2.8,0.35,0.84))
	place(Kit.Piece.TREE_BLOSSOM if earth else Kit.Piece.PAVILION,islet,Vector3.ONE)
	# Offset the flooded gateway along the coast from the existing island.
	var ruin := place(Kit.Piece.RUIN,Vector3(6.5,0.0,plan.centers.size()*0.36),Vector3.ONE)
	ruin.rotation.y = deg_to_rad(-18 if level % 2 else 12)

func build_meadows(level: int, middle: float, span: float) -> void:
	var phase := float(level)*0.57
	var rng := RandomNumberGenerator.new()
	rng.seed = level+901
	var flowers: Array[Transform3D] = []
	var transforms: Array[Transform3D] = []
	var rocks: Array[Transform3D] = []
	for side: int in [-1,1]:
		for group in 4:
			var z := middle + (float(group)+0.5)*span/4.0 + sin(float(group)*2.1+float(side))*0.65
			var bank := -8.8+2.7*sin(z*0.21+phase)+0.9*cos(z*0.46) if side < 0 else 10.8+3.4*cos(z*0.16-phase)
			var tree_mesh: Mesh = Kit.mesh(Kit.Piece.TREE_BLOSSOM if posmod(group+level+side,3) == 0 else Kit.Piece.TREE_SAGE)
			var tree := MeshInstance3D.new()
			tree.mesh = tree_mesh
			var tree_x := bank+side*(3.0+0.35*posmod(group,2))
			tree.position = Vector3(tree_x,terrain_height_at(tree_x,z,phase)+0.05,z-middle)
			tree.scale = Vector3.ONE*(1.0+0.16*posmod(group+level,4))
			tree.rotation.y = float(posmod(group*3+level,8))*PI/4.0
			tree.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			add_child(tree)
	var meadow_start := 0.75
	var meadow_width := 35.0
	var field_span := maxf(span,90.0)
	var spacing := 0.16
	var columns := ceili(meadow_width/spacing)
	var rows := ceili(field_span/spacing)
	for side: int in [-1,1]:
		for row in rows:
			var along := middle-field_span*0.5+(float(row)+0.5+rng.randf_range(-0.38,0.38))*spacing
			var bank := -8.8+2.7*sin(along*0.21+phase)+0.9*cos(along*0.46)
			if side > 0:
				bank = 10.8+3.4*cos(along*0.16-phase)
			for column in columns:
				var inland := meadow_start+(float(column)+0.5+rng.randf_range(-0.38,0.38))*spacing
				var point := Vector2(bank+side*inland,along)
				var basis := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(0.78,1.3))
				transforms.append(Transform3D(basis,Vector3(point.x,terrain_height_at(point.x,point.y,phase)+0.015,point.y-middle)))
				if row % 19 == 0 and column % 23 == 0:
					var flower_x := point.x+0.08
					flowers.append(Transform3D(basis,Vector3(flower_x,terrain_height_at(flower_x,point.y,phase)+0.015,point.y-middle)))
	for side: int in [-1,1]:
		for cluster in 18:
			var cluster_z := middle+rng.randf_range(-field_span*0.46,field_span*0.46)
			var cluster_inland := rng.randf_range(3.0,meadow_width-1.0)
			for stone in 3:
				var along := cluster_z+rng.randfn(0.0,0.42)
				var inland := cluster_inland+rng.randfn(0.0,0.48)
				var bank := -8.8+2.7*sin(along*0.21+phase)+0.9*cos(along*0.46)
				if side > 0:
					bank = 10.8+3.4*cos(along*0.16-phase)
				var scale_factor := rng.randf_range(0.28,0.56)
				var rock_size := Vector3(scale_factor*rng.randf_range(0.8,1.4),scale_factor*rng.randf_range(0.72,1.2),scale_factor*rng.randf_range(0.8,1.3))
				var rock_basis := Basis(Vector3.UP,rng.randf()*TAU).scaled(rock_size)
				var rock_x := bank+side*clampf(inland,meadow_start,meadow_width-0.4)
				rocks.append(Transform3D(rock_basis,Vector3(rock_x,terrain_height_at(rock_x,along,phase)+rock_size.y*0.30+0.01,along-middle)))
	var wind := ShaderMaterial.new()
	wind.shader = preload("res://art/meadow_grass.gdshader")
	plant_batch(Kit.mesh(Kit.Piece.GRASS),transforms,wind)
	var flower_mesh := Kit.mesh(Kit.Piece.DAISY).duplicate() as ArrayMesh
	var flower_wind_shader: Shader = preload("res://art/meadow_flower_wind.gdshader")
	for surface in flower_mesh.get_surface_count():
		var original := flower_mesh.surface_get_material(surface) as BaseMaterial3D
		var flower_material := ShaderMaterial.new()
		flower_material.shader = flower_wind_shader
		flower_material.set_shader_parameter("tint",original.albedo_color if original else Color.WHITE)
		flower_mesh.surface_set_material(surface,flower_material)
	plant_batch(flower_mesh,flowers)
	plant_batch(Kit.mesh(Kit.Piece.MEADOW_ROCK),rocks)

func plant_batch(asset: Mesh, transforms: Array[Transform3D], paint: Material = null) -> void:
	if transforms.is_empty():
		return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = asset
	batch.instance_count = transforms.size()
	for i in transforms.size():
		batch.set_instance_transform(i,transforms[i])
	var plants := MultiMeshInstance3D.new()
	plants.multimesh = batch
	plants.material_override = paint
	plants.custom_aabb = AABB(Vector3(-51,-12,-51),Vector3(102,40,102))
	plants.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plants)

func place(piece: int, origin: Vector3, size: Vector3) -> MeshInstance3D:
	return place_mesh(Kit.mesh(piece),origin,size)

func place_mesh(asset: Mesh, origin: Vector3, size: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = asset
	instance.position = origin
	instance.scale = size
	add_child(instance)
	return instance

func create_shore_mesh(middle: float, phase: float) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	var row_width := SHORE_GRID+1
	terrain_middle = middle
	terrain_heights.resize(row_width*row_width)
	for z_index in row_width:
		for x_index in row_width:
			var world_x := float(x_index)/SHORE_GRID*100.0-50.0
			var world_z := float(z_index)/SHORE_GRID*100.0-50.0+middle
			var height := terrain_height_formula(world_x,world_z,phase)
			terrain_heights[z_index*row_width+x_index] = height
			vertices.append(Vector3(float(x_index)/SHORE_GRID-0.5,height,float(z_index)/SHORE_GRID-0.5))
	for z_index in SHORE_GRID:
		for x_index in SHORE_GRID:
			var a := z_index*row_width+x_index
			var b := a+1
			var c := a+row_width
			var d := c+1
			indices.append(a)
			indices.append(c)
			indices.append(b)
			indices.append(b)
			indices.append(c)
			indices.append(d)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var terrain := ArrayMesh.new()
	terrain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return terrain

func terrain_height_at(world_x: float, world_z: float, phase: float) -> float:
	if terrain_heights.is_empty():
		return terrain_height_formula(world_x,world_z,phase)
	var grid_x := clampf((world_x+50.0)*SHORE_GRID/100.0,0.0,float(SHORE_GRID))
	var grid_z := clampf((world_z-terrain_middle+50.0)*SHORE_GRID/100.0,0.0,float(SHORE_GRID))
	var x0 := mini(floori(grid_x),SHORE_GRID-1)
	var z0 := mini(floori(grid_z),SHORE_GRID-1)
	var fx := grid_x-float(x0)
	var fz := grid_z-float(z0)
	var row_width := SHORE_GRID+1
	var a := terrain_heights[z0*row_width+x0]
	var b := terrain_heights[z0*row_width+x0+1]
	var c := terrain_heights[(z0+1)*row_width+x0]
	var d := terrain_heights[(z0+1)*row_width+x0+1]
	if fx+fz <= 1.0:
		return a*(1.0-fx-fz)+b*fx+c*fz
	return b*(1.0-fz)+c*(1.0-fx)+d*(fx+fz-1.0)

func terrain_height_formula(world_x: float, world_z: float, phase: float) -> float:
	var shore_left := -8.8+2.7*sin(world_z*0.21+phase)+0.9*cos(world_z*0.46)
	var shore_right := 10.8+3.4*cos(world_z*0.16-phase)
	var inland := maxf(shore_left-world_x,world_x-shore_right)
	var blend := clampf((inland-1.2)/2.0,0.0,1.0)
	var hills := blend*blend*(3.0-2.0*blend)
	var macro := terrain_noise(world_x,world_z,0.055,Vector2(11.7+phase*0.12,23.1-phase*0.08))
	var ridge := 1.0-absf(macro*2.0-1.0)
	var massif := (pow(ridge,1.7)-0.30)*5.6
	var shoulder := (terrain_noise(world_x,world_z,0.13,Vector2(37.2,8.4))-0.5)*0.95
	var detail := (terrain_noise(world_x,world_z,0.32,Vector2(7.0,71.0))-0.5)*0.28
	return (massif+shoulder+detail)*hills

func terrain_noise(world_x: float, world_z: float, frequency: float, offset: Vector2) -> float:
	var sample := Vector2(world_x,world_z)*frequency+offset
	var cell := Vector2(floor(sample.x),floor(sample.y))
	var fraction := sample-cell
	fraction = fraction*fraction*(Vector2(3.0,3.0)-2.0*fraction)
	var a := terrain_hash(cell)
	var b := terrain_hash(cell+Vector2.RIGHT)
	var c := terrain_hash(cell+Vector2.DOWN)
	var d := terrain_hash(cell+Vector2.ONE)
	return lerpf(lerpf(a,b,fraction.x),lerpf(c,d,fraction.x),fraction.y)

func terrain_hash(point: Vector2) -> float:
	var value := sin(point.dot(Vector2(127.1,311.7)))*43758.5453
	return value-floor(value)
