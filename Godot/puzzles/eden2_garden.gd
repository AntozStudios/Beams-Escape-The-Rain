extends "res://puzzles/spring_garden.gd"

const MEADOW_WIND := preload("res://puzzles/spring_meadow.gdshader")

# Soil, blade tips and flowers carry the motif across both banks.
const PLANTING := {
	"dew": ["68937b","b4d9ac","e3f6ef"], "moss": ["405b42","81a454","dfd79c"],
	"call": ["6b794e","bad17c","ffd890"], "sunset": ["575742","c18b51","ffd681"],
	"sleep": ["233f44","567b69","a7aac3"], "brook": ["395f58","81aa88","c7dec6"],
	"grove": ["718a53","b7cd78","ece9bf"], "pool": ["487567","8cb9a2","e1eee0"],
	"stones": ["737866","b3b895","ece0c8"], "shelter": ["48695c","8ea88a","c7b9d1"],
	"apple": ["687041","c0ab60","f1bb9c"], "sluice": ["597959","a0b97c","efdba4"],
	"window": ["728982","b7c8b3","ece6fa"], "fern": ["325b43","70a26a","d6c68f"],
	"well": ["263c52","596e86","cfcae6"], "arch": ["595c4e","aa985d","f6d29b"]
}

func build(board) -> void:
	var palette: Array = PLANTING[song_garden]
	meadow_blade_material = ShaderMaterial.new()
	meadow_blade_material.shader = MEADOW_WIND
	meadow_blade_material.set_shader_parameter("low", Color(palette[0]).darkened(0.38))
	meadow_blade_material.set_shader_parameter("green", Color(palette[0]))
	meadow_blade_material.set_shader_parameter("gold", Color(palette[1]))
	match song_garden:
		"pool", "well", "stones":
			reserved_ground.append(Rect2(-0.2,2.88,3.55,2.24))
		"shelter":
			reserved_ground.append(Rect2(0.15,-0.25,1.7,1.4))
			reserved_ground.append(Rect2(0.1,3.9,3.4,0.95))
		"call":
			reserved_ground.append(Rect2(2.5,4,0.9,0.45))
			reserved_ground.append(Rect2(4.63,4,0.9,0.45))
	# Keep Eden's raised soil banks, warm stone, grass cap, and open water channel.
	block(Vector3(3.5, -1.02, 2), Vector3(9.0, 0.38, 7.0), SHADE)
	block(Vector3(1.55, -0.55, 2), Vector3(4.45, 0.62, 6.35), STONE)
	meadow_cap(board, Vector3(1.55, -0.22, 2), Vector3(4.45, 0.08, 6.35))
	block(Vector3(6.18, -0.55, 2), Vector3(3.50, 0.62, 6.35), STONE)
	meadow_cap(board, Vector3(6.18, -0.22, 2), Vector3(3.50, 0.08, 6.35))
	var stream := Kit.place(self, Kit.Piece.GARDEN_STREAM, Vector3(4.05, -0.56, 2))
	if song_garden != "pool":
		apply_water_animation(stream)
	var waterfall := Kit.place(self, Kit.Piece.GARDEN_WATERFALL, Vector3(4.05, -0.49, 5.08))
	waterfall.visible = song_garden != "pool"
	if waterfall.visible:
		apply_water_animation(waterfall, true)
	# The stream empties into a shallow stone basin at the south edge.
	block(Vector3(4.05, -0.65, 5.02), Vector3(0.70, 0.34, 0.10), SHADE)
	block(Vector3(4.05, -0.79, 5.20), Vector3(1.12, 0.10, 0.42), SHADE)
	var pool_water := Kit.place(self, Kit.Piece.GARDEN_POOL_WATER, Vector3(4.05, -0.735, 5.20))
	if song_garden != "pool":
		apply_water_animation(pool_water)
	block(Vector3(4.05, -0.71, 5.43), Vector3(1.42, 0.25, 0.12), TRIM)
	for x in [3.40, 4.70]:
		block(Vector3(x, -0.71, 5.18), Vector3(0.12, 0.25, 0.48), TRIM)
	# Every playable tile crossing the stream receives a real timber footbridge.
	for cell: Vector2i in board.tiles:
		if cell.x != 4 or board.tiles[cell] == "H":
			continue
		var at := Vector3(cell.x, board.heights[cell], cell.y)
		Kit.place_on_surface(self, Kit.Piece.TIMBER_BRIDGE, at, Vector3.ONE, Vector3(0, PI / 2, 0))
	# A carved arch frames the latched garden gate.
	if "G" in board.tiles.values():
		var gate: Vector2i = board.tiles.find_key("G")
		Kit.place(self, Kit.Piece.STONE_ARCH, Vector3(gate.x, 1.8 * 0.78, gate.y), Vector3(0.78, 0.78, 0.78), Vector3(0, PI / 2, 0))
	# The banks and planting reuse Eden 1's animated grass, flowers, and tree shaders.
	plant_banks(board)
	if song_garden not in ["grove","stones","fern","window"]:
		orchard_tree(-0.45, 3.15, -0.18, 1.05)
		orchard_tree(7.46, 4.25, -0.18, 0.92)

	add_landmark(song_garden, board)

func plant_banks(board) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = song_garden.hash()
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
				if song_garden == "fern" and Vector2(x-2.1,z-2.95).length() < 1.65:
					continue
				if song_garden == "shelter" and absf(z-4.35) < 0.55 and x < 3.6:
					continue
				if song_garden in ["pool","well","stones"] and Vector2((x-1.6)/1.8,(z-3.85)/0.94).length() < 1:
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
	blades.surface_set_material(0, meadow_blade_material)
	plant_batch(blades, grass)
	plant_batch(flower_mesh(Color(PLANTING[song_garden][2])), daisies)
	plant_batch(flower_mesh(Color("#e79a89")), coral)

func add_landmark(kind: String, board) -> void:
	match kind:
		"dew", "brook":
			for i in 16:
				var z := -0.85 + i * 0.36
				var x := 3.53 if i % 2 == 0 else 4.57
				if board.tiles.has(Vector2i(roundi(x),roundi(z))):
					continue
				for stem in 3:
					var root := Vector3(x + stem*0.052,-0.18,z)
					var h := 0.41 + 0.09*sin(i+stem)
					tapered(root+Vector3.UP*h/2,0.022,0.009,h,5,LEAF)
					if kind == "dew":
						tapered(root+Vector3.UP*h,0.038,0.012,0.059,8,Color("#d0f0ef"))
					else:
						tapered(root+Vector3.UP*h,0.037,0.03,0.14,8,SHADE)
		"moss":
			for cell: Vector2i in board.tiles:
				if board.tiles[cell] not in [".","2"]: continue
				for i in 3:
					var pos := Vector3(cell.x-0.39+i*0.12,board.heights[cell]+0.012,cell.y+0.38)
					var moss := tapered(pos,0.10,0.085,0.029,9,Color("#7f9957"))
					moss.scale.z = 0.57
		"call":
			for x in [2.95,5.08]:
				var root := Vector3(x,-0.18,4.2)
				block(root+Vector3.UP*0.63,Vector3(0.09,1.26,0.1),SHADE)
				block(root+Vector3.UP*1.25,Vector3(0.78,0.085,0.1),TRIM)
				for i in 3:
					var h := 0.3+i*0.095
					tapered(root+Vector3((i-1)*0.20,1.18-h/2,0),0.041,0.041,h,8,Color("#d3af66"))
		"sunset", "sleep":
			for i in 4:
				orchard_tree(0.18+i*0.96,-0.82,-0.18,0.78+0.13*sin(i))
			if kind == "sleep":
				orchard_tree(6.65,-0.74,-0.18,1.1)
		"grove":
			for pos: Vector2 in [Vector2(0, -0.75), Vector2(2.6, -0.82), Vector2(5.6, -0.8)]:
				var tree := orchard_tree(pos.x, pos.y, -0.18, 0.78)
				if tree == null:
					continue
				pos = Vector2(tree.position.x, tree.position.z)
				tapered(Vector3(pos.x, 0.28, pos.y), 0.108, 0.075, 0.92, 12, Color("#eee8d5"))
				for i in 4:
					block(Vector3(pos.x+0.017*sin(i),i*0.16,pos.y+0.087-i*0.003),Vector3(0.086,0.024,0.032),Color("#54554d"))
		"pool":
			var pond := tapered(Vector3(1.6,-0.14,3.85),1.0,1.0,0.10,40,STONE)
			pond.scale = Vector3(1.65,1,0.83)
			var water := tapered(Vector3(1.6,-0.08,3.85),1.0,1.0,0.025,40,Color("#76b2ac"))
			water.scale = Vector3(1.56,1,0.75)
			for i in 5:
				tapered(Vector3(0.7+i*0.23,-0.052,3.68+0.15*sin(i)),0.105,0.105,0.017,11,LEAF)
		"well":
			var base := Vector3(1.0, -0.05, 4.15)
			Kit.place(self, Kit.Piece.SPRING_SHRINE, base)
			Kit.place(self, Kit.Piece.GARDEN_WELL_WATER, base)
			for i in 5:
				var angle := i * TAU / 5
				var star := block(base + Vector3(cos(angle)*0.22, 0.609, sin(angle)*0.22), Vector3(0.055,0.012,0.055), Color("#eee8ba"))
				star.rotation.y = PI / 4
		"stones":
			for i in 7:
				var pos := Vector3(0.12 + i * 0.49, -0.09, 3.82 + 0.36 * sin(i))
				var pebble := Kit.place(self, Kit.Piece.MEADOW_ROCK, pos, Vector3(0.61,0.51,0.72), Vector3(0,i,0))
				var river_stone := StandardMaterial3D.new()
				river_stone.albedo_color = Color("#c5bca8").lerp(Color("#899a9e"),float(i%3)*0.33)
				river_stone.roughness = 0.58
				pebble.material_override = river_stone

		"shelter":
			for i in 5:
				var puddle := tapered(Vector3(0.5+i*0.64,-0.14,4.35+0.23*sin(i)),0.38,0.38,0.035,18,Color("#849ea9"))
				puddle.scale.z = 0.55
			Kit.place(self, Kit.Piece.PAVILION, Vector3(1.0,-0.18,0.45), Vector3.ONE*0.68)
		"apple":
			var trunk := Vector3(5.9,-0.18,0.3)
			var tree := orchard_tree(trunk.x, trunk.z, trunk.y, 1.15)
			if tree == null:
				return
			trunk.x = tree.position.x
			trunk.z = tree.position.z
			for i in 9:
				var angle := TAU*i/9
				tapered(trunk + Vector3(cos(angle)*0.5, 1.19+0.12*sin(2*angle), sin(angle)*0.5), 0.065,0.05,0.11,7,Color("#b25442"))
		"sluice":
			for z in [0.2,0.65]:
				block(Vector3(4.05,-0.37,z),Vector3(0.69,0.29,0.09),SHADE)
				for x in [3.69,4.41]:
					block(Vector3(x,-0.31,z),Vector3(0.13,0.62,0.15),STONE)
		"arch":
			for x in [6.45,7.55]:
				var post := Vector3(x,1,0)
				block(post+Vector3.UP*0.59,Vector3(0.16,1.18,0.19),STONE)
				var leaf := Kit.place(self,Kit.Piece.GARDEN_GATE,post,Vector3(0.8,1,0.88))
				leaf.rotation.y = 0.23 if x < 7 else -0.23
		"window":
			var pos := Vector3(7, 1, 0)
			Kit.place(self, Kit.Piece.STONE_ARCH,pos + Vector3.UP*1.35,Vector3.ONE*0.75)
		"fern":
			for i in 18:
				var angle := float(i)*0.55
				var radius := 0.12 + i*0.063
				var at := Vector3(2.1+cos(angle)*radius,-0.07,2.95+sin(angle)*radius)
				if board.tiles.has(Vector2i(roundi(at.x), roundi(at.z))):
					continue
				var fern := MeshInstance3D.new()
				fern.mesh = preload("res://art/models/eden_fern.obj")
				add_child(fern)
				fern.position = at
				fern.rotation.y = angle
				fern.scale = Vector3.ONE*(0.68+0.035*i)
