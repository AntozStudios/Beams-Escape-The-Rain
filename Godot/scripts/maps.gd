extends RefCounted

enum { CLASSIC, EARTH }
const RAIN_RED := Color("#c64052")
const NAMES := ["Classic", "Erde"]
const MAX_LEVELS := 0
const INITIAL_UNLOCKED_LEVELS := 0
const COLORS := [Color("#e9bd83"), Color("#76c5c0"), Color("#94be98")]

# Each row is one terrace. Adjacent centres differ by at most one tile,
# leaving a shared crossing between their three-tile-wide platforms.
const PALLET_START := Vector2i(0,1)
const PALLET_STOP := Vector2i(0,2)
var has_pallet := false
var lift_row := -1
var centers := PackedInt32Array()
var heights := PackedInt32Array()
var surfaces := PackedInt32Array()

func generate(_world: int, _number: int) -> bool:
	# The former 30-stage procedural campaign was removed. Levels will be added
	# as authored data instead of being synthesized from a formula.
	centers.clear()
	heights.clear()
	surfaces.clear()
	lift_row = -1
	has_pallet = false
	return false

func contains(cell: Vector2i) -> bool:
	if cell.y == lift_row:
		return cell.x == centers[lift_row]
	return cell.y >= 0 and cell.y < centers.size() and absi(cell.x-centers[cell.y]) <= 1

func center_at(row: int) -> Vector2i:
	return Vector2i(centers[row],row)
