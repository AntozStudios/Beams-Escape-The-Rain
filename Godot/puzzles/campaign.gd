extends RefCounted

# Add level entries within either world to extend the level picker and sequence.
# S start, E exit, X note, . floor, space gap, + step, 2 raised floor.
# H bridge gap, B crate, K pressure switch, G gate, F fan, P teleporter.
const WORLDS := [
	{"name": "Eden", "stone": "#95ad80", "sky": "#a8c2ad", "accent": "#fff0a6", "levels": [
		{"name": "Der erste Garten", "song": "Harmony in Space", "landmark": "orbit", "garden": true, "sky": "#f2cbb1", "sky_top": "#e9a29e", "sky_horizon": "#f2cbb1", "sky_bottom": "#786987", "rows": [" X", " .....", " S   ..E", " .....", " "], "note": "Unter dem Baum war Platz für zwei. Heute ist nur eine Spur im Moos."},
		{"name": "Der Gartenschlüssel", "song": "Harmony - Morgentau", "landmark": "dew", "garden": true, "sky": "#d8c4dd", "sky_top": "#a9b9e2", "sky_horizon": "#e8c5d8", "sky_bottom": "#667f9d", "rows": ["S..KG..E", ". ..    ", ". ..    ", "...     "], "note": "Die Inschrift am Tor ist älter als die Mauer."},
		{"name": "Die Zwillingsstiegen", "song": "Moospfade", "landmark": "moss", "garden": true, "sky_top": "#a7cbb8", "sky_horizon": "#f0d7a9", "sky_bottom": "#647e79", "rows": ["....", ".BK. .+2", "S...G. E", "...  .+2"], "note": ""},
		{"name": "Die beiden Ufer", "song": "Ruf vom anderen Ufer", "landmark": "call", "garden": true, "sky_top": "#cdac84", "sky_horizon": "#f4d8ac", "sky_bottom": "#857184", "rows": ["     .+2", " K.. ..E", " ...G.BK", " S.. ..."], "note": ""},
		{"name": "Das Abendlicht", "song": "Harmony - Abendlicht", "landmark": "sunset", "garden": true, "dusk": true, "lantern": true, "sky_top": "#342f52", "sky_horizon": "#806477", "sky_bottom": "#20273d", "rows": [" ..K   E", " .B.   2", " ...G.+2", " S.."], "note": ""},
		{"name": "Der Rückweg", "song": "Der schlafende Hain", "landmark": "sleep", "garden": true, "dusk": true, "lantern": true, "sky_top": "#203f50", "sky_horizon": "#668887", "sky_bottom": "#253749", "rows": [" E.....", "      .", " K..  ..", " S..G..K"], "note": ""},
		{"name": "Der fehlende Steg", "song": "Harmony - Am Bach", "landmark": "brook", "garden": true, "lantern": true, "dusk": true, "sky_top": "#474368", "sky_horizon": "#a18791", "sky_bottom": "#323e59", "rows": [" S.. K+E", " .B. G", " ...H.", " K"], "note": ""},
		{"name": "Unter den Birken", "song": "Unter den Birken", "garden": true, "landmark": "grove", "sky_top": "#b9d8b8", "sky_horizon": "#f0dfb9", "sky_bottom": "#798e83", "rows": [" S..   E", " .K.   2", " ...G.+2", "     K."], "note": ""},
		{"name": "Wo das Wasser ruht", "song": "Wo das Wasser ruht", "garden": true, "landmark": "pool", "sky_top": "#82c7bc", "sky_horizon": "#d6e9cf", "sky_bottom": "#648c90", "rows": ["     .+E", "  .. ..", " S.BH..", " ..."], "note": ""},
		{"name": "Sieben Kiesel", "song": "Sieben Kiesel", "garden": true, "landmark": "stones", "sky_top": "#a9becd", "sky_horizon": "#efdbc3", "sky_bottom": "#82829a", "rows": [" S.... E", "     . .", "     ..."], "note": ""},
		{"name": "Hinter dem Regen", "song": "Hinter dem Regen", "garden": true, "landmark": "shelter", "sky_top": "#859cad", "sky_horizon": "#eccdb8", "sky_bottom": "#655e79", "rows": ["  E....", "      .", " S.K  ..", " ...G..K"], "note": ""},
		{"name": "Der alte Apfelbaum", "song": "Der alte Apfelbaum", "garden": true, "landmark": "apple", "sky_top": "#dca98b", "sky_horizon": "#f3deb1", "sky_bottom": "#87936c", "rows": [" ...   E", " .B.   2", " S.KG.+2", " ..."], "note": ""},
		{"name": "Kleine Schleuse", "song": "Kleine Schleuse", "garden": true, "landmark": "sluice", "sky_top": "#89b6ab", "sky_horizon": "#dde1ae", "sky_bottom": "#697e81", "rows": [" K.. K+E", " ... G", " .B.H.", " S.."], "note": ""},
		{"name": "Wolkenfenster", "song": "Wolkenfenster", "garden": true, "landmark": "window", "sky_top": "#aebcde", "sky_horizon": "#f4e7df", "sky_bottom": "#898bb4", "rows": ["     .+E", " S.BH.", " ...", "  .."], "note": ""},
		{"name": "Die Farnspirale", "song": "Die Farnspirale", "garden": true, "landmark": "fern", "sky_top": "#81b498", "sky_horizon": "#d6ddb2", "sky_bottom": "#617c74", "rows": [" S......", "       .", "  E... .", "     . .", "     ..."], "note": ""},
		{"name": "Sterne im Brunnen", "song": "Sterne im Brunnen", "garden": true, "landmark": "well", "sky_top": "#232e55", "sky_horizon": "#786d90", "sky_bottom": "#243e53", "rows": ["  ..   E", "  .K   2", " S..G.+2", "     K."], "note": "", "dusk": true, "lantern": true, "moon": true},
		{"name": "Das offene Tor", "song": "Das offene Tor", "garden": true, "landmark": "arch", "sky_top": "#4b5369", "sky_horizon": "#c9a892", "sky_bottom": "#54576d", "rows": [" S..   E", " .B.   2", " ...HG+2", " K   K"], "note": "", "dusk": true, "lantern": true},
		{"name": "Der Wind trägt", "song": "Wolkenfenster", "landmark": "window", "garden": true, "rows": ["     a22", "       2", " S.F   E"], "sky_top": "#91b9d1", "sky_horizon": "#ede8d1", "sky_bottom": "#738aa0", "note": ""},
		{"name": "Der Spiegelpfad", "song": "Sterne im Brunnen", "landmark": "well", "garden": true, "rows": ["      E", "      G", " S.P bBK", "     ..."], "sky_top": "#35375c", "sky_horizon": "#877ba5", "sky_bottom": "#38445f", "note": "", "dusk": true, "lantern": true},
		{"name": "Zwischen Wind und Sternen", "song": "Harmony in Space", "landmark": "sleep", "garden": true, "rows": [" K    aP", " ...GF", " S.", "     b.K", "       E"], "sky_top": "#42446e", "sky_horizon": "#ae97a6", "sky_bottom": "#30475b", "note": "", "dusk": true, "lantern": true},
	]},
]

# a/b are landing anchors for F/P. A row containing 2 uses raised anchors.
static func height_for(marker: String, raised: bool) -> float:
	if marker == "+":
		return 0.5
	if raised and marker in ["2", "a", "b", "E"]:
		return 1.0
	return 0.0
