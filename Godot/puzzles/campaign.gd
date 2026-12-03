extends RefCounted

# Add level entries within either world to extend the level picker and sequence.
# S start, E exit, X note, . floor, space gap, + step, 2 raised floor.
# B crate, K pressure switch, G gate, F fan, P teleporter.
const WORLDS := [
	{"name": "Eden", "stone": "#95ad80", "sky": "#a8c2ad", "accent": "#fff0a6", "levels": [
		{"name": "Der erste Garten", "garden": true, "sky": "#f2cbb1", "sky_top": "#e9a29e", "sky_horizon": "#f2cbb1", "sky_bottom": "#786987", "rows": [" X", " .....", " S   ..E", " .....", " "], "note": "Unter dem Baum war Platz für zwei. Heute ist nur eine Spur im Moos."},
		{"name": "Der Gartenschlüssel", "garden": true, "sky": "#d8c4dd", "sky_top": "#a9b9e2", "sky_horizon": "#e8c5d8", "sky_bottom": "#667f9d", "rows": ["S..KG..E", ". ..    ", ". ..    ", "...     "], "note": "Die Inschrift am Tor ist älter als die Mauer."},
		{"name": "Die Zwillingsstiegen", "garden": true, "sky_top": "#a7cbb8", "sky_horizon": "#f0d7a9", "sky_bottom": "#647e79", "rows": ["....", ".BK. .+2", "S...G. E", "...  .+2"], "note": ""},
		{"name": "Die beiden Ufer", "garden": true, "sky_top": "#cdac84", "sky_horizon": "#f4d8ac", "sky_bottom": "#857184", "rows": ["     .+2", " K.. ..E", " ...G.BK", " S.. ..."], "note": ""},
		{"name": "Das Abendlicht", "garden": true, "dusk": true, "lantern": true, "sky_top": "#342f52", "sky_horizon": "#806477", "sky_bottom": "#20273d", "rows": [" ..K   E", " .B.   2", " ...G.+2", " S.."], "note": ""},
	]},
]

# a/b are landing anchors for F/P. A row containing 2 uses raised anchors.
static func height_for(marker: String, raised: bool) -> float:
	if marker == "+":
		return 0.5
	if raised and marker in ["2", "a", "b", "E"]:
		return 1.0
	return 0.0
