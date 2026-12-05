extends RefCounted

# Add level entries within either world to extend the level picker and sequence.
# S start, E exit, X note, . floor, space gap, + step, 2 raised floor.
# H bridge gap, B crate, K pressure switch, G gate, F fan, P teleporter.
const Chapters := preload("res://puzzles/chapters.gd")
const WORLDS := [
	{"name": "Eden", "stone": "#95ad80", "sky": "#a8c2ad", "accent": "#fff0a6", "levels": [
		{"name": "Der erste Garten", "song": "Harmony in Space", "vfx": "01_first_garden", "landmark": "orbit", "garden": true, "sky": "#f2cbb1", "sky_top": "#e9a29e", "sky_horizon": "#f2cbb1", "sky_bottom": "#786987", "rows": [".XH", ".B.", "..S", "...H...E"], "note": "Unter dem Baum war Platz für zwei. Heute ist nur eine Spur im Moos."},
		{"name": "Der Gartenschlüssel", "song": "Harmony - Morgentau", "vfx": "02_dew_birds_drips", "landmark": "dew", "garden": true, "sky": "#d8c4dd", "sky_top": "#a9b9e2", "sky_horizon": "#e8c5d8", "sky_bottom": "#667f9d", "rows": ["  K", "  .", "S...G..E", "     .K"], "note": "Die Inschrift am Tor ist älter als die Mauer."},
		{"name": "Die Zwillingsstiegen", "song": "Moospfade", "vfx": "03_moss_wind_leaves", "landmark": "moss", "garden": true, "sky_top": "#a7cbb8", "sky_horizon": "#f0d7a9", "sky_bottom": "#647e79", "rows": [" .+22+", " .  ..", " S..2B.+E", "     ."], "tunnels": [[3, 2, 5, 2]], "note": ""},
		{"name": "Die beiden Ufer", "song": "Ruf vom anderen Ufer", "vfx": "04_two_banks_birds_stream", "landmark": "call", "garden": true, "sky_top": "#cdac84", "sky_horizon": "#f4d8ac", "sky_bottom": "#857184", "rows": [" ..S.", " . B..", " K...H.GE", "       K"], "note": ""},
		{"name": "Das Abendlicht", "song": "Harmony - Abendlicht", "vfx": "05_evening_breeze_insects", "landmark": "sunset", "garden": true, "dusk": true, "lantern": true, "sky_top": "#342f52", "sky_horizon": "#806477", "sky_bottom": "#20273d", "rows": [" S~.  E", " . .  .", " ...~..", "    ..."], "note": ""},
		{"name": "Der Rückweg", "song": "Der schlafende Hain", "vfx": "06_night_grove_crickets_owl", "landmark": "sleep", "garden": true, "dusk": true, "lantern": true, "sky_top": "#203f50", "sky_horizon": "#668887", "sky_bottom": "#253749", "rows": ["     K", "     .", " S.~..GE", "       K"], "note": ""},
		{"name": "Der fehlende Steg", "song": "Harmony - Am Bach", "vfx": "07_broken_brook_night", "landmark": "brook", "garden": true, "lantern": true, "dusk": true, "sky_top": "#474368", "sky_horizon": "#a18791", "sky_bottom": "#323e59", "rows": ["  B", " ...H", " S...H.E", " .~."], "note": ""},
		{"name": "Unter den Birken", "song": "Unter den Birken", "vfx": "08_birch_leaves_woodpecker", "garden": true, "landmark": "grove", "sky_top": "#b9d8b8", "sky_horizon": "#f0dfb9", "sky_bottom": "#798e83", "rows": [" .+222+K", " .", " S..2.G+E", "      K"], "tunnels": [[3, 2, 5, 2]], "note": ""},
		{"name": "Wo das Wasser ruht", "song": "Wo das Wasser ruht", "vfx": "09_quiet_pond_insects", "garden": true, "landmark": "pool", "sky_top": "#82c7bc", "sky_horizon": "#d6e9cf", "sky_bottom": "#648c90", "rows": ["  ..B.K", "  . .", " S.~.G.E", "     K"], "note": ""},
		{"name": "Sieben Kiesel", "song": "Sieben Kiesel", "vfx": "10_pebble_rill", "garden": true, "landmark": "stones", "sky_top": "#a9becd", "sky_horizon": "#efdbc3", "sky_bottom": "#82829a", "rows": [" K..~.k", " .  . .", " S~..Gg.E", " .   ~.Kk", " ...."], "note": ""},
		{"name": "Hinter dem Regen", "song": "Hinter dem Regen", "vfx": "11_after_rain_drips", "garden": true, "landmark": "shelter", "sky_top": "#859cad", "sky_horizon": "#eccdb8", "sky_bottom": "#655e79", "rows": ["  ...K", "  . .", " S.B.G.E", "  ..."], "note": ""},
		{"name": "Der alte Apfelbaum", "song": "Der alte Apfelbaum", "vfx": "12_orchard_bees_birds", "garden": true, "landmark": "apple", "sky_top": "#dca98b", "sky_horizon": "#f3deb1", "sky_bottom": "#87936c", "rows": [" .K    E", " .B.   +", " S...G..", " .+22+", "     K"], "note": ""},
		{"name": "Kleine Schleuse", "song": "Kleine Schleuse", "vfx": "13_sluice_water_wood", "garden": true, "landmark": "sluice", "sky_top": "#89b6ab", "sky_horizon": "#dde1ae", "sky_bottom": "#697e81", "rows": [" .K    K", " S.K.G..H.E", " ...  .."], "loaded_plate": [3, 1], "note": ""},
		{"name": "Wolkenfenster", "song": "Wolkenfenster", "vfx": "14_high_window_wind", "garden": true, "landmark": "window", "sky_top": "#aebcde", "sky_horizon": "#f4e7df", "sky_bottom": "#898bb4", "rows": ["   F a2", " S..  +", "      B", "   ...H", "      +E"], "note": ""},
		{"name": "Die Farnspirale", "song": "Die Farnspirale", "vfx": "15_fern_drops_insects", "garden": true, "landmark": "fern", "sky_top": "#81b498", "sky_horizon": "#d6ddb2", "sky_bottom": "#617c74", "rows": [" S.....K", " .", " .      K", " .      .", " .....G~E", "   .~ ..."], "note": ""},
		{"name": "Sterne im Brunnen", "song": "Sterne im Brunnen", "vfx": "16_night_well_crickets", "garden": true, "landmark": "well", "sky_top": "#232e55", "sky_horizon": "#786d90", "sky_bottom": "#243e53", "rows": ["S.B.GK", "..  E", "P.     b.K"], "note": "", "dusk": true, "lantern": true, "moon": true},
		{"name": "Das offene Tor", "song": "Das offene Tor", "vfx": "17_dusk_gate_breeze", "garden": true, "landmark": "arch", "sky_top": "#4b5369", "sky_horizon": "#c9a892", "sky_bottom": "#54576d", "rows": [" ....   K", " S.K..G..H.E", " .... ..", "      .~."], "loaded_plate": [3, 1], "note": "", "dusk": true, "lantern": true},
		{"name": "Der Wind trägt", "landscape": "wind", "song": "Wolkenfenster", "vfx": "18_open_grass_wind", "landmark": "window", "garden": true, "rows": ["   a.K", "   . .", " S.F G.E", "      .K"], "sky_top": "#91b9d1", "sky_horizon": "#ede8d1", "sky_bottom": "#738aa0", "note": ""},
		{"name": "Der Spiegelpfad", "landscape": "mirror", "song": "Sterne im Brunnen", "vfx": "19_mirror_pool_night", "landmark": "well", "garden": true, "rows": ["        ...", " S..P   b~K", " .       ..", " ...Gkg.E", "     K k"], "sky_top": "#35375c", "sky_horizon": "#877ba5", "sky_bottom": "#38445f", "note": "", "dusk": true, "lantern": true},
		{"name": "Zwischen Wind und Sternen", "landscape": "stars", "song": "Harmony in Space", "vfx": "20_high_night_wind_stars", "landmark": "sleep", "garden": true, "rows": ["     a..K", "     ~", " S.F .gE", " .    k.", " ..GP b."], "sky_top": "#42446e", "sky_horizon": "#ae97a6", "sky_bottom": "#30475b", "note": "", "dusk": true, "lantern": true},
	]},
	Chapters.EARTH, Chapters.TOWER,
]

# a/b are landing anchors for F/P. A row containing 2 uses raised anchors.
static func height_for(marker: String, raised: bool) -> float:
	if marker == "+":
		return 0.5
	if raised and marker in ["2", "a", "b", "E"]:
		return 1.0
	return 0.0
