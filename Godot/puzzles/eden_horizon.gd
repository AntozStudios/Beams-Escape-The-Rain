extends Node3D

const Kit := preload("res://scripts/level_kit.gd")
const TREE := preload("res://art/quaternius_trees/CommonTree_1.gltf")
const LIMESTONE := Color("#b7ad8a")
const BASALT := Color("#696775")

var garden: Node3D
var grass_mesh: Mesh
var flower_mesh: Mesh
var formations: Array[Node3D] = []
var drifters: Array[Node3D] = []
var elapsed := 0.0
var slopes: Array[Vector4] = []

func build(host: Node3D, motif: String) -> void:
	garden = host
	grass_mesh = preload("res://art/models/coastal_grass.obj").duplicate()
	grass_mesh.surface_set_material(0,garden.meadow_blade_material)
	flower_mesh = garden.flower_mesh(Color("#edd6a8"))
	match motif:
		"dew":
			grove(Vector3(0,0,-3.3),3,0.82)
			sanctuary(Vector3(6,0.5,-4.3),1.2)
		"moss":
			for i in 4:
				shelf(Vector3(-2+i*2.15,0.4+i*0.82,-3.5-i*0.35),1.55,2.4+i*0.35)
		"call":
			arcade(Vector3(-1,1.4,-3.4),3)
			arcade(Vector3(6,0.7,-4.3),2)
		"sunset":
			halo(Vector3(4,2.8,-4.6),2.15)
		"sleep":
			grove(Vector3(1,-0.1,-3.6),5,1.05)
		"brook":
			spire(Vector3(-2.2,0.1,-2.8),2.3)
		"grove":
			grove(Vector3(-2.1,0,-2.5),4,0.9)
			grove(Vector3(6,-0.4,-4.2),3,0.71)
		"pool":
			sanctuary(Vector3(3,-0.45,-4),1.65)
			shelf(Vector3(-2,-0.8,-2.7),1.8,1.1)
		"stones":
			for i in 7:
				var angle := i*0.46
				spire(Vector3(3.0-5.3*cos(angle),-0.8,-1.7-2.8*sin(angle)),0.85+1.25*sin(angle))
		"shelter":
			arcade(Vector3(-0.3,1.2,-4.0),4)
			sanctuary(Vector3(7.7,1.55,-4.0),0.76)
		"apple":
			grove(Vector3(3,0.45,-4.4),1,2.05)
			grove(Vector3(-2,-0.2,-2.6),2,0.74)
		"sluice":
			arcade(Vector3(6.6,1.35,-3.1),2)
		"window":
			for i in 3:
				var perch := shelf(Vector3(-1+i*3.1,0.85+i*0.88,-3.7),1.05,1.8)
				Kit.place(perch,Kit.Piece.STONE_ARCH,Vector3.UP*2.2,Vector3.ONE*1.22)
				drifters.append(perch)
		"fern":
			for i in 7:
				var angle := i*0.46
				var terrace := shelf(Vector3(3.4-4.8*cos(angle),0.18+i*0.28,-2.0-2.6*sin(angle)),1.28,2.2)
				var fern := MeshInstance3D.new()
				fern.mesh = preload("res://art/models/eden_fern.obj")
				fern.scale = Vector3.ONE*2.8
				terrace.add_child(fern)
		"well":
			var observatory := shelf(Vector3(3.6,0.7,-4.1),2.0,2.7)
			Kit.place(observatory,Kit.Piece.SKY_CITADEL,Vector3.ZERO,Vector3.ONE*0.32)
		"arch":
			arcade(Vector3(-1.9,0.35,-3.6),2)
			var portal := shelf(Vector3(5,1.0,-4),2.1,3.8)
			Kit.place(portal,Kit.Piece.STONE_ARCH,Vector3.UP*3.9,Vector3.ONE*2.17)
		"wind":
			# Wind cuts a saddle into the dune, with reed beds on the two crests.
			for i in 3:
				var dune := shelf(Vector3(-0.7+i*2.7,0.28+0.58*absf(i-1),-3.1-sin(i)),1.6,1.3)
				for j in 17:
					var reed := Kit.place(dune,Kit.Piece.GRASS,Vector3(sin(j*2.4),0,cos(j*1.7)*0.72),Vector3(1.2,2.1,1.2))
					reed.rotation.z = -0.28
		"mirror":
			# Two limestone faces frame the still pools.
			spire(Vector3(-0.3,-0.1,-3.3),1.6)
			spire(Vector3(6.6,-0.1,-3.3),1.6)
		"stars":
			var lookout := shelf(Vector3(3.2,1.35,-3.7),2.1,2.4)
			Kit.place(lookout,Kit.Piece.RUIN,Vector3.ZERO,Vector3.ONE*0.94)
			for i in 5:
				var angle := PI*(0.1+0.2*i)
				var marker := Vector3(cos(angle)*1.45,0,sin(angle)*1.45)
				stone(lookout,marker+Vector3.UP*0.27,0.13,0.10,0.54,LIMESTONE)
				Kit.place(lookout,Kit.Piece.STAR,marker+Vector3.UP*0.58,Vector3.ONE*0.47,Vector3(PI/2,0,0))
	if not slopes.is_empty():
		build_hillside()
	for item in drifters:
		item.set_meta("rest_y",item.position.y)

func stone(parent: Node3D, at: Vector3, bottom: float, top: float, height: float, color: Color) -> void:
	var shape := CylinderMesh.new()
	shape.radial_segments = 7
	shape.rings = 0
	shape.height = height
	shape.bottom_radius = bottom
	shape.top_radius = top
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	shape.material = mat
	var item := MeshInstance3D.new()
	item.mesh = shape
	item.position = at
	parent.add_child(item)

func shelf(at: Vector3, radius: float, depth: float) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.position = at
	formations.append(root)
	var grass: Color = garden.meadow_blade_material.get_shader_parameter("green")
	if garden.song_garden == "window":
		stone(root,Vector3.DOWN*0.09,radius*0.98,radius,0.18,grass)
		stone(root,Vector3.DOWN*(0.18+depth*0.23),radius*0.82,radius*0.98,depth*0.46,BASALT.lightened(0.13))
		stone(root,Vector3.DOWN*(0.18+depth*0.73),radius*0.27,radius*0.82,depth*0.54,BASALT)
	else:
		slopes.append(Vector4(at.x,at.y,at.z,radius))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(at)
	var grass_poses: Array[Transform3D] = []
	var flower_poses: Array[Transform3D] = []
	for j in ceili(190*radius*radius):
		var angle := rng.randf_range(0,TAU)
		var distance := 0.89*radius*sqrt(rng.randf())
		var spot := Vector3(cos(angle)*distance,0.0,sin(angle)*distance)
		grass_poses.append(garden.grass_pose(spot,garden.meadow_wave(spot+at),-100.0,rng))
		if rng.randf() < 0.025:
			flower_poses.append(Transform3D(Basis(Vector3.UP,angle),spot))
	garden.plant_batch(grass_mesh,grass_poses,root)
	garden.plant_batch(flower_mesh,flower_poses,root)
	return root

# Form one continuous hillside from the rear meadow to the landmark terraces.
# The shared grid includes their shoulders, so woodland, ruins and dunes sit
# directly on the same ground as the puzzle island.
func build_hillside() -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grass: Color = garden.meadow_blade_material.get_shader_parameter("green")
	const STEP := 0.42
	var rows := {}
	for site in slopes:
		var bank_point := Vector2(site.x,site.z)
		var nearest := INF
		for bank: Rect2 in garden.banks:
			var candidate := bank_point.clamp(bank.position,bank.end)
			if candidate.distance_squared_to(Vector2(site.x,site.z)) < nearest:
				nearest = candidate.distance_squared_to(Vector2(site.x,site.z))
				rows[site] = candidate
	# Vertices carry elevation and signed distance to the outer cliff edge.
	var samples := {}
	var cells := {}
	for site in slopes:
		var centre := Vector2(site.x,site.z)
		var bank: Vector2 = rows[site]
		var reach := Vector2.ONE*(site.w+1.6)
		var low := Vector2i(((centre.min(bank)-reach)/STEP).floor())
		var high := Vector2i(((centre.max(bank)+reach)/STEP).ceil())
		for x in range(low.x,high.x+1):
			for z in range(low.y,high.y+1):
				var key := Vector2i(x,z)
				var pos := Vector2(key)*STEP
				var terrace := pos.distance_to(centre)-site.w
				var along := bank-centre
				var t := clampf((pos-centre).dot(along)/maxf(0.001,along.length_squared()),0,1)
				var distance := pos.distance_to(centre+along*t)
				var width := lerpf(site.w+1.15,1.05,t)
				var edge := width-distance+0.16*sin(x*0.72+z*0.64)
				if edge < -STEP: continue
				var h := lerpf(site.y,-0.27,smoothstep(0.0,1.0,t))
				h = lerpf(-0.65,h,smoothstep(0.0,0.95,edge))
				h = lerpf(h,site.y,1.0-smoothstep(0.0,0.85,terrace))
				# Keep the connecting toe beneath the existing meadow surface.
				if garden.inside_bank(pos): h = minf(h,-0.28)
				var old: Vector2 = samples.get(key,Vector2(-5,-5))
				samples[key] = Vector2(maxf(old.x,h),maxf(old.y,edge))
	for key: Vector2i in samples:
		var corners := [key,key+Vector2i.RIGHT,key+Vector2i.ONE,key+Vector2i.DOWN]
		var complete := true
		var distance := 0.0
		for corner in corners:
			if not samples.has(corner):
				complete = false
				break
			distance += samples[corner].y
		if complete and distance >= 0.0: cells[key] = true
	for key: Vector2i in cells:
		var points := PackedVector3Array()
		for offset: Vector2i in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.ONE,Vector2i.DOWN]:
			var corner := key+offset
			points.append(Vector3(corner.x*STEP,samples[corner].x,corner.y*STEP))
		var shade := grass.lightened(0.035*(1.0+sin(key.x*0.43+key.y*0.52)))
		for i in [0,1,2,0,2,3]:
			mesh.set_color(shade)
			mesh.add_vertex(points[i])
		var directions := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
		for edge in 4:
			if cells.has(key+directions[edge]): continue
			var a := points[edge]
			var b := points[(edge+1)%4]
			var foot_a := Vector3(a.x,-2.5+0.18*sin(a.x+a.z),a.z)
			var foot_b := Vector3(b.x,-2.5+0.18*sin(b.x+b.z),b.z)
			for point in [b,a,foot_a,b,foot_a,foot_b]:
				mesh.set_color(BASALT if point.y < -2 else BASALT.lightened(0.21))
				mesh.add_vertex(point)
	mesh.generate_normals()
	var terrain := MeshInstance3D.new()
	terrain.mesh = mesh.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	terrain.material_override = mat
	add_child(terrain)
	formations.append(terrain)

func grove(at: Vector3, count: int, size: float) -> void:
	var root := shelf(at,1.4+count*0.27,2.4)
	for i in count:
		var tree := TREE.instantiate() as Node3D
		var angle := i*TAU/count
		var spread := 0.0 if count==1 else 1.5
		tree.position = Vector3(cos(angle)*spread,0,sin(angle)*spread*0.67)
		tree.scale = Vector3.ONE*(0.62*size*(1.0+sin(i)*0.13))
		tree.rotation.y = i*1.6
		garden.apply_wind(tree)
		root.add_child(tree)

func sanctuary(at: Vector3, size: float) -> void:
	var root := shelf(at,size*1.7,2.0)
	Kit.place(root,Kit.Piece.PAVILION,Vector3.ZERO,Vector3.ONE*size)

func spire(at: Vector3, size: float) -> void:
	var root := shelf(at,size*0.61,1.6)
	stone(root,Vector3.UP*size*0.78,size*0.51,size*0.30,size*1.56,LIMESTONE)
	stone(root,Vector3.UP*size*1.88,size*0.30,0.03,size*0.64,LIMESTONE.lightened(0.16))

func arcade(at: Vector3, count: int) -> void:
	for i in count:
		var root := shelf(at+Vector3(i*1.89,0,0),1.07,2.4)
		Kit.place(root,Kit.Piece.STONE_ARCH,Vector3.UP*2.05,Vector3(1.13,1.14,1.3))

func halo(at: Vector3, radius: float) -> void:
	var root := shelf(at-Vector3.UP*radius,radius*0.79,2.0)
	var ring := TorusMesh.new()
	ring.inner_radius = radius*0.84
	ring.outer_radius = radius
	ring.rings = 16
	ring.ring_segments = 5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#d6bb84")
	ring.material = mat
	var hoop := MeshInstance3D.new()
	hoop.mesh = ring
	hoop.rotation.x = PI/2.0
	hoop.position.y = radius
	root.add_child(hoop)

func _process(delta: float) -> void:
	elapsed += delta
	for i in drifters.size():
		var item := drifters[i]
		item.position.y = float(item.get_meta("rest_y")) + 0.16*sin(elapsed*0.52+i)
	var camera := get_viewport().get_camera_3d()
	if camera:
		for item in formations:
			var toward := item.global_position - Vector3(3.5,0,1.5)
			if not slopes.is_empty(): toward = Vector3(-0.5,0,-5.5)
			item.visible = toward.dot(camera.global_transform.basis.z) < 1.4
