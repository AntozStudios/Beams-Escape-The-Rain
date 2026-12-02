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
	var raised := "2" in "".join(rows)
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

# State is player, box (if present), and latched button.
func initial_state() -> Array:
	return [start, initial_box, false]

func gate_open(state: Array) -> bool:
	return state[2] or (has_box and tiles.get(state[1]) == "T")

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
	return [landing, box, state[2] or tiles[to] == "K"]

func can_walk(from: Vector2i, to: Vector2i, state: Array) -> bool:
	return tiles.has(to) and absf(heights[from] - heights[to]) <= 0.5 and (tiles[to] != "G" or gate_open(state))
