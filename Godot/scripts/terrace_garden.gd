extends Node3D

const Kit := preload("res://scripts/level_kit.gd")
const MeadowBlock := preload("res://art/voxel/meadow_block.tscn")
const MeadowGrass := preload("res://art/voxel/meadow_grass.tscn")
const MEADOW_TEXTURE := preload("res://art/textures/meadow_surface.png")
const MEADOW_WIND_SHADER := preload("res://puzzles/spring_meadow.gdshader")
const MeadowMaterials := preload("res://scripts/meadow_materials.gd")
const EARTH_MEADOWS := [
	{"cap": Color("#789d49"), "low": Color("#486b36"), "green": Color("#78a24b"), "gold": Color("#c7c365"), "shore": Color("#789d49"), "shore_light": Color("#9fba61")},
	{"cap": Color("#628c49"), "low": Color("#3d6740"), "green": Color("#6f9951"), "gold": Color("#b9c16c"), "shore": Color("#628c49"), "shore_light": Color("#92b35e")},
	{"cap": Color("#588b59"), "low": Color("#35664b"), "green": Color("#65a16a"), "gold": Color("#c5d287"), "shore": Color("#588b59"), "shore_light": Color("#8db983")},
	{"cap": Color("#89974b"), "low": Color("#626f3b"), "green": Color("#929e4d"), "gold": Color("#d0c56f"), "shore": Color("#89974b"), "shore_light": Color("#b1b967")},
]
const SKY_MEADOWS := [
	{"cap": Color("#8bb69e"), "low": Color("#536f68"), "green": Color("#8bb69e"), "gold": Color("#d4dfb6"), "shore": Color("#8bb69e"), "shore_light": Color("#c1d9b8")},
	{"cap": Color("#81aaad"), "low": Color("#4d6e72"), "green": Color("#7fb4b2"), "gold": Color("#d0dfc7"), "shore": Color("#81aaad"), "shore_light": Color("#bad7c8")},
]
const EDEN_MEADOWS := [
	{"cap": Color("#789d49"), "low": Color("#486b36"), "green": Color("#78a24b"), "gold": Color("#c7c365"), "shore": Color("#789d49"), "shore_light": Color("#9fba61")},
	{"cap": Color("#739b52"), "low": Color("#456b43"), "green": Color("#79a45b"), "gold": Color("#d0ca7a"), "shore": Color("#739b52"), "shore_light": Color("#a6bf72")},
	{"cap": Color("#668d5b"), "low": Color("#3f6650"), "green": Color("#6c9b65"), "gold": Color("#c4d18c"), "shore": Color("#668d5b"), "shore_light": Color("#9dbc83")},
	{"cap": Color("#83994d"), "low": Color("#5a7040"), "green": Color("#8ca550"), "gold": Color("#d4c86e"), "shore": Color("#83994d"), "shore_light": Color("#b2bd68")},
]
const SHORE_GRID := 100
const TERRAIN_STEP := 1.0
const VOXEL_SIZE := 1.0
const GRASS_SPACING := 1.0
var terrain_heights := PackedFloat32Array()
var terrain_middle := 0.0
var meadow_blocks: Array[Transform3D] = []

func build(plan, level: int, earth: bool, sky_world: bool = false) -> void:
	var palette := grass_palette(level, earth, sky_world)
	var middle := 3.5 - float(plan.centers.size()-1)*0.5
	position = Vector3(0,-5.35,middle)
	var islet := Vector3(7.0,0.24,-2.0)
	var shore_mesh := create_shore_mesh(middle,float(level)*0.57)
	var lake := place_mesh(shore_mesh,Vector3.ZERO,Vector3.ONE)
	build_meadow_blocks(palette)
	var wash := ShaderMaterial.new()
	wash.shader = preload("res://art/lakeshore.gdshader")
	wash.set_shader_parameter("phase",float(level)*0.57)
	wash.set_shader_parameter("meadow",palette.shore)
	wash.set_shader_parameter("meadow_light",palette.shore_light)
	if sky_world:
		wash.set_shader_parameter("deep",Color("#59bbc1"))
		wash.set_shader_parameter("lagoon",Color("#71d1c9"))
		wash.set_shader_parameter("shallow",Color("#b1e2d3"))
		wash.set_shader_parameter("sand",Color("#e9f3e9"))
		wash.set_shader_parameter("wet_sand",Color("#b8d9d6"))
		wash.set_shader_parameter("dune",Color("#d6e9e4"))
	var shore_center := to_global(islet)
	wash.set_shader_parameter("islet_center",Vector2(shore_center.x,shore_center.z))
	if sky_world:
		var citadel := Kit.place(self,Kit.Piece.SKY_CITADEL,Vector3(9.0,1.35,-middle),Vector3.ONE)
		citadel.rotation.y = deg_to_rad(16.0)
	else:
		build_meadows(level,middle,plan.centers.size()+20.0)
	lake.material_override = wash
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not sky_world:
		Kit.place_on_surface(self,Kit.Piece.TERRACE,islet,Vector3(2.8,0.35,0.84))
		place(Kit.Piece.TREE_BLOSSOM if earth else Kit.Piece.PAVILION,islet,Vector3.ONE)
	# Offset the flooded gateway along the coast from the existing island.
	if not sky_world:
		var ruin := place(Kit.Piece.RUIN,Vector3(6.5,0.0,plan.centers.size()*0.36),Vector3.ONE)
		ruin.rotation.y = deg_to_rad(-18 if level % 2 else 12)

func grass_palette(level: int, earth: bool, sky_world: bool) -> Dictionary:
	var palettes: Array = SKY_MEADOWS if sky_world else (EARTH_MEADOWS if earth else EDEN_MEADOWS)
	return palettes[posmod(level, palettes.size())]

func build_meadows(level: int, middle: float, span: float) -> void:
	var phase := float(level)*0.57
	var rng := RandomNumberGenerator.new()
	rng.seed = level+901
	var rocks: Array[Transform3D] = []
	for side: int in [-1,1]:
		for group in 4:
			var z := middle + (float(group)+0.5)*span/4.0 + sin(float(group)*2.1+float(side))*0.65
			var bank := -8.8+2.7*sin(z*0.21+phase)+0.9*cos(z*0.46) if side < 0 else 10.8+3.4*cos(z*0.16-phase)
			var tree_x := snappedf(bank+side*(3.0+0.35*posmod(group,2))-0.5,VOXEL_SIZE)+0.5
			var tree_z := snappedf(z-middle-0.5,VOXEL_SIZE)+0.5
			var tree_position := Vector3(tree_x,snappedf(terrain_height_at(tree_x,z,phase),VOXEL_SIZE),tree_z)
			build_voxel_tree(tree_position,posmod(group+level+side,3) == 0)
	var meadow_start := 0.75
	var meadow_width := 35.0
	var field_span := maxf(span,90.0)
	var spacing := GRASS_SPACING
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
				if row % 9 == 0 and column % 7 == 0:
					var flower_x := point.x+0.08
					var flower_y := terrain_height_at(flower_x,point.y,phase)
					build_voxel_flower(Vector3(snappedf(flower_x-0.5,VOXEL_SIZE)+0.5,snappedf(flower_y,VOXEL_SIZE),snappedf(point.y-middle-0.5,VOXEL_SIZE)+0.5))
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
				var rock_x := snappedf(bank+side*clampf(inland,meadow_start,meadow_width-0.4)-0.5,VOXEL_SIZE)+0.5
				var rock_z := snappedf(along-middle-0.5,VOXEL_SIZE)+0.5
				var rock_y := snappedf(terrain_height_at(rock_x,along,phase),VOXEL_SIZE)+0.5
				rocks.append(Transform3D(Basis.IDENTITY,Vector3(rock_x,rock_y,rock_z)))
	plant_voxels(rocks,Vector3.ONE,Color("#777b7d"))

func build_meadow_blocks(palette: Dictionary) -> void:
	if meadow_blocks.is_empty():
		return
	var block := MeadowBlock.instantiate() as Node3D
	var soil := block.get_node("Soil") as MeshInstance3D
	var grass_cap := block.get_node("GrassCap") as MeshInstance3D
	var soil_transforms: Array[Transform3D] = []
	var cap_transforms: Array[Transform3D] = []
	for transform in meadow_blocks:
		soil_transforms.append(Transform3D(Basis.IDENTITY,transform.origin+soil.position))
		cap_transforms.append(Transform3D(Basis.IDENTITY,transform.origin+grass_cap.position))
	plant_batch(soil.mesh,soil_transforms,soil.material_override)
	var wind := ShaderMaterial.new()
	wind.shader = MEADOW_WIND_SHADER
	wind.set_shader_parameter("low",palette.low)
	wind.set_shader_parameter("green",palette.green)
	wind.set_shader_parameter("gold",palette.gold)
	var cap_material := MeadowMaterials.make_ground_material(MEADOW_TEXTURE,wind,Vector2.ONE/2.4)
	var cap_mesh := grass_cap.mesh.duplicate() as BoxMesh
	cap_mesh.material = cap_material
	plant_batch(cap_mesh,cap_transforms)
	block.free()
	var grass := MeadowGrass.instantiate() as Node3D
	var blade_a := grass.get_node("BladeA") as MeshInstance3D
	var blade_b := grass.get_node("BladeB") as MeshInstance3D
	var blade_c := grass.get_node("BladeC") as MeshInstance3D
	var blades_a: Array[Transform3D] = []
	var blades_b: Array[Transform3D] = []
	var blades_c: Array[Transform3D] = []
	for transform in meadow_blocks:
		var cell := Vector2i(roundi(transform.origin.x),roundi(transform.origin.z))
		if posmod(cell.x*3+cell.y*5,5) != 0:
			continue
		blades_a.append(Transform3D(Basis.IDENTITY,transform.origin+blade_a.position))
		blades_b.append(Transform3D(Basis.IDENTITY,transform.origin+blade_b.position))
		blades_c.append(Transform3D(Basis.IDENTITY,transform.origin+blade_c.position))
	plant_batch(blade_a.mesh,blades_a,wind)
	plant_batch(blade_b.mesh,blades_b,wind)
	plant_batch(blade_c.mesh,blades_c,wind)
	grass.free()

func build_voxel_flower(at: Vector3) -> void:
	voxel_box(at+Vector3.UP*0.5,Color("#4f9145"))
	voxel_box(at+Vector3.UP*1.5,Color("#edb847"))
	for offset in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		voxel_box(at+Vector3.UP*1.5+offset,Color("#fff0b0"))

func voxel_box(center: Vector3, tint: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE*VOXEL_SIZE
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 1.0
	mesh.material = material
	instance.mesh = mesh
	instance.position = center
	add_child(instance)
	return instance

func build_voxel_tree(at: Vector3, blossom: bool) -> void:
	for height in 2:
		voxel_box(at+Vector3.UP*(float(height)+0.5),Color("#75513d"))
	var leaf_tint := Color("#e88f9d") if blossom else Color("#478b58")
	for offset in [Vector3.ZERO,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		voxel_box(at+Vector3.UP*2.5+offset,leaf_tint)
	voxel_box(at+Vector3.UP*3.5,leaf_tint)

func plant_voxels(transforms: Array[Transform3D], dimensions: Vector3, tint: Color) -> void:
	if transforms.is_empty():
		return
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 1.0
	mesh.material = material
	plant_batch(mesh,transforms)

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
	terrain_middle = middle
	var row_width := SHORE_GRID+1
	terrain_heights.resize(row_width*row_width)
	for z_index in row_width:
		for x_index in row_width:
			var world_x := float(x_index)/SHORE_GRID*100.0-50.0
			var world_z := float(z_index)/SHORE_GRID*100.0-50.0+middle
			terrain_heights[z_index*row_width+x_index] = snappedf(terrain_height_formula(world_x,world_z,phase),TERRAIN_STEP)
	var cells := PackedFloat32Array()
	cells.resize(SHORE_GRID*SHORE_GRID)
	for z_index in SHORE_GRID:
		for x_index in SHORE_GRID:
			var h := (terrain_heights[z_index*row_width+x_index]+terrain_heights[z_index*row_width+x_index+1]+terrain_heights[(z_index+1)*row_width+x_index]+terrain_heights[(z_index+1)*row_width+x_index+1])*0.25
			cells[z_index*SHORE_GRID+x_index] = snappedf(h,TERRAIN_STEP)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z_index in SHORE_GRID:
		for x_index in SHORE_GRID:
			var x0 := float(x_index)*100.0/SHORE_GRID-50.0
			var x1 := x0+100.0/SHORE_GRID
			var z0 := float(z_index)*100.0/SHORE_GRID-50.0
			var z1 := z0+100.0/SHORE_GRID
			var h := cells[z_index*SHORE_GRID+x_index]
			var world_x := (x0+x1)*0.5
			var world_z := (z0+z1)*0.5+middle
			var shore_left := -8.8+2.7*sin(world_z*0.21+phase)+0.9*cos(world_z*0.46)
			var shore_right := 10.8+3.4*cos(world_z*0.16-phase)
			var land_depth := maxf(shore_left-world_x,world_x-shore_right)
			var grass_block := land_depth > 1.2
			if grass_block:
				meadow_blocks.append(Transform3D(Basis.IDENTITY,Vector3(world_x,h-0.5,z0+0.5)))
			else:
				voxel_quad(surface,Vector3(x0,h,z0),Vector3(x0,h,z1),Vector3(x1,h,z0),Vector3(x1,h,z1))
			var bottom := -12.0
			var left_h := cells[z_index*SHORE_GRID+x_index-1] if x_index > 0 else bottom
			var right_h := cells[z_index*SHORE_GRID+x_index+1] if x_index < SHORE_GRID-1 else bottom
			var back_h := cells[(z_index-1)*SHORE_GRID+x_index] if z_index > 0 else bottom
			var front_h := cells[(z_index+1)*SHORE_GRID+x_index] if z_index < SHORE_GRID-1 else bottom
			var wall_top := h-1.0 if grass_block else h
			for block_y in range(floori(left_h),floori(wall_top)):
				voxel_quad(surface,Vector3(x0,float(block_y),z0),Vector3(x0,float(block_y+1),z0),Vector3(x0,float(block_y),z1),Vector3(x0,float(block_y+1),z1))
			for block_y in range(floori(right_h),floori(wall_top)):
				voxel_quad(surface,Vector3(x1,float(block_y),z0),Vector3(x1,float(block_y),z1),Vector3(x1,float(block_y+1),z0),Vector3(x1,float(block_y+1),z1))
			for block_y in range(floori(back_h),floori(wall_top)):
				voxel_quad(surface,Vector3(x0,float(block_y),z0),Vector3(x1,float(block_y),z0),Vector3(x0,float(block_y+1),z0),Vector3(x1,float(block_y+1),z0))
			for block_y in range(floori(front_h),floori(wall_top)):
				voxel_quad(surface,Vector3(x0,float(block_y),z1),Vector3(x0,float(block_y+1),z1),Vector3(x1,float(block_y),z1),Vector3(x1,float(block_y+1),z1))
	surface.generate_normals()
	return surface.commit()

func voxel_quad(surface: SurfaceTool, bottom_left: Vector3, top_left: Vector3, bottom_right: Vector3, top_right: Vector3) -> void:
	surface.set_uv(Vector2.ZERO)
	surface.add_vertex(bottom_left)
	surface.set_uv(Vector2(0,1))
	surface.add_vertex(top_left)
	surface.set_uv(Vector2(1,0))
	surface.add_vertex(bottom_right)
	surface.set_uv(Vector2(1,0))
	surface.add_vertex(bottom_right)
	surface.set_uv(Vector2(0,1))
	surface.add_vertex(top_left)
	surface.set_uv(Vector2.ONE)
	surface.add_vertex(top_right)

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
