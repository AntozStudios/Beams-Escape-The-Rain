extends RefCounted

enum { CLASSIC, EARTH }
const RAIN_RED := Color("#c64052")
const NAMES := ["Mechanik-Test"]
const MAX_LEVELS := 1
const INITIAL_UNLOCKED_LEVELS := 1
const COLORS := [Color("#e9bd83"), Color("#76c5c0"), Color("#94be98")]
const VentBlock := preload("res://scripts/vent.gd")
const TEST_LENGTH := 30
const TEST_CENTERS := [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]
const TEST_HEIGHTS := [0,0,0,0,1,1,1,1,2,2,1,1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]

# Each row is one terrace. Adjacent centres differ by at most one tile,
# leaving a shared crossing between their three-tile-wide platforms.
const PALLET_START := Vector2i(0,1)
const PALLET_STOP := Vector2i(0,2)
var has_pallet := false
var lift_row := -1
var centers := PackedInt32Array()
var heights := PackedInt32Array()
var surfaces := PackedInt32Array()
var fan_launches: Array[Dictionary] = []

func generate(_world: int, number: int) -> bool:
	centers.clear()
	heights.clear()
	surfaces.clear()
	fan_launches.clear()
	lift_row = -1
	has_pallet = false
	if number != 1:
		return false
	# One authored mechanics course. Each row and elevation is explicit so the
	# course stays stable while new blocks and interactions are prototyped.
	centers.append_array(TEST_CENTERS)
	heights.append_array(TEST_HEIGHTS)
	surfaces.resize(TEST_LENGTH)
	surfaces.fill(0)
	lift_row = 7
	has_pallet = true
	fan_launches = [
		{"cell":Vector2i(0,2),"target":Vector2i(0,4),"direction":VentBlock.Direction.UP,"normal":Vector3.UP},
		{"cell":Vector2i(0,9),"target":Vector2i(0,11),"direction":VentBlock.Direction.DOWN,"normal":Vector3.DOWN},
		{"cell":Vector2i(0,15),"target":Vector2i(1,15),"direction":VentBlock.Direction.RIGHT,"normal":Vector3.RIGHT},
		{"cell":Vector2i(0,21),"target":Vector2i(-1,21),"direction":VentBlock.Direction.LEFT,"normal":Vector3.LEFT},
	]
	return true

func contains(cell: Vector2i) -> bool:
	if cell.y == lift_row:
		return cell.x == centers[lift_row]
	return cell.y >= 0 and cell.y < centers.size() and absi(cell.x-centers[cell.y]) <= 1

func center_at(row: int) -> Vector2i:
	return Vector2i(centers[row],row)
