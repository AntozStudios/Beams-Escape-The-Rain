extends RefCounted

# Add level entries within either world to extend the level picker and sequence.
# S start, E exit, X note, . floor, space gap, + step, 2 raised floor.
# B crate, T crate plate, K latching button, G gate, F fan, P teleporter.
const WORLDS := [
	{"name": "Eden", "stone": "#95ad80", "sky": "#a8c2ad", "accent": "#fff0a6", "levels": [
		{"name": "Der erste Garten", "garden": true, "rows": [" X", " .....", " S   ..E", " .....", " "], "note": "Unter dem Baum war Platz für zwei. Heute ist nur eine Spur im Moos."},
		{"name": "Was die Erde trägt", "rows": ["S.BT.GE", "..... .", "X.F   a"], "note": "Wer den Garten hütet, darf sich ausruhen. Der Wind arbeitet weiter."},
		{"name": "Die offene Pforte", "rows": ["S..KG.E", "...   .", "X.P   b"], "note": "Die Pforte war einmal von beiden Seiten beschriftet. Lesbar blieb: Geh in Frieden."},
		{"name": "Am siebten Morgen", "rows": ["S.BT.G+2E", ".....   2", "X.P    b2"], "note": "Sieben Kerben. Unter der letzten wächst frisches Gras."},
	]},
	{"name": "Erde", "stone": "#a799b2", "sky": "#bcb2c9", "accent": "#ffce92", "levels": [
		{"name": "Nach dem Regen", "rows": ["S....", ".   .", "EX..."], "note": "Der Regen endete um 04:17. Die Uhr zeigt noch immer 04:17."},
		{"name": "Unter dem Sendeturm", "rows": ["S.KG+2E", "...  2 ", "X.F a2 "], "note": "Prüflauf 07. Die Wetterdaten stimmen. In keinem Bericht steht etwas über den Duft danach."},
		{"name": "Der zweite Anker", "rows": ["S..BT.G+2E", ". ....   2", "..P     b2", "X..       "], "note": "Empfänger antwortet. Absender fehlt. Jemand hat Blumen neben das Gerät gestellt."},
		{"name": "Morgen ohne Protokoll", "rows": ["S.KG+22E", "...  2  ", "X.F a2  ", "..P  b  "], "note": "Wiederherstellung beendet. Am Rand steht handschriftlich: Heute lassen wir das Licht an."},
	]},
]

# a/b are landing anchors for F/P. A row containing 2 uses raised anchors.
static func height_for(marker: String, raised: bool) -> float:
	if marker == "+":
		return 0.5
	if raised and marker in ["2", "a", "b", "E"]:
		return 1.0
	return 0.0
