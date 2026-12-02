extends Node3D

signal hit(harmful: bool, point: Vector3)
signal heart_collected(heart: Node3D)
signal star_collected(star: Node3D)


const SPAWN_HEIGHT := 25.0
const GROUND := -4.0
const Maps := preload("res://scripts/maps.gd")
const Kit := preload("res://scripts/level_kit.gd")
const Pickup := preload("res://scripts/pickup.gd")
const SidePuzzle := preload("res://scripts/side_puzzle.gd")
const Vent := preload("res://scripts/vent.gd")
var puzzle := SidePuzzle.new()
var plan := Maps.new()
var tiles: Array[MeshInstance3D] = []
const GRACE := [2.0, 4.0, 6.0]
const HEART := Pickup.Kind.HEART
const STAR := Pickup.Kind.STAR
var lift_deck: MeshInstance3D
var lift_piston: MeshInstance3D
var pallet: MeshInstance3D
var pallet_cell := Maps.PALLET_START
var pallet_motion: Tween
var lift_high := false
var ride: Tween
var mirrored: bool

var length := 8
var landing_heights := PackedFloat32Array()
var player: MeshInstance3D
var checkpoint: MeshInstance3D
var rest_cells: Array[Vector2i] = []
var seals: Array[Vector2i] = []
var seal_marks: Array[Label3D] = []
var opened := 0
var warnings: Dictionary = {}
var checkpoint_cell := Vector2i.ZERO
var drops: Array[MeshInstance3D] = []
var speeds := PackedFloat32Array()
var velocities := PackedFloat32Array()
var harmful := PackedByteArray()
var vents: Dictionary = {}
var waiting := 0
var rng := preload("res://scripts/level_random.gd").new()

static func box(parent: Node3D, center: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var body := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = dimensions
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	shape.material = material
	body.mesh = shape
	parent.add_child(body)
	body.position = center
	return body

func elevation(cell: Vector2i) -> int:
	if puzzle.is_inside_tree() and puzzle.is_branch(cell):
		return puzzle.height_at(cell)
	if cell.y == plan.lift_row and plan.contains(cell):
		return plan.heights[cell.y + (1 if lift_high else -1)]
	return plan.heights[cell.y] if plan.contains(cell) else -3

func surface_y(cell: Vector2i) -> float:
	var on_pallet := pallet != null and cell == pallet_cell
	return GROUND + elevation(cell) + (1.0 if on_pallet else 0.0)

func terrain_at(cell: Vector2i) -> int:
	return plan.surfaces[cell.y]

func build(index: int, actor: MeshInstance3D, world: int) -> void:
	player = actor
	if not plan.generate(world,index):
		return
	length = plan.centers.size()
	mirrored = index%2 == 1
	rng.reset(index)
	var base := self
	checkpoint_cell = plan.center_at(length-1)
	rest_cells.assign([Vector2i.ZERO,plan.center_at(length/2),checkpoint_cell])
	var meshes: Array[BoxMesh] = []
	for kind in Maps.COLORS.size():
		var mesh := BoxMesh.new()
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("#f1ddcf") if world == Maps.SKY_TOWER and kind != 1 else Maps.COLORS[kind]
		if kind == 1:
			var water := ShaderMaterial.new()
			water.shader = preload("res://art/water.gdshader")
			mesh.material = water
		else:
			mesh.material = material
		meshes.append(mesh)
	for row in length:
		var center := plan.center_at(row)
		if row == plan.lift_row:
			var dock := Vector3(center.x,surface_y(center),3.5-row)
			lift_deck = Kit.place(base,Kit.Piece.LIFT,dock)
			box(base,dock-Vector3.UP*2.1,Vector3(0.32,3,0.32),Color("#ad98ad"))
			lift_piston = Kit.place(base,Kit.Piece.LIFT_PISTON,dock-Vector3.UP*0.64)
			set_lift_height(dock.y)
			continue
		for x in range(center.x-1,center.x+2):
			var block_count := maxi(1,ceili(1.5+plan.heights[row]))
			for block_index in block_count:
				var tile := MeshInstance3D.new()
				tile.mesh = meshes[plan.surfaces[row]]
				base.add_child(tile)
				tile.position = Vector3(x,surface_y(center)-0.5-float(block_index),3.5-row)
				tiles.append(tile)
	if plan.has_pallet:
		build_pallet()
	var anchor := plan.center_at(length-4) + Vector2i.LEFT
	add_child(puzzle)
	puzzle.build(index,anchor,plan.heights[anchor.y],GROUND,plan.center_at(anchor.y+1)+Vector2i.LEFT)
	for i in range(4):
		var cell := plan.center_at((i+1)*(length-1)/5)
		cell.x += 1 if i%2 == 0 else -1
		if i == 3:
			cell = puzzle.cell(4)
		create_pickup(base,HEART if i == 1 else STAR,cell,0.85)
	if index%3 == 2:
		for row: int in [length-3,2]:
			var cell := plan.center_at(row)
			seals.append(cell)
			rest_cells.append(cell)
			var mark := Label3D.new()
			mark.text = str(seals.size())
			mark.font_size = 96
			mark.pixel_size = 0.008
			mark.outline_size = 8
			mark.outline_modulate = Color("#403952")
			mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			base.add_child(mark)
			mark.position = Vector3(cell.x,surface_y(cell)+0.85,3.5-row)
			seal_marks.append(mark)
	if index == 1 and world == Maps.CLASSIC:
		build_test_vents(base)
		build_block_gallery(base)
	for cell in rest_cells:
		if cell != checkpoint_cell and cell.y != plan.lift_row:
			var plate := box(base,Vector3(cell.x,surface_y(cell)+0.025,3.5-cell.y),Vector3(0.62,0.05,0.62),Color("#b5f3de"))
			plate.rotation.y = PI/4
	var garden := preload("res://scripts/terrace_garden.gd").new()
	base.add_child(garden)
	garden.build(plan,index,world == Maps.EARTH,world == Maps.SKY_TOWER)
	var rain_meshes: Array[BoxMesh] = []
	for rain_color: Color in [Color("#8595b4"),Maps.RAIN_RED]:
		var rain_mesh := BoxMesh.new()
		rain_mesh.size = Vector3(0.2,0.5,0.2)
		var material := StandardMaterial3D.new()
		material.albedo_color = rain_color
		material.emission_enabled = true
		material.emission = rain_color
		material.emission_energy_multiplier = 0.25
		rain_mesh.material = material
		rain_meshes.append(rain_mesh)
	for x in range(mini(-3,puzzle.cell(3).x),4):
		for row in length:
			var point := Vector3(x, GROUND - 0.5, 3.5 - row)
			if plan.has_pallet and x == 0 and row <= 3:
				continue
			var roof_rain := puzzle.kind == SidePuzzle.Kind.SHELTER and Vector2i(x,row) == puzzle.cell(3)
			if not roof_rain and (not plan.contains(Vector2i(x,row)) or Vector2i(x,row) in rest_cells or rng.next_word() % 8 != 0):
				continue
			var red := 1 if roof_rain else (0 if index == 1 else rng.next_word() % 2)

			var drop := MeshInstance3D.new()
			drop.mesh = rain_meshes[red]
			drop.position = Vector3(x,SPAWN_HEIGHT,point.z)
			add_child(drop)
			if red:
				var marker := box(base,Vector3(x,GROUND+elevation(Vector2i(x,row))+0.025,point.z),Vector3(0.35,0.018,0.35),Color("#bd394c"))
				marker.rotation.y = PI/4
				marker.hide()
				warnings[drops.size()] = marker
			drops.append(drop)
			landing_heights.append(GROUND + elevation(Vector2i(x,row)))
			harmful.append(red)
			speeds.append(rng.rain_speed())
			velocities.append(0)
	checkpoint = box(base, Vector3(checkpoint_cell.x, GROUND+elevation(checkpoint_cell)+0.025,3.5-checkpoint_cell.y), Vector3(1,0.025,1), Color.WHITE)
	if not seals.is_empty():
		checkpoint.mesh.material.albedo_color = Color("#766689")
	checkpoint.mesh.material.albedo_texture = preload("res://art/EndTop.png")

func build_test_vents(base: Node3D) -> void:
	for placement in plan.fan_launches:
		var cell: Vector2i = placement["cell"]
		var normal: Vector3 = placement["normal"]
		var fan := Vent.new()
		base.add_child(fan)
		fan.configure(placement["direction"],placement["target"],normal)
		var mount_point := Vector3(cell.x,surface_y(cell)+0.05,3.5-cell.y)
		if normal.y < -0.9:
			mount_point.y = surface_y(cell)+1.45
		elif absi(roundi(normal.x)) == 1:
			mount_point.x = cell.x-normal.x*0.565
			mount_point.y = surface_y(cell)+0.5
		fan.position = mount_point
		vents[cell] = fan

func build_block_gallery(base: Node3D) -> void:
	var pieces: Array = Kit.CATALOG.keys()
	pieces.sort()
	var display_x := 2.35
	for index in pieces.size():
		var piece: int = pieces[index]
		var z := 3.5-float(index)
		Kit.place(base,Kit.Piece.STONE_WALKWAY,Vector3(display_x,GROUND,z),Vector3(0.82,0.7,0.82))
		var bounds := Kit.authored_bounds(piece)
		var scale_factor := minf(0.72/maxf(bounds.x,bounds.z),1.05/maxf(bounds.y,0.35))
		scale_factor = clampf(scale_factor,0.16,1.35)
		var origin_y := GROUND-Kit.origin_offset(piece)*scale_factor
		Kit.place(base,piece,Vector3(display_x,origin_y,z),Vector3.ONE*scale_factor)
		var title := Label3D.new()
		title.text = Kit.Piece.keys()[piece].to_pascal_case()
		title.font_size = 24
		title.pixel_size = 0.004
		title.outline_size = 5
		title.outline_modulate = Color("#403952")
		title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		base.add_child(title)
		title.position = Vector3(display_x,GROUND+0.55,z)

func vent_at(cell: Vector2i) -> Vent:
	return vents.get(cell) as Vent

func build_pallet() -> void:
	pallet_cell = Maps.PALLET_START
	var floor_y := GROUND + elevation(pallet_cell)
	pallet = Kit.place(self,Kit.Piece.PALLET,Vector3(pallet_cell.x,floor_y,3.5-pallet_cell.y))

func push_pallet(from: Vector2i, next: Vector2i, duration: float) -> bool:
	if pallet == null or next != pallet_cell:
		return true
	if pallet_motion != null and pallet_motion.is_running():
		return false
	var step := next-from
	if absi(step.x)+absi(step.y) != 1:
		return false
	var destination := pallet_cell+step
	if not plan.contains(destination) or destination == plan.center_at(plan.lift_row):
		return true
	if puzzle.is_branch(destination) or destination == checkpoint_cell or destination in seals or vents.has(destination):
		return true
	# The pallet can slide over a flat terrace, but it cannot climb or descend
	# onto another terrain band. If blocked, the player steps onto it instead.
	if plan.heights[destination.y] != plan.heights[pallet_cell.y]:
		return true
	pallet_cell = destination
	var floor_y := GROUND+elevation(destination)
	var destination_position := Vector3(destination.x,floor_y,3.5-destination.y)
	pallet_motion = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pallet_motion.tween_property(pallet,"position",destination_position,duration)
	return true

func ride_lift(cell: Vector2i) -> void:
	lift_high = not lift_high
	var top := surface_y(cell)
	ride = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	ride.set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	ride.tween_method(set_lift_height,lift_deck.position.y+0.12,top,0.85)
	ride.tween_property(player,"position:y",top+0.5,0.85)

func reset_lift() -> void:
	if ride:
		ride.kill()
	lift_high = false
	set_lift_height(surface_y(plan.center_at(plan.lift_row)))

func set_lift_height(top: float) -> void:
	lift_deck.position.y = top-0.12
	lift_piston.scale.y = top-0.24-lift_piston.position.y

func activate_seal(cell: Vector2i) -> bool:
	if opened >= seals.size() or cell != seals[opened]:
		return false
	seal_marks[opened].text = "\u2713"
	opened += 1
	if opened == seals.size():
		checkpoint.mesh.material.albedo_color = Color.WHITE
	return true

func create_pickup(base: Node3D, kind: int, cell: Vector2i, height_offset: float) -> void:
	var pickup := Pickup.new()
	pickup.configure(kind,player)
	base.add_child(pickup)
	pickup.place(Vector3(cell.x,GROUND+elevation(cell)+height_offset,3.5-cell.y))
	pickup.collected.connect(_on_pickup_collected)

func _on_pickup_collected(pickup: Node3D) -> void:
	if int(pickup.get_meta("kind")) == HEART:
		heart_collected.emit(pickup)
	else:
		star_collected.emit(pickup)

func consume_checkpoint() -> void:
	checkpoint.queue_free()
	var glow := box(self, checkpoint.position, Vector3(1,0.025,1), Color.WHITE)
	glow.mesh.material.albedo_texture = preload("res://art/EndTop.png")
	var pulse := create_tween().set_trans(Tween.TRANS_SINE)
	pulse.tween_property(glow,"scale",Vector3(1.5,1,1.5),0.6333)
	pulse.tween_property(glow,"scale",Vector3.ONE,0.65)
	pulse.tween_callback(glow.queue_free)

func _physics_process(delta: float) -> void:
	for i in drops.size():
		var drop := drops[i]
		if not drop.visible:
			continue
		# Unity applied acceleration multiplied by frame time before the physics step.
		velocities[i] += speeds[i] * delta / 50.0
		drop.position.y -= velocities[i] * delta
		if warnings.has(i):
			warnings[i].visible = drop.position.y - landing_heights[i] < velocities[i]*0.8 + 1.0
		var p := player.to_local(drop.global_position)
		var contact := player.visible and absf(p.x) <= 0.60 and absf(p.z) <= 0.60 and absf(p.y) <= 0.75
		var covered := puzzle.kind == SidePuzzle.Kind.SHELTER and puzzle.active and is_equal_approx(drop.position.x,float(puzzle.cell(3).x)) and is_equal_approx(drop.position.z,3.5-puzzle.entrance.y)
		if covered and drop.position.y <= landing_heights[i]+1.75:
			drop.hide()
			warnings[i].hide()
			waiting += 1
			continue
		if contact:
			hit.emit(bool(harmful[i]),drop.global_position)
		elif drop.position.y <= landing_heights[i] + 0.25:
			var splash := MeshInstance3D.new()
			splash.mesh = drop.mesh
			add_child(splash)
			splash.position = Vector3(drop.position.x,landing_heights[i]+0.025,drop.position.z)
			splash.scale = Vector3(2.5,0.1,2.5)
			var timer := create_tween()
			timer.tween_interval(0.5)
			timer.tween_callback(splash.queue_free)
		else:
			continue
		drop.hide()
		if warnings.has(i):
			warnings[i].hide()
		waiting += 1
	if waiting == drops.size():
		for i in drops.size():
			drops[i].position.y = SPAWN_HEIGHT
			velocities[i] = 0
			drops[i].show()
		waiting = 0
