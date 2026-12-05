extends "res://puzzles/eden_shore.gd"

const MEADOW_WIND := preload("res://puzzles/spring_meadow.gdshader")

# Soil, blade tips and flowers carry the motif across both banks.
const PLANTING := {
	"wind": ["779460","d2d49a","f6efc8"], "mirror": ["425774","889cbd","dfdffa"],
	"stars": ["3b4862","899a95","fff2bd"],
	"dew": ["68937b","b4d9ac","e3f6ef"], "moss": ["405b42","81a454","dfd79c"],
	"call": ["6b794e","bad17c","ffd890"], "sunset": ["575742","c18b51","ffd681"],
	"sleep": ["233f44","567b69","a7aac3"], "brook": ["395f58","81aa88","c7dec6"],
	"grove": ["718a53","b7cd78","ece9bf"], "pool": ["487567","8cb9a2","e1eee0"],
	"stones": ["737866","b3b895","ece0c8"], "shelter": ["48695c","8ea88a","c7b9d1"],
	"apple": ["687041","c0ab60","f1bb9c"], "sluice": ["597959","a0b97c","efdba4"],
	"window": ["728982","b7c8b3","ece6fa"], "fern": ["325b43","70a26a","d6c68f"],
	"well": ["263c52","596e86","cfcae6"], "arch": ["595c4e","aa985d","f6d29b"]
}

# Only the brook and the sluice occupy the mountain watershed.
const VALLEYS := {
	"brook": [Vector3(0.12,0.42,0.85),Vector3(0.82,0.15,0.09),1.24,0.22],
	"sluice": [Vector3(0.35,0.09,0.72),Vector3(0.56,0.12,0.82),0.98,0.34],
}

func timber_crossing(cell: Vector2i) -> bool:
	return cell.x == 4 if VALLEYS.has(song_garden) else wet(cell)

func shape_valley(board) -> void:
	var profile: Array = VALLEYS[song_garden]
	var rock := preload("res://puzzles/spring_garden.gd").new()
	add_child(rock)
	rock.position.x = 1.05 # Align the authored riverbed with the bridge column.
	rock.meadow_blade_material = meadow_blade_material
	rock.song_garden = song_garden
	var band_depth := 6.35/3.0
	for band in 3:
		var z := -1.175 + (band+0.5)*band_depth
		for side in 2:
			var margin: float = profile[side][band]
			var left := -0.68-margin if side == 0 else 4.43
			var right := 3.67 if side == 0 else 7.93+margin
			var at := Vector3((left+right)*0.5,-0.55,z)
			block(at,Vector3(right-left,0.62,band_depth),STONE)
			meadow_cap(board,Vector3(at.x,-0.22,z),Vector3(right-left,0.08,band_depth))
			rock.banks.append(Rect2(left-rock.position.x,z-band_depth/2,right-left,band_depth))
	rock.build_back_mountains(board,true,profile[3])
	# Scale the ridge about the exact point where the high cascade joins the brook.
	rock.mountains.scale.y = profile[2]
	rock.mountains.position.y = -0.39*(1.0-rock.mountains.scale.y)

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
	if VALLEYS.has(song_garden):
		shape_valley(board)
	else:
		build_shore(board)
	# Every playable tile crossing the stream receives a real timber footbridge.
	for cell: Vector2i in board.tiles:
		if not timber_crossing(cell) or board.tiles[cell] in ["H","~"]:
			continue
		var at := Vector3(cell.x, board.heights[cell], cell.y)
		Kit.place_on_surface(self, Kit.Piece.TIMBER_BRIDGE, at, Vector3.ONE, Vector3(0, PI / 2, 0))
	# A carved arch frames the latched garden gate.
	if "G" in board.tiles.values():
		var gate: Vector2i = board.tiles.find_key("G")
		Kit.place(self, Kit.Piece.STONE_ARCH, Vector3(gate.x, 1.8 * 0.78, gate.y), Vector3(0.78, 0.78, 0.78), Vector3(0, PI / 2, 0))
	# The banks and planting reuse Eden 1's animated grass, flowers, and tree shaders.
	match song_garden:
		"dew","well","shelter","brook":
			orchard_tree(-0.2,3.8,-0.18,0.89)
		"moss","arch","call","sluice":
			orchard_tree(7.5,-1.0,-0.18,0.72)
		"apple":
			for site in [Vector2(-1,1),Vector2(-1,3),Vector2(3,-1)]:
				orchard_tree(site.x,site.y,-0.18,0.72)

	var horizon := preload("res://puzzles/eden_horizon.gd").new()
	add_child(horizon)
	horizon.build(self,song_garden)
	add_landmark(song_garden, board)
	plant_banks(board, song_garden.hash(), 4.0, Color(palette[2]))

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
					if kind == "dew" and not ground.has(Vector2i(roundi(root.x),roundi(root.z))): continue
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
			clear_grass(pond.position, Vector2(1.8, 0.94))
			var water := tapered(Vector3(1.6,-0.08,3.85),1.0,1.0,0.025,40,Color("#76b2ac"))
			water.scale = Vector3(1.56,1,0.75)
			for i in 5:
				tapered(Vector3(0.7+i*0.23,-0.052,3.68+0.15*sin(i)),0.105,0.105,0.017,11,LEAF)
		"well":
			var base := Vector3(1.0, -0.05, 4.15)
			shrine_footprint = Rect2(Vector2(base.x, base.z) - Vector2(1.08, 0.85), Vector2(2.16, 1.7))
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
				clear_grass(pos, Vector2.ONE * 0.34)
				var river_stone := StandardMaterial3D.new()
				river_stone.albedo_color = Color("#c5bca8").lerp(Color("#899a9e"),float(i%3)*0.33)
				river_stone.roughness = 0.58
				pebble.material_override = river_stone

		"shelter":
			for i in 5:
				var puddle := tapered(Vector3(0.5+i*0.64,-0.14,4.35+0.23*sin(i)),0.38,0.38,0.035,18,Color("#849ea9"))
				puddle.scale.z = 0.55
				clear_grass(puddle.position, Vector2(0.46, 0.29))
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
				if not ground.has(Vector2i(roundi(at.x), roundi(at.z))) or board.tiles.has(Vector2i(roundi(at.x), roundi(at.z))):
					continue
				var fern := MeshInstance3D.new()
				fern.mesh = preload("res://art/models/eden_fern.obj")
				add_child(fern)
				fern.position = at
				fern.rotation.y = angle
				fern.scale = Vector3.ONE*(0.68+0.035*i)
				clear_grass(at, Vector2.ONE * 0.38 * fern.scale.x)

		"wind":
			# Brass wind chimes on the upper bank mark the direction of the fan.
			for i in 3:
				var at := Vector3(5.1+i*0.94,-0.18,4.35-i*0.42)
				block(at+Vector3.UP*0.48,Vector3(0.09,0.96,0.09),SHADE)
				block(at+Vector3.UP*0.94,Vector3(0.60,0.07,0.09),TRIM)
				for bell in 3:
					var height := 0.20+0.08*bell
					tapered(at+Vector3((bell-1)*0.16,0.89-height*0.5,0),0.036,0.036,height,8,Color("#cba557"))
		"mirror":
			# Paired pools echo the two portal rings.
			for x in [2.4,5.7]:
				var at := Vector3(x,-0.15,4.36)
				tapered(at,0.70,0.65,0.12,24,SHADE)
				tapered(at+Vector3.UP*0.071,0.60,0.60,0.018,24,Color("#838eaf"))
				clear_grass(at,Vector2.ONE*0.73)
				orchard_tree(x,4.92,-0.18,0.62)
		"stars":
			# A broken arc of standing stones frames the night sky.
			for i in 5:
				var angle := PI*(0.14+i*0.18)
				var at := Vector3(1.42+1.35*cos(angle),-0.18,3.54+sin(angle))
				var height := 0.38+0.55*sin(angle)
				tapered(at+Vector3.UP*height/2,0.18,0.095,height,5,SHADE)
				tapered(at+Vector3.UP*(height+0.03),0.093,0.033,0.06,5,Color("#e2cd95"))
				clear_grass(at,Vector2.ONE*0.21)
