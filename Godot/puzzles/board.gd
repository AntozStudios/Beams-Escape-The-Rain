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
			match marker:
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

# State is player, box (if present), and the held K switch.
func initial_state() -> Array:
	return [start, initial_box, false]

func gate_open(state: Array) -> bool:
	if state.size() > 3:
		for other_player: Vector2i in state[3]:
			if tiles.get(other_player) == "K":
				return true
	return state[2] or (has_box and tiles.get(state[1]) == "K")

func step(state: Array, direction: Vector2i) -> Array:
	var from: Vector2i = state[0]
	var to := from + direction
	if direction not in DIRECTIONS or not can_walk(from, to, state):
		return state
	var box: Vector2i = state[1]
	if has_box and to == box and tiles[to] != "H":
		var destination := box + direction
		if tiles.get(destination) not in [".", "B", "K", "S", "H"] or heights[destination] != heights[box]:
			return state
		if state.size() > 3 and destination in state[3]:
			return state
		box = destination
	var landing: Vector2i = links.get(to, to)
	if has_box and landing == box and tiles[landing] != "H":
		return state
	var other_players: Array = state[3] if state.size() > 3 else []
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
	if player in others or retreat in others or heights[retreat] != heights[player]:
		return state
	return [retreat, player, tiles[retreat] == "K", others]

func can_walk(from: Vector2i, to: Vector2i, state: Array) -> bool:
	if tiles.get(to) == "H":
		return has_box and state[1] == to and absf(heights[from] - heights[to]) <= 0.5
	return tiles.has(to) and absf(heights[from] - heights[to]) <= 0.5 and (tiles[to] != "G" or gate_open(state))
