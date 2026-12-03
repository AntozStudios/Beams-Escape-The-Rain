extends RefCounted

## Central catalogue for reusable, authored level meshes.
## Meshes stay as OBJ assets; gameplay scripts refer to semantic piece IDs.

enum Piece {
	BRIDGE,
	STONE_WALKWAY,
	STONE_WALL,
	STONE_CORNER,
	STONE_COLUMN,
	STONE_ARCH,
	CASCADE,
	DAISY,
	GRASS,
	RUIN,
	HEART,
	LAKESHORE,
	LIFT,
	LIFT_PISTON,
	MEADOW_ROCK,
	PALLET,
	PAVILION,
	RAILS,
	STAR,
	STAIRS,
	TERRACE,
	TIMBER_BRIDGE,
	TREE_BLOSSOM,
	TREE_SAGE,
	SKY_CITADEL,
	VENT,
	VENT_ROTOR,
	GARDEN_GATE,
	GARDEN_SWITCH,
	GARDEN_LANTERN,
	GARDEN_STREAM,
	SPRING_SHRINE,
	GARDEN_WATERFALL,
	GARDEN_WELL_WATER,
	GARDEN_POOL_WATER,
}

enum Role { WALKWAY, STRUCTURE, MECHANISM, PICKUP, ENVIRONMENT, WATER }

const CATALOG := {
	Piece.BRIDGE: {"mesh": preload("res://art/models/bridge.obj"), "role": Role.WALKWAY, "bounds": Vector3(1.2,4.11,1.0), "origin_y": -3.85, "top_y": 0.26},
	Piece.STONE_WALKWAY: {"mesh": preload("res://art/models/stone_walkway.obj"), "role": Role.WALKWAY, "bounds": Vector3(0.98,0.2,0.98), "origin_y": -0.2, "top_y": 0.0},
	Piece.STONE_WALL: {"mesh": preload("res://art/models/stone_wall.obj"), "role": Role.STRUCTURE, "bounds": Vector3(1.06,0.89,0.28), "origin_y": -0.88, "top_y": 0.01},
	Piece.STONE_CORNER: {"mesh": preload("res://art/models/stone_corner.obj"), "role": Role.STRUCTURE, "bounds": Vector3(1.04,0.89,1.04), "origin_y": -0.88, "top_y": 0.01},
	Piece.STONE_COLUMN: {"mesh": preload("res://art/models/stone_column.obj"), "role": Role.STRUCTURE, "bounds": Vector3(0.48,1.34,0.48), "origin_y": -1.34, "top_y": 0.0},
	Piece.STONE_ARCH: {"mesh": preload("res://art/models/stone_arch.obj"), "role": Role.STRUCTURE, "bounds": Vector3(1.72,1.8,0.33), "origin_y": -1.8, "top_y": 0.0},
	Piece.CASCADE: {"mesh": preload("res://art/models/cascade.obj"), "role": Role.WATER, "bounds": Vector3(3.3,2.81,1.5), "origin_y": -2.73, "top_y": 0.09},
	Piece.DAISY: {"mesh": preload("res://art/models/coastal_daisy.obj"), "role": Role.ENVIRONMENT, "bounds": Vector3(0.31,0.38,0.32), "origin_y": 0.0, "top_y": 0.38},
	Piece.GRASS: {"mesh": preload("res://art/models/coastal_grass.obj"), "role": Role.ENVIRONMENT, "bounds": Vector3(0.36,0.5,0.21), "origin_y": 0.0, "top_y": 0.5},
	Piece.RUIN: {"mesh": preload("res://art/models/coastal_ruin.obj"), "role": Role.STRUCTURE, "bounds": Vector3(2.62,3.11,1.51), "origin_y": -0.25, "top_y": 2.86},
	Piece.HEART: {"mesh": preload("res://art/models/heart.obj"), "role": Role.PICKUP, "bounds": Vector3(0.55,0.12,0.37), "origin_y": -0.06, "top_y": 0.06},
	Piece.LAKESHORE: {"mesh": preload("res://art/models/lakeshore.obj"), "role": Role.WATER, "bounds": Vector3.ONE, "origin_y": 0.0, "top_y": 0.0},
	Piece.LIFT: {"mesh": preload("res://art/models/lift.obj"), "role": Role.MECHANISM, "bounds": Vector3(1.0,0.26,1.0), "origin_y": -0.12, "top_y": 0.14},
	Piece.LIFT_PISTON: {"mesh": preload("res://art/models/lift_piston.obj"), "role": Role.MECHANISM, "bounds": Vector3(0.23,1.0,0.23), "origin_y": 0.0, "top_y": 1.0},
	Piece.MEADOW_ROCK: {"mesh": preload("res://art/models/meadow_rock.obj"), "role": Role.ENVIRONMENT, "bounds": Vector3(0.85,0.64,0.85), "origin_y": -0.3, "top_y": 0.34},
	Piece.PALLET: {"mesh": preload("res://art/models/pallet.obj"), "role": Role.MECHANISM, "bounds": Vector3(0.94,1.0,0.94), "origin_y": 0.0, "top_y": 1.0},
	Piece.PAVILION: {"mesh": preload("res://art/models/pavilion.obj"), "role": Role.STRUCTURE, "bounds": Vector3(2.45,2.3,2.02), "origin_y": 0.0, "top_y": 2.3},
	Piece.RAILS: {"mesh": preload("res://art/models/rails.obj"), "role": Role.MECHANISM, "bounds": Vector3(0.83,0.03,1.94), "origin_y": 0.0, "top_y": 0.03},
	Piece.STAR: {"mesh": preload("res://art/models/star.obj"), "role": Role.PICKUP, "bounds": Vector3(0.55,0.11,0.49), "origin_y": -0.06, "top_y": 0.06},
	Piece.STAIRS: {"mesh": preload("res://art/models/stairs.obj"), "role": Role.WALKWAY, "bounds": Vector3(1.25,1.0,1.22), "origin_y": 0.0, "top_y": 1.0},
	Piece.TERRACE: {"mesh": preload("res://art/models/terrace.obj"), "role": Role.WALKWAY, "bounds": Vector3(1.0,4.3,3.55), "origin_y": -4.3, "top_y": 0.0},
	Piece.TIMBER_BRIDGE: {"mesh": preload("res://art/models/timber_footbridge.obj"), "role": Role.WALKWAY, "bounds": Vector3(0.97,0.2,0.99), "origin_y": -0.2, "top_y": 0.0},
	Piece.TREE_BLOSSOM: {"mesh": preload("res://art/models/tree_blossom.obj"), "role": Role.ENVIRONMENT, "bounds": Vector3(1.05,1.71,0.95), "origin_y": 0.0, "top_y": 1.71},
	Piece.TREE_SAGE: {"mesh": preload("res://art/models/tree_sage.obj"), "role": Role.ENVIRONMENT, "bounds": Vector3(1.05,1.71,0.95), "origin_y": 0.0, "top_y": 1.71},
	Piece.SKY_CITADEL: {"mesh": preload("res://art/models/sky_citadel.obj"), "role": Role.ENVIRONMENT, "bounds": Vector3(9.0,12.0,9.0), "origin_y": 0.0, "top_y": 12.0},
	Piece.VENT: {"mesh": preload("res://art/models/vent.obj"), "role": Role.MECHANISM, "bounds": Vector3(0.88,0.22,0.88), "origin_y": -0.14, "top_y": 0.09},
	Piece.VENT_ROTOR: {"mesh": preload("res://art/models/vent_rotor.obj"), "role": Role.MECHANISM, "bounds": Vector3(0.69,0.09,0.69), "origin_y": 0.014, "top_y": 0.088},
	Piece.GARDEN_GATE: {"mesh": preload("res://art/models/garden_gate.obj"), "role": Role.MECHANISM, "bounds": Vector3(0.18,1.0,0.90), "origin_y": 0.0, "top_y": 1.0},
	Piece.GARDEN_SWITCH: {"mesh": preload("res://art/models/garden_switch.obj"), "role": Role.MECHANISM, "bounds": Vector3(0.64,0.305,0.64), "origin_y": 0.0, "top_y": 0.305},
	Piece.GARDEN_LANTERN: {"mesh": preload("res://art/models/garden_lantern.obj"), "role": Role.ENVIRONMENT, "bounds": Vector3(0.42,1.13,0.42), "origin_y": 0.0, "top_y": 1.13},
	Piece.GARDEN_STREAM: {"mesh": preload("res://art/models/garden_stream.obj"), "role": Role.WATER, "bounds": Vector3(0.96,0.30,6.20), "origin_y": -0.14, "top_y": 0.16},
	Piece.SPRING_SHRINE: {"mesh": preload("res://art/models/spring_shrine.obj"), "role": Role.STRUCTURE, "bounds": Vector3(1.84,2.48,1.38), "origin_y": -0.18, "top_y": 2.30},
	Piece.GARDEN_WATERFALL: {"mesh": preload("res://art/models/garden_waterfall.obj"), "role": Role.WATER, "bounds": Vector3(0.58,0.27,0.04), "origin_y": -0.27, "top_y": 0.0},
	Piece.GARDEN_WELL_WATER: {"mesh": preload("res://art/models/garden_well_water.obj"), "role": Role.WATER, "bounds": Vector3(0.784,0.004,0.784), "origin_y": -0.603, "top_y": 0.0},
	Piece.GARDEN_POOL_WATER: {"mesh": preload("res://art/models/garden_pool_water.obj"), "role": Role.WATER, "bounds": Vector3(1.08,0.004,0.34), "origin_y": 0.0, "top_y": 0.0},
}

static func definition(piece: int) -> Dictionary:
	assert(CATALOG.has(piece), "Unknown level kit piece ID: %d" % piece)
	return CATALOG[piece]

static func mesh(piece: int) -> Mesh:
	return definition(piece)["mesh"]

static func role(piece: int) -> Role:
	return definition(piece)["role"]

static func authored_bounds(piece: int) -> Vector3:
	return definition(piece)["bounds"]

static func top_offset(piece: int) -> float:
	return definition(piece)["top_y"]

static func origin_offset(piece: int) -> float:
	return definition(piece)["origin_y"]

static func place(parent: Node3D, piece: int, at: Vector3, size: Vector3 = Vector3.ONE, angles: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh(piece)
	instance.name = str(Piece.keys()[piece]).to_pascal_case()
	parent.add_child(instance)
	instance.position = at
	instance.scale = size
	instance.rotation = angles
	return instance

static func place_garden_lantern(parent: Node3D, at: Vector3) -> MeshInstance3D:
	var lantern := place(parent, Piece.GARDEN_LANTERN, at)
	for surface in lantern.mesh.get_surface_count():
		var source := lantern.get_active_material(surface) as StandardMaterial3D
		if source == null:
			continue
		var is_glass := source.resource_name.to_lower().contains("glass")
		if not is_glass and source.albedo_texture != null:
			is_glass = source.albedo_texture.resource_path.contains("garden_glass")
		if not is_glass:
			continue
		var glow := source.duplicate() as StandardMaterial3D
		glow.albedo_color = Color("#fff0c8")
		glow.emission_enabled = true
		glow.emission = Color("#ffd78b")
		glow.emission_energy_multiplier = 1.8
		lantern.set_surface_override_material(surface, glow)
	var halo := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.95
	halo.mesh = quad
	var halo_material := ShaderMaterial.new()
	halo_material.shader = preload("res://puzzles/lantern_halo.gdshader")
	halo.material_override = halo_material
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.position.y = 0.79
	lantern.add_child(halo)
	var lamp := OmniLight3D.new()
	lamp.position.y = 0.78
	lamp.light_color = Color("#ffce77")
	lamp.light_energy = 1.2
	lamp.omni_range = 2.2
	lantern.add_child(lamp)
	var pulse := lantern.create_tween().set_loops()
	pulse.tween_property(lamp, "light_energy", 1.45, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pulse.tween_property(lamp, "light_energy", 1.2, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return lantern

static func place_on_surface(parent: Node3D, piece: int, surface: Vector3, size: Vector3 = Vector3.ONE, angles: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	assert(role(piece) == Role.WALKWAY, "Surface placement requires a WALKWAY piece")
	var origin := surface-Vector3.UP*(top_offset(piece)*size.y)
	return place(parent,piece,origin,size,angles)
