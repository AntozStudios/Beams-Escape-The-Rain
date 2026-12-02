extends RefCounted

# Add level entries within either world to extend the level picker and sequence.
# S start, E exit, X note, . floor, space gap, + step, 2 raised floor.
# B crate, T crate plate, K latching button, G gate, F fan, P teleporter.
const WORLDS := [
	{"name": "Eden", "stone": "#95ad80", "sky": "#a8c2ad", "accent": "#fff0a6", "levels": [
		{"name": "Der erste Garten", "garden": true, "rows": [" X", " .....", " S   ..E", " .....", " "], "note": "Unter dem Baum war Platz für zwei. Heute ist nur eine Spur im Moos."},
		{"name": "Der Gartenschlüssel", "garden": true, "rows": ["S..K.G.E", ". ....  ", ". ....  ", ".....   "], "note": "Die Inschrift am Tor ist älter als die Mauer."},
	]},
]

# a/b are landing anchors for F/P. A row containing 2 uses raised anchors.
static func height_for(marker: String, raised: bool) -> float:
	if marker == "+":
		return 0.5
	if raised and marker in ["2", "a", "b", "E"]:
		return 1.0
	return 0.0
