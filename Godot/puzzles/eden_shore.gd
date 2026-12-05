extends "res://puzzles/spring_garden.gd"

# Each row runs west to east, starting one cell beyond the puzzle.
# m is meadow, ^ a high ledge and ~ a pool. Spaces are open air.
const SHORES := {
 "dew": [
  "   mmmm   ",
  "  mm~~mm  ",
  " mm~~~mmm ",
  " mmm~mmmmm",
  "  mmmmmm  ",
  "   mmmm   ",
  "    mm    "
 ],
 "moss": [
  " ^^    ^  ",
  "m^^m  ^^^ ",
  "mmmm mmmm ",
  " mmmm mmm ",
  " mmmm  mm ",
  "  mm    m ",
  "          "
 ],
 "call": [
  " mm    mm ",
  "mmmm  mmmm",
  "mmmm~~mmmm",
  " mmm~~mmm ",
  " mmm~~mmmm",
  " mmm~~mmmm",
  "  mm   mm "
 ],
 "sunset": [
  "     mmmm ",
  "    mmmmmm",
  "   mmmmmmm",
  " mmmmmmmm ",
  "mmmmmmm   ",
  " mmmm     ",
  "  mm      "
 ],
 "sleep": [
  "  mmmmmm  ",
  " mmmmmmmm ",
  "mmmm   mmm",
  "mmm     mm",
  " mmm   mmm",
  "  mmmmmmm ",
  "   mmmmm  "
 ],
 "grove": [
  "mmmmmm    ",
  "mmmmmmm   ",
  " mmmmmmmm ",
  "  mmmmmmmm",
  "    mmmmmm",
  "      mmm ",
  "          "
 ],
 "pool": [
  "    mmmm  ",
  "  mmm~~mm ",
  " mmm~~~~mm",
  "mmmm~~~~mm",
  " mmm~~~~mm",
  " mmmmmmmmm",
  "  mmmmmm  "
 ],
 "stones": [
  "  m    m  ",
  " mmm  mmm ",
  "   mm  mm ",
  "mm   mm   ",
  " mmm  mmm ",
  " mmmm    m",
  "  mm      "
 ],
 "shelter": [
  " mmmm  ^^ ",
  " mmmm ^^^^",
  "  mmmmm^^ ",
  "   mmmmmm ",
  "  mmmmmmm ",
  " mmmmmmm  ",
  " mmm      "
 ],
 "apple": [
  "    mmm   ",
  "  mmmmmmm ",
  " mmmmmmmmm",
  "mmmmmmmmmm",
  "mmmmmmmmm ",
  "  mmmmmm  ",
  "   mmm    "
 ],
 "window": [
  "      ^^^ ",
  "     m^^^ ",
  " mm    mm ",
  " mmm    m ",
  " mmm      ",
  "  m       ",
  "          "
 ],
 "fern": [
  "  mmmmm   ",
  " mmmmmmmm ",
  " mm    mm ",
  " mm mmmmm ",
  " mm mmm   ",
  " mmmmmm   ",
  "  mmm     "
 ],
 "well": [
  "       mm ",
  "      mmmm",
  "   mmmmmm ",
  "  mmmmm   ",
  " mmmmm    ",
  "mmmmmm    ",
  " mmmm     "
 ],
 "arch": [
  " ^^   ^^  ",
  "m^^m  ^^^ ",
  "mmmm  mmm ",
  " mmm  mmm ",
  "  mmmmmmm ",
  "   mmmmmm ",
  "     mmm  "
 ],
 "wind": [
  "     ^^^^ ",
  "     m^^^ ",
  " mm   mmm ",
  " mmm   mm ",
  "  mm    m ",
  "     mmmm ",
  "      mmm "
 ],
 "mirror": [
  "  mm  mm  ",
  " mmmm mmm ",
  "mm~~m m~~m",
  "mm~~m m~~m",
  " mmmm mmm ",
  "  mmmmmmm ",
  "   mmmmm  "
 ],
 "stars": [
  " mm    ^^ ",
  " mmm   ^^ ",
  "   mm   m ",
  " m        ",
  " mmm   mm ",
  " mmmmm mm ",
  "   mm     "
 ]
}
var ground := {}
var pools := {}
var profile_seed := 0

func wet(cell: Vector2i) -> bool:
	return pools.has(cell)

func ground_height(at: Vector2) -> float:
	return ground.get(Vector2i(at.round()), -0.18)

func build_shore(board) -> void:
	var rows: Array = SHORES[song_garden]
	profile_seed = song_garden.hash()
	for z in rows.size():
		for x in rows[z].length():
			var cell := Vector2i(x-1,z-1)
			match rows[z][x]:
				"m": ground[cell] = -0.18
				"^": ground[cell] = 0.60
				"~": pools[cell] = true
	# Give the landmarks a continuous shelf, including the soil beneath their edges.
	match song_garden:
		"pool": support_shelf(Vector2(1.6,3.85),Vector2(1.78,0.95))
		"mirror":
			for x in [2.4,5.7]:
				support_shelf(Vector2(x,4.36),Vector2(0.8,0.8))
		"well": support_shelf(Vector2(1.0,4.15),Vector2(1.15,0.95))
		"stones": support_shelf(Vector2(1.65,3.82),Vector2(2.0,0.8))
		"shelter":
			support_shelf(Vector2(1.0,0.45),Vector2(0.95,0.8))
			support_shelf(Vector2(1.78,4.35),Vector2(1.8,0.62))
		"call":
			for x in [2.95,5.08]:
				support_shelf(Vector2(x,4.2),Vector2(0.25,0.3))
		"wind": support_shelf(Vector2(6.1,3.93),Vector2(1.25,0.83))
		"stars": support_shelf(Vector2(1.42,4.3),Vector2(1.73,0.82))
	for cell: Vector2i in board.tiles:
		if board.tiles[cell] in ["H","~"]:
			ground.erase(cell)
			pools[cell] = true
		elif not wet(cell):
			ground[cell] = -0.18

	# Shared corners keep adjacent pieces watertight. Vary only the outer
	# cliff faces: the top stays on the same grid as grass and puzzle tiles.
	var depth := -1.65
	match song_garden:
		"dew","pool","apple","mirror": depth = -0.97
		"wind","window","stars": depth = -3.25
		"moss","arch","stones": depth = -2.35
	var cliff := SurfaceTool.new()
	cliff.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell: Vector2i in ground:
		var y: float = ground[cell]
		var at := Vector3(cell.x,y-0.04,cell.y)
		meadow_cap(board,at,Vector3(1,0.08,1))
		for direction: Vector2i in board.DIRECTIONS:
			var neighbour := cell+direction
			var lower: float = ground.get(neighbour,depth)
			if lower >= y: continue
			var outward := Vector2(direction)
			var tangent := Vector2(-direction.y,direction.x)
			var a := Vector2(cell)+outward*0.5-tangent*0.5
			var b := a+tangent
			var top_a := Vector3(a.x,y-0.07,a.y)
			var top_b := Vector3(b.x,y-0.07,b.y)
			var mid_a := cliff_corner(a,lower,y)
			var mid_b := cliff_corner(b,lower,y)
			var toe := 0.25 if not ground.has(neighbour) else 0.0
			var bottom_a := Vector3(a.x,lower + toe*rand_corner(a),a.y)
			var bottom_b := Vector3(b.x,lower + toe*rand_corner(b),b.y)
			var tint := Color("#887968").lerp(Color("#606570"),rand_corner(a)*0.55)
			if song_garden in ["window","stars","mirror"]: tint = tint.lerp(Color("#555473"),0.38)
			face(cliff,[top_a,top_b,mid_b,top_a,mid_b,mid_a],tint)
			face(cliff,[mid_a,mid_b,bottom_a,bottom_a,mid_b,bottom_b],tint.darkened(0.23))
	cliff.generate_normals()
	var walls := MeshInstance3D.new()
	walls.mesh = cliff.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	walls.material_override = mat
	add_child(walls)
	for cell: Vector2i in pools:
		block(Vector3(cell.x,-0.46,cell.y),Vector3(1.0,0.20,1.0),Color("#60859a"))
		block(Vector3(cell.x,-1.13,cell.y),Vector3(1.0,1.15,1.0),Color("#685f5b"))

func support_shelf(center: Vector2, radii: Vector2) -> void:
	for x in range(roundi(center.x-radii.x),roundi(center.x+radii.x)+1):
		for z in range(roundi(center.y-radii.y),roundi(center.y+radii.y)+1):
			var cell := Vector2i(x,z)
			ground[cell] = -0.18
			pools.erase(cell)

func rand_corner(at: Vector2) -> float:
	return float(posmod(hash(Vector3i(roundi(at.x*2),profile_seed,roundi(at.y*2))),1000))/999.0

func cliff_corner(at: Vector2, lower: float, top: float) -> Vector3:
	var t := rand_corner(at)
	return Vector3(at.x+(t-0.5)*0.24,lerpf(lower,top,0.48+t*0.22),at.y+(rand_corner(at+Vector2.ONE)-0.5)*0.24)

func face(surface: SurfaceTool, vertices: Array, tint: Color) -> void:
	vertices.reverse() # Godot treats clockwise triangles as front-facing.
	for vertex: Vector3 in vertices:
		surface.set_color(tint)
		surface.add_vertex(vertex)
