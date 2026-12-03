extends RefCounted

const Campaign := preload("res://puzzles/campaign.gd")
const DIRECTIONS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

var tiles: Dictionary
var heights: Dictionary
var links: Dictionary
var start: Vector2i
var exit: Vector2i
var initial_box: Vector2i
var has_box := false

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
			match marker:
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

# State is player, box (if present), and the held K switch.
func initial_state() -> Array:
	return [start, initial_box, false]

func gate_open(state: Array) -> bool:
	if state.size() > 3:
		for other_player: Vector2i in state[3]:
			if tiles.get(other_player) in ["K", "G"]:
				return true
	return state[2] or tiles.get(state[0]) == "G" or (has_box and tiles.get(state[1]) == "T")

func step(state: Array, direction: Vector2i) -> Array:
	var from: Vector2i = state[0]
	var to := from + direction
	if not can_walk(from, to, state):
		return state
	var box: Vector2i = state[1]
	if has_box and to == box:
		var destination := box + direction
		if tiles.get(destination) not in [".", "B", "T", "S"] or heights[destination] != heights[box]:
			return state
		box = destination
	var landing: Vector2i = links.get(to, to)
	if has_box and landing == box:
		return state
	var other_players: Array = state[3] if state.size() > 3 else []
	return [landing, box, tiles.get(landing) == "K", other_players]

func can_walk(from: Vector2i, to: Vector2i, state: Array) -> bool:
	return tiles.has(to) and absf(heights[from] - heights[to]) <= 0.5 and (tiles[to] != "G" or gate_open(state))

func needs_direct_step(cell: Vector2i, state: Array) -> bool:
	return (has_box and cell == state[1]) or tiles.get(cell) in ["K", "P", "F", "E", "X"]

func find_path(state: Array, target: Vector2i) -> Array:
	var origin: Vector2i = state[0]
	if origin == target or not tiles.has(target):
		return []
	var direction := target - origin
	if direction in DIRECTIONS:
		return [direction] if step(state, direction) != state else []
	if needs_direct_step(target, state):
		return []

	# Search only the floor the player can cross in the current puzzle state.
	var paths := AStar2D.new()
	var ids := {}
	for cell: Vector2i in tiles:
		if cell != origin and (needs_direct_step(cell, state) or (tiles[cell] == "G" and not gate_open(state))):
			continue
		var id := paths.get_available_point_id()
		ids[cell] = id
		paths.add_point(id, Vector2(cell))
	if not ids.has(target):
		return []
	for cell: Vector2i in ids:
		for offset: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			var neighbor := cell + offset
			if ids.has(neighbor) and absf(heights[cell] - heights[neighbor]) <= 0.5:
				paths.connect_points(ids[cell], ids[neighbor])
	var route: Array = []
	var previous := origin
	for point in paths.get_point_path(ids[origin], ids[target]):
		var cell := Vector2i(point)
		if cell != previous:
			route.append(cell - previous)
		previous = cell
	return route
