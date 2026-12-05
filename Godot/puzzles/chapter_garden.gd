extends "res://puzzles/spring_garden.gd"

const Spring := preload("res://puzzles/spring_garden.gd")

func landscape(board, entry: Dictionary, chapter: int, index: int) -> void:
	var depth: int = entry.rows.size()
	var palette := ["#95ad45","#849e54","#659967","#77995b"] if chapter == 1 else ["#689988","#719a96","#8198a1","#779b79"]
	var green := Color(palette[index % palette.size()])
	meadow_blade_material = ShaderMaterial.new()
	meadow_blade_material.shader = preload("res://puzzles/spring_meadow.gdshader")
	meadow_blade_material.set_shader_parameter("green",green)
	meadow_blade_material.set_shader_parameter("low",green.darkened(0.34))
	meadow_blade_material.set_shader_parameter("gold",green.lerp(Color("#edd98a"),0.42))
	song_garden = "orbit"
	# Keep the cliff planting in the local coordinates of the authored ravine.
	var ravine := Spring.new()
	add_child(ravine)
	ravine.meadow_blade_material = meadow_blade_material
	ravine.song_garden = "orbit"
	var stretch := (depth + 2.0)/6.8
	ravine.scale = Vector3(2.0,1.0,stretch)
	ravine.position.z = (depth-1)*0.5 - 2.0*stretch
	# The meadow and pits are owned by this garden. Exclude their complete
	# footprint in the ravine's local space before sampling its ledges.
	var corner := ravine.transform.affine_inverse() * Vector3(-1.5,0,-1.5)
	ravine.banks.append(Rect2(corner.x,corner.z,15.0/ravine.scale.x,(depth+2.0)/stretch))
	ravine.build_back_mountains(board)
	if board.tiles.has(board.rotor):
		clear_grass(Vector3(board.rotor.x,0,board.rotor.y),Vector2(1.68,1.68))
	# Cut the banks around the stream and the actual moving/fillable pits.
	for z in range(-1,depth+1):
		for side in [0,1]:
			var left := -1.5 if side == 0 else 6.74
			var right := 5.26 if side == 0 else 13.5
			for x in range(-1,14):
				if board.tiles.get(Vector2i(x,z)) in ["H","D","U"] and x+0.5 > left and x-0.5 < right:
					bank_strip(board,left,x-0.5,z)
					left = x+0.5
			bank_strip(board,left,right,z)
	song_garden = "grove" if index % 3 == 1 else ""
	for side in [-1,13]:
		orchard_tree(side,(index+side+2)%depth,-0.18,0.83)
		var at := Vector3(side,-0.18,depth if side < 0 else -1)
		clear_grass(at,Vector2(0.48,0.48))
		if chapter == 2:
			Kit.place(self,Kit.Piece.STONE_COLUMN,at,Vector3(0.54,0.76,0.54))
		else:
			Kit.place(self,Kit.Piece.MEADOW_ROCK,at,Vector3.ONE*0.7)
	plant_banks(board,417+index*631+chapter,6.0,Color("#ffebbc") if chapter == 1 else Color("#e5dcff"))

func bank_strip(board,left: float,right: float,z: int) -> void:
	if right <= left:
		return
	var x := (left+right)*0.5
	block(Vector3(x,-0.64,z),Vector3(right-left,0.76,1.0),STONE)
	meadow_cap(board,Vector3(x,-0.22,z),Vector3(right-left,0.08,1.0))
