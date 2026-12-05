extends RefCounted

const Campaign := preload("res://puzzles/campaign.gd")
const DIRECTIONS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

var tiles: Dictionary
var heights: Dictionary
var links: Dictionary
var ball := Vector2i(-100, -100)
var rotor := Vector2i(-100, -100)
var circuits := 0

func shutter_closed(marker: String) -> bool:
	if marker not in ["3","4","5","6"]:
		return false
	var bit := 1 if marker in ["3","4"] else 2
	return bool(circuits & bit) != (marker in ["3","5"])

var aligned := false
var diverted := false
var start: Vector2i
var exit: Vector2i
var initial_box: Vector2i
var has_box := false
var has_bridge_gap := false

func _init(level: Dictionary) -> void:
	var anchors := {}
	var sources := {}
	var rows: Array = level.rows
	var raised: bool = "2" in "".join(rows)
	for y in range(rows.size()):
		var row: String = rows[y]
		for x in range(row.length()):
			var marker := row[x]
			if marker == " ":
				continue
			var cell := Vector2i(x, y)
			tiles[cell] = marker
			heights[cell] = Campaign.height_for(marker, raised)
			if not level.get("upper", []).is_empty() and level.upper[y][x] == "1":
				heights[cell] = 1.6
			match marker:
				"O": ball = cell
				"T": rotor = cell
				"H": has_bridge_gap = true
				"S": start = cell
				"E": exit = cell
				"B":
					initial_box = cell
					has_box = true
				"F", "P": sources[marker] = cell
				"a", "b": anchors[marker] = cell
	for marker in sources:
		var anchor := "a" if marker == "F" else "b"
		assert(anchors.has(anchor), "Transport tile requires a landing anchor")
		links[sources[marker]] = anchors[anchor]
		if marker == "P":
			links[anchors[anchor]] = sources[marker]

func turn_island() -> void:
	var old_axis := Vector2i.RIGHT if aligned else Vector2i.DOWN
	var new_axis := Vector2i.DOWN if aligned else Vector2i.RIGHT
	for sign_value: int in [-1, 1]:
		var old_cell := rotor + old_axis * sign_value
		var new_cell := rotor + new_axis * sign_value
		tiles.erase(old_cell)
		heights.erase(old_cell)
		tiles[new_cell] = "t"
		heights[new_cell] = heights[rotor]
	aligned = not aligned

# State is player, box (if present), and the held K switch.
func initial_state() -> Array:
	return [start, initial_box, false]

func gate_open(state: Array) -> bool:
	if state.size() > 3:
		for other_player: Vector2i in state[3]:
			if tiles.get(other_player) == "K":
				return true
	return tiles.get(ball) == "Q" or state[2] or (has_box and tiles.get(state[1]) == "K")

func step(state: Array, direction: Vector2i) -> Array:
	var from: Vector2i = state[0]
	var to := from + direction
	if direction not in DIRECTIONS or not can_walk(from, to, state):
		return state
	var box: Vector2i = state[1]
	if has_box and to == box and tiles[to] != "H":
		var destination := box + direction
		if destination == ball or tiles.get(destination) not in [".", "B", "K", "S", "H"] or heights[destination] != heights[box]:
			return state
		if state.size() > 3 and destination in state[3]:
			return state
		box = destination
	var landing: Vector2i = links.get(to, to)
	if has_box and landing == box and tiles[landing] != "H":
		return state
	var other_players: Array = state[3] if state.size() > 3 else []
	if to == ball and tiles[to] != "Q":
		var stop := ball
		while tiles.get(stop + direction) in [".", "O", "Q", "S"] and heights[stop + direction] == heights[to]:
			if stop + direction in other_players or (has_box and stop + direction == box):
				break
			stop += direction
			if tiles[stop] == "Q":
				break
		if stop == ball:
			return state
		ball = stop
	if tiles[to] in ["A","V"]:
		var bit := 1 if tiles[to] == "A" else 2
		circuits ^= bit
		for other in other_players:
			if shutter_closed(tiles[other]):
				circuits ^= bit
				return state
	if tiles[to] == "L":
		for other in other_players:
			if tiles.get(other) in ["T", "t"]:
				return state
		turn_island()
	if tiles[to] == "C":
		diverted = true
	if tiles[to] == "U":
		if to in other_players:
			return state
		heights[to] = 1.6 if heights[from] == 0.0 else 0.0
	return [landing, box, tiles.get(landing) == "K", other_players]

func pull_plank(state: Array, direction: Vector2i) -> Array:
	var player: Vector2i = state[0]
	var plank: Vector2i = state[1]
	var retreat := player + direction
	if not has_bridge_gap or direction not in DIRECTIONS or player - plank != direction:
		return state
	if tiles[plank] == "H" or heights[player] != heights[plank] or not can_walk(player, retreat, state):
		return state
	var others: Array = state[3] if state.size() > 3 else []
	if tiles[player] not in [".","S","B","K"] or tiles[retreat] not in [".","S","B","K","E"] or retreat == ball:
		return state
	if player in others or retreat in others or heights[retreat] != heights[player]:
		return state
	return [retreat, player, tiles[retreat] == "K", others]

func can_walk(from: Vector2i, to: Vector2i, state: Array) -> bool:
	if shutter_closed(tiles.get(to, "")):
		return false
	if tiles.get(to) == "U":
		return true
	if tiles.get(to) in ["R", "D"] and not diverted:
		return false
	if tiles.get(to) == "H":
		return has_box and state[1] == to and absf(heights[from] - heights[to]) <= 0.5
	return tiles.has(to) and absf(heights[from] - heights[to]) <= 0.5 and (tiles[to] != "G" or gate_open(state))
