extends RefCounted
# UNSERE SCHIFFE. Alle sind gleich stark und gleich groß (getroffen wird immer nur die Mitte), sie sehen nur anders aus.
#
# Ein neues Schiff: eine Zeile in SCHIFFE und eine Funktion mit dem Namen aus "bau". Bitte hinten anhängen, die Nummer wird gespeichert!
# Platz zum Malen: x von -50 (hinten) bis 60 (vorne), y von -38 (oben) bis 32 (unten). neig: -1 fliegt nach oben, 1 nach unten.
#   spur: was hinten herauskommt: "feuer", "dampf", "regenbogen", "funken"     schuss: was vorne herausfliegt (siehe schuss() unten)

const Maler := preload("res://maler.gd")

const SCHIFFE := [
	{"name": "Sternenflitzer", "bau": "flitzer", "spur": "feuer", "schuss": "strahl", "text": "Der Klassiker. Kann auch rückwärts,\naber nur aus Versehen."},
	{"name": "Fliegende Tasse", "bau": "tasse", "spur": "dampf", "schuss": "keks", "text": "Endlich eine Untertasse mit Tasse.\nBitte nicht kleckern!"},
	{"name": "Turbo-Rübe", "bau": "ruebe", "spur": "feuer", "schuss": "ruebe", "text": "Fliegt mit Vitaminen.\nAm Steuer sitzt ein Profi-Hase."},
	{"name": "Papierflieger", "bau": "papier", "spur": "funken", "schuss": "stern", "text": "In Mathe gefaltet,\nim Weltall gelandet."},
	{"name": "Bananen-Bomber", "bau": "banane", "spur": "feuer", "schuss": "banane", "text": "Krumm, aber schnell. Schalen bitte\nnicht auf die Milchstraße werfen."},
	{"name": "Dampfbügler", "bau": "buegler", "spur": "dampf", "schuss": "tropfen", "text": "Bügelt jede Galaxie glatt.\nVorsicht, heiß!"},
	{"name": "Traumbett", "bau": "bett", "spur": "funken", "schuss": "mond", "text": "Pst! Hier wird geschlafen\nund trotzdem gewonnen."},
	{"name": "Rockrakete", "bau": "gitarre", "spur": "feuer", "schuss": "note", "text": "Drei Akkorde bis zum Mars.\nZugabe!"},
	{"name": "Pizzablitz", "bau": "pizza", "spur": "funken", "schuss": "olive", "text": "Liefert in 30 Lichtjahren,\nsonst ist sie gratis."},
	{"name": "Wolkenschaf", "bau": "schaf", "spur": "dampf", "schuss": "wolle", "text": "Zählt abends Raumschiffe,\num einzuschlafen."},
	{"name": "Pantoffelheld", "bau": "pantoffel", "spur": "feuer", "schuss": "knopf", "text": "Warme Füße\nbei minus 270 Grad."},
	{"name": "Spitzbube", "bau": "bleistift", "spur": "regenbogen", "schuss": "stern", "text": "Kennt den Weg nicht?\nDann malt er sich einen."}]

const BUNT := [Color("ff5a5a"), Color("ff9a3a"), Color("ffe04a"), Color("5fd65a"), Color("4aa8ff"), Color("a56bff")]
const DUNKEL := Color("14122e")
const HAUT := Color("ffd8b0")
const WEISS := Color("f4f7ff")


static func wie(nr: int) -> Dictionary:
	return SCHIFFE[posmod(nr, SCHIFFE.size())]


# Das Schiff Nummer nr malen
static func male(c: CanvasItem, nr: int, o: Vector2, s: float, farbe: Color, neig := 0.0) -> void:
	match wie(nr)["bau"]:
		"tasse": tasse(c, o, s, farbe, neig)
		"ruebe": ruebe(c, o, s, farbe, neig)
		"papier": papier(c, o, s, farbe, neig)
		"banane": banane(c, o, s, farbe, neig)
		"buegler": buegler(c, o, s, farbe, neig)
		"bett": bett(c, o, s, farbe, neig)
		"gitarre": gitarre(c, o, s, farbe, neig)
		"pizza": pizza(c, o, s, farbe, neig)
		"schaf": schaf(c, o, s, farbe, neig)
		"pantoffel": pantoffel(c, o, s, farbe, neig)
		"bleistift": bleistift(c, o, s, farbe, neig)
		_: Maler.schiff(c, o, s, farbe, neig)


# ---------- Bausteine ----------

static func _f(c: CanvasItem, o: Vector2, s: float, punkte: Array, farbe: Color, dick := 2.4, licht := 0.22) -> void:
	Maler.form(c, Maler.v(punkte, o, s), farbe, dick * s, licht)


static func _rund(c: CanvasItem, o: Vector2, s: float, x: float, y: float, rx: float, ry: float, farbe: Color, dick := 2.2, licht := 0.2) -> void:
	Maler.ovalflaeche(c, o + Vector2(x, y) * s, Vector2(rx, ry) * s, farbe, dick * s, licht)


static func _punkt(c: CanvasItem, o: Vector2, s: float, x: float, y: float, r: float, farbe: Color) -> void:
	Maler.scheibe(c, o + Vector2(x, y) * s, r * s, farbe)


static func _strich(c: CanvasItem, o: Vector2, s: float, punkte: Array, farbe: Color, dick: float) -> void:
	Maler.linie(c, Array(Maler.v(punkte, o, s)), farbe, dick * s)


# Weiche Kurve durch ein paar Punkte, geschlossen
static func _weich(punkte: Array) -> Array:
	var aus := []
	var n := punkte.size()
	for i in n:
		var p := []
		for k in [-1, 0, 1, 2]:
			var e: Array = punkte[posmod(i + k, n)]
			p.append(Vector2(e[0], e[1]))
		for k in 4:
			var q: Vector2 = p[1].cubic_interpolate(p[2], p[0], p[3], k / 4.0)
			aus.append([q.x, q.y])
	return aus


static func _auge(c: CanvasItem, o: Vector2, s: float, x: float, y: float, r: float) -> void:
	_punkt(c, o, s, x, y, r, Color.WHITE)
	_punkt(c, o, s, x + r * 0.3, y + r * 0.05, r * 0.6, DUNKEL)
	_punkt(c, o, s, x + r * 0.1, y - r * 0.3, r * 0.22, Color.WHITE)


# Fliegerhaube mit Brille auf der Stirn, in der eigenen Farbe
static func _haube(c: CanvasItem, o: Vector2, s: float, x: float, y: float, r: float, farbe: Color) -> void:
	c.draw_arc(o + Vector2(x - r * 0.1, y - r * 0.1) * s, r * 0.92 * s, PI * 0.80, TAU * 0.97, 14, farbe.darkened(0.45), r * 0.66 * s, true)
	c.draw_arc(o + Vector2(x - r * 0.1, y - r * 0.1) * s, r * 0.92 * s, PI * 0.82, TAU * 0.96, 14, farbe, r * 0.42 * s, true)
	_rund(c, o, s, x + r * 0.55, y - r * 0.72, r * 0.42, r * 0.34, Color("9fe4ff"), 1.5, 0.05)


# Ein Schal, der im Fahrtwind flattert
static func _schal(c: CanvasItem, o: Vector2, s: float, x: float, y: float, farbe: Color, neig: float) -> void:
	_strich(c, o, s, [[x + 5, y], [x - 4, y + 1], [x - 13, y - 3 - neig * 3], [x - 23, y + 1 - neig * 5]], farbe.darkened(0.4), 6.4)
	_strich(c, o, s, [[x + 5, y], [x - 4, y + 1], [x - 13, y - 3 - neig * 3], [x - 23, y + 1 - neig * 5]], farbe, 4.2)


# ---------- Die Schiffe ----------

static func tasse(c: CanvasItem, o: Vector2, s: float, farbe: Color, neig: float) -> void:
	var n := neig * 3.0
	# Löffel als Kanone
	_strich(c, o, s, [[10, 6], [50, 5]], Color("8a96b0"), 5.0)
	_strich(c, o, s, [[10, 5], [50, 4]], Color("e8eef8"), 2.4)
	_rund(c, o, s, 54, 5, 9, 5.5, Color("dfe6f4"), 2.0, 0.3)
	# Untertasse
	_rund(c, o, s, 0, 20 + n * 0.4, 52, 9.5, WEISS, 2.6, 0.3)
	_rund(c, o, s, 0, 18 + n * 0.4, 40, 5.5, farbe, 0.0, 0.2)
	_rund(c, o, s, 0, 17 + n * 0.4, 30, 4.0, WEISS, 0.0, 0.1)
	for i in 5:
		_punkt(c, o, s, -34 + i * 17, 23.5 + n * 0.4 - absf(i - 2) * 1.3, 2.3, Color("ffe08a"))
	# Henkel hinten
	Maler.bogen(c, o + Vector2(-32, -6) * s, Vector2(13, 12) * s, PI * 0.42, PI * 1.62, farbe.darkened(0.5), 9.5 * s)
	Maler.bogen(c, o + Vector2(-32, -6) * s, Vector2(13, 12) * s, PI * 0.42, PI * 1.62, farbe, 5.4 * s)
	# Maus im Kakao
	_punkt(c, o, s, -7, -40, 7.0, Color("8a8aa0"))
	_punkt(c, o, s, -7, -40, 4.4, Color("ffb0c0"))
	_rund(c, o, s, 4, -30, 12, 11, Color("b4b4c8"), 2.2)
	_rund(c, o, s, 15, -27, 5, 4, Color("c8c8d8"), 1.6)
	_punkt(c, o, s, 19.5, -28, 2.2, Color("ff6a8a"))
	_auge(c, o, s, 8, -32, 3.6)
	_haube(c, o, s, 2, -31, 11, farbe.lightened(0.1))
	# Tasse
	_f(c, o, s, _weich([[-32, -20], [32, -20], [30, -2], [20, 13], [0, 17], [-20, 13], [-30, -2]]), farbe, 2.8, 0.26)
	_rund(c, o, s, 0, -20, 32, 6.5, WEISS, 2.2, 0.12)
	_rund(c, o, s, 0, -19.5, 27, 4.6, Color("7a4426"), 0.0, 0.2)
	_rund(c, o, s, 3, -21, 9, 4.0, Color("b4b4c8"), 0.0)
	for e in [[-18, -6], [-4, 4], [11, -5], [22, 2], [-14, 8]]:
		_punkt(c, o, s, e[0], e[1], 3.1, Color(1, 1, 1, 0.9))
	_strich(c, o, s, [[-25, -12], [-22, 2]], Color(1, 1, 1, 0.55), 3.4)


static func ruebe(c: CanvasItem, o: Vector2, s: float, farbe: Color, neig: float) -> void:
	var n := neig * 6.0
	_f(c, o, s, [[-22, -10], [-42, -32 + n], [-22, -28 + n], [4, -12]], farbe.darkened(0.25))
	for e in [[-30, -14], [-34, 0], [-30, 13]]:   # das Grün
		_f(c, o, s, _weich([[-34, e[1] * 0.3], [-46, e[1] * 0.7 - 5], [-62, e[1] - n * 0.3], [-47, e[1] * 0.9 + 4]]), Color("4fc04a").lightened(0.12 if e[1] == 0 else 0.0), 2.0)
	_f(c, o, s, _weich([[-38, 0], [-32, -14], [-12, -17], [16, -12], [40, -3], [61, 5], [38, 10], [10, 15], [-16, 17], [-34, 12]]), Color("ff8a2e"), 2.8, 0.28)
	for e in [[-22, -14, -6], [2, -15, -8], [24, -8, -3], [-10, 15, 8], [14, 13, 7], [34, 9, 5]]:
		_strich(c, o, s, [[e[0], e[1]], [e[0] + 3, e[2]]], Color("c85a14"), 2.4)
	# Hase unter der Glaskuppel
	for d: float in [-4.0, 4.0]:
		_f(c, o, s, _weich([[-3 + d, -22], [-8 + d * 1.6, -40 - n * 0.3], [-4 + d * 1.6, -46 - n * 0.3], [1 + d * 1.4, -38], [3 + d, -22]]), WEISS, 1.8)
		_strich(c, o, s, [[-1 + d, -26], [-4.6 + d * 1.5, -40]], Color("ffb0c8"), 2.6)
	_rund(c, o, s, 2, -18, 11, 10, WEISS, 2.2)
	_rund(c, o, s, 11, -14.5, 4.6, 3.8, Color.WHITE, 1.2)
	_punkt(c, o, s, 14.5, -16.5, 1.9, Color("ff7a9a"))
	_auge(c, o, s, 6, -20, 3.4)
	_haube(c, o, s, 0, -19, 9.5, farbe)
	_schal(c, o, s, -4, -8, farbe, neig)
	_rund(c, o, s, 2, -5, 16, 5, Color("ff9a48"), 1.8)
	_f(c, o, s, [[-20, 9], [-40, 29 + n], [-14, 25 + n], [12, 11]], farbe)
	_punkt(c, o, s, -19, 19 + n * 0.5, 3.6, Color.WHITE)


static func papier(c: CanvasItem, o: Vector2, s: float, farbe: Color, neig: float) -> void:
	var n := neig * 7.0
	_f(c, o, s, [[-48, -26 + n], [60, 5], [-26, 2]], Color("dfe6f6"), 2.4, 0.14)   # hinterer Flügel
	for i in 4:
		_strich(c, o, s, [[-41 + i * 5, -20 + i * 5.4 + n * 0.7], [22 + i * 8, -5 + i * 2.2]], Color(0.45, 0.65, 0.95, 0.55), 1.3)
	# Küken als Pilot
	_rund(c, o, s, -6, -18, 10.5, 10, Color("ffdc4a"), 2.2)
	_f(c, o, s, [[3, -19], [13, -15.5], [3, -13]], Color("ff8a2a"), 1.6)
	_auge(c, o, s, -1, -20, 3.3)
	_haube(c, o, s, -8, -19, 9.6, farbe)
	_schal(c, o, s, -10, -8, farbe, neig)
	_f(c, o, s, [[-26, 2], [60, 5], [-16, 27]], Color("b8c4dc"), 2.4, 0.18)   # Kiel
	_f(c, o, s, [[-50, 12 + n], [60, 5], [-26, 2]], WEISS, 2.6, 0.12)   # vorderer Flügel
	for i in 3:
		_strich(c, o, s, [[-40 + i * 6, 10.4 - i * 2.2 + n * 0.7], [16 + i * 9, 6.0 - i * 0.7]], Color(0.45, 0.65, 0.95, 0.55), 1.3)
	Maler.stern(c, o + Vector2(-24, 8 + n * 0.5) * s, 6.5 * s, farbe, 0.2)
	_strich(c, o, s, [[4, 7], [30, 6]], farbe, 3.2)
	_strich(c, o, s, [[-12, 17], [6, 12], [26, 9]], Color("ff6a6a"), 1.8)   # Rotstift vom Lehrer
	Maler.text(c, o + Vector2(-9, 21) * s, "1+", int(11 * s), Color("ff4a4a"), 0.0, Color.WHITE)


static func banane(c: CanvasItem, o: Vector2, s: float, farbe: Color, neig: float) -> void:
	var n := neig * 5.0
	_f(c, o, s, [[-20, 4], [-38, -30 + n], [-22, -28 + n], [2, 2]], farbe.darkened(0.22))
	# Affe in der Kuhle
	_punkt(c, o, s, -9, -17, 6.4, Color("6a4028"))
	_punkt(c, o, s, -9, -17, 3.8, Color("f0c090"))
	_rund(c, o, s, 4, -15, 13, 12, Color("8a5636"), 2.2)
	_rund(c, o, s, 9, -11, 8.4, 7.4, Color("f4cc9a"), 0.0)
	_auge(c, o, s, 5.5, -18, 3.5)
	_auge(c, o, s, 13, -17, 3.2)
	_strich(c, o, s, [[6, -8], [11, -6.4], [15, -8.6]], Color("6a3020"), 1.8)
	_haube(c, o, s, 2, -17, 11, farbe)
	_schal(c, o, s, -2, -3, farbe, neig)
	_f(c, o, s, _weich([[-50, -18], [-42, -15], [-30, 1], [-8, 7], [20, 6], [42, -6], [56, -13], [61, -8], [50, 10], [26, 23], [-4, 26], [-32, 17], [-48, -4]]), Color("ffd92f"), 2.8, 0.26)
	_strich(c, o, s, [[-38, 2], [-20, 13], [6, 16], [30, 11], [46, 1]], Color("e0a81c"), 2.6)
	_f(c, o, s, [[-52, -20], [-46, -22], [-42, -14], [-48, -12]], Color("7a5a20"), 1.6)
	_f(c, o, s, [[54, -14], [61, -12], [60, -6], [55, -7]], Color("5a4418"), 1.4)
	_rund(c, o, s, 22, 13, 8.0, 6.4, farbe, 1.8, 0.16)   # Obst-Aufkleber
	Maler.stern(c, o + Vector2(22, 13) * s, 4.4 * s, Color.WHITE)
	_f(c, o, s, [[-22, 15], [-38, 31 + n], [-16, 29 + n], [6, 19]], farbe)


static func buegler(c: CanvasItem, o: Vector2, s: float, farbe: Color, neig: float) -> void:
	var n := neig * 4.0
	_strich(c, o, s, [[-40, -2], [-50, -8 - n], [-46, -20 - n], [-56, -28 - n]], Color("3a3f5a"), 3.6)   # Kabel
	_f(c, o, s, [[-60, -34 - n], [-52, -34 - n], [-52, -25 - n], [-60, -25 - n]], Color("e8ecf8"), 1.6)
	# Roboter unterm Griff
	_f(c, o, s, [[-10, -25], [12, -25], [13, -8], [-11, -8]], Color("b8c4dc"), 2.2, 0.26)
	_f(c, o, s, [[-5, -22], [11, -22], [11, -13], [-5, -13]], Color("16305a"), 1.4, 0.05)
	_punkt(c, o, s, 1, -17.5, 2.6, Color("7affd0"))
	_punkt(c, o, s, 7.5, -17.5, 2.6, Color("7affd0"))
	# Griff
	_strich(c, o, s, [[-34, -6], [-34, -27], [-24, -35], [20, -35], [32, -26], [34, -8]], farbe.darkened(0.55), 11.0)
	_strich(c, o, s, [[-34, -6], [-34, -27], [-24, -35], [20, -35], [32, -26], [34, -8]], farbe.darkened(0.12), 6.6)
	_strich(c, o, s, [[-22, -37], [16, -37]], Color(1, 1, 1, 0.5), 2.2)
	_f(c, o, s, _weich([[-44, 12], [-44, -4], [-30, -10], [8, -11], [34, -6], [60, 13]]), farbe, 2.8, 0.26)
	_rund(c, o, s, -22, 2, 9, 9, WEISS, 2.0)   # Drehknopf
	_strich(c, o, s, [[-22, 2], [-17, -3]], Color("ff5a4a"), 2.6)
	for i in 3:
		_punkt(c, o, s, -4 + i * 12, -2 + i * 1.5, 3.0, [Color("ffe45c"), Color("ff9a3a"), Color("ff5a4a")][i])
	_f(c, o, s, [[-46, 11], [60, 13], [50, 21], [-46, 21]], Color("dfe6f4"), 2.4, 0.3)
	_strich(c, o, s, [[-40, 14], [46, 15.5]], Color(1, 1, 1, 0.85), 2.0)
	for i in 5:
		_punkt(c, o, s, -32 + i * 15, 18.4, 1.9, Color("6a7490"))


static func bett(c: CanvasItem, o: Vector2, s: float, farbe: Color, neig: float) -> void:
	var holz := Color("b0743c")
	for x in [-36.0, 38.0]:   # Düsen an den Füßen
		_f(c, o, s, [[x - 5, 14], [x + 5, 14], [x + 7, 25], [x - 7, 25]], Color("6a7490"), 2.0)
		Maler.weich(c, o + Vector2(x, 30) * s, Vector2(8, 11) * s, Color(0.5, 0.85, 1, 0.9))
	_f(c, o, s, _weich([[-50, 18], [-50, -24], [-44, -32], [-37, -24], [-37, 18]]), holz, 2.6, 0.28)
	_punkt(c, o, s, -44, -32, 4.6, Color("ffd24a"))
	_f(c, o, s, [[-40, 2], [48, 4], [48, 15], [-40, 15]], WEISS, 2.4)
	_f(c, o, s, _weich([[-38, 2], [-38, -12], [-26, -17], [-10, -13], [-8, 2]]), Color.WHITE, 2.2, 0.12)   # Kissen
	# Schläft tief und fest
	_rund(c, o, s, -12, -13, 11.5, 11, HAUT, 2.2)
	_strich(c, o, s, [[-10, -13], [-6.5, -11.4], [-3, -13]], DUNKEL, 1.8)
	_punkt(c, o, s, -8, -8, 2.6, Color(1, 0.55, 0.55, 0.7))
	_rund(c, o, s, -1.5, -8, 2.2, 2.6, Color("7a3a3a"), 0.0)
	_f(c, o, s, _weich([[-22, -17], [-14, -27], [-3, -22], [-4, -19], [-14, -20]]), farbe, 2.0)   # Schlafmütze
	_strich(c, o, s, [[-20, -20], [-30, -28 - neig * 4], [-39, -24 - neig * 7]], farbe.darkened(0.3), 7.0)
	_strich(c, o, s, [[-20, -20], [-30, -28 - neig * 4], [-39, -24 - neig * 7]], farbe, 4.6)
	_punkt(c, o, s, -41, -23 - neig * 7, 4.4, Color.WHITE)
	_f(c, o, s, _weich([[-12, 1], [2, -9], [26, -9], [46, -3], [50, 12], [20, 16], [-10, 14]]), farbe, 2.6, 0.24)   # Decke
	for e in [[4, 2, 5.0], [20, -3, 3.6], [32, 6, 5.0], [16, 9, 3.0]]:
		Maler.stern(c, o + Vector2(e[0], e[1]) * s, e[2] * s, Color("ffe98a"), e[0])
	_f(c, o, s, _weich([[46, 18], [46, -6], [51, -12], [57, -6], [57, 18]]), holz, 2.6, 0.28)
	_strich(c, o, s, [[52, 5], [62, 5]], Color("8a96b0"), 4.0)
	for i in 2:
		Maler.text(c, o + Vector2(3 + i * 9, -22 - i * 7) * s, "z", int((13 + i * 4) * s), Color.WHITE)


static func gitarre(c: CanvasItem, o: Vector2, s: float, farbe: Color, neig: float) -> void:
	var n := neig * 3.0
	_f(c, o, s, [[4, -3], [50, 0], [50, 8], [4, 8]], Color("c88a4a"), 2.2)   # Hals
	for i in 5:
		_strich(c, o, s, [[14 + i * 8, -1.6], [14 + i * 8, 7]], Color("e8eef8"), 1.4)
	_f(c, o, s, [[48, -6], [61, -9], [63, 2], [57, 10], [48, 10]], farbe.darkened(0.3), 2.2)
	for i in 3:
		_punkt(c, o, s, 51 + i * 4.4, -11, 2.4, Color("dfe6f4"))
		_punkt(c, o, s, 50 + i * 4, 14, 2.4, Color("dfe6f4"))
	# Katze mit Sonnenbrille
	for d: float in [-7.0, 6.0]:
		_f(c, o, s, [[-17 + d, -25], [-15 + d * 1.35, -38], [-8 + d, -28]], Color("f0a04a"), 1.8)
	_rund(c, o, s, -12, -21, 12, 10.5, Color("f0a04a"), 2.2)
	_f(c, o, s, [[-15, -26], [1, -25], [0, -19], [-5, -18], [-8, -22], [-12, -19], [-15, -20]], DUNKEL, 1.2, 0.0)
	_strich(c, o, s, [[-12, -24.5], [-9, -24.5]], Color(1, 1, 1, 0.8), 1.5)
	_strich(c, o, s, [[-9, -14.6], [-4, -13.4], [0, -15.4]], Color("7a3a1a"), 1.6)
	_schal(c, o, s, -16, -11, farbe.lightened(0.15), neig)
	_f(c, o, s, _weich([[-50, 2], [-46, -14 + n], [-32, -16], [-20, -9], [-2, -19 + n], [12, -14 + n], [8, -3], [6, 6], [14, 18 + n], [0, 24 + n], [-18, 15], [-34, 22], [-48, 15]]), farbe, 2.8, 0.28)
	_f(c, o, s, _weich([[-34, 4], [-18, -4], [2, -8], [0, 4], [4, 14], [-14, 11], [-30, 14]]), WEISS, 1.6, 0.1)   # Schlagbrett
	for x in [-22.0, -8.0]:
		_f(c, o, s, [[x - 3, -3], [x + 3, -3], [x + 3, 9], [x - 3, 9]], DUNKEL, 1.2, 0.1)
	for i in 4:
		_strich(c, o, s, [[-34, -0.5 + i * 2.2], [58, 0.2 + i * 2.0]], Color(1, 1, 1, 0.75), 0.9)
	_punkt(c, o, s, -37, 10, 3.0, Color("ffd24a"))
	_punkt(c, o, s, -30, 16, 3.0, Color("ffd24a"))


static func pizza(c: CanvasItem, o: Vector2, s: float, farbe: Color, neig: float) -> void:
	var n := neig * 4.0
	_f(c, o, s, [[-36, 16], [60, 7], [-34, 30 + n * 0.4]], Color("d8923c"), 2.4)   # Boden
	# Maus mit Lieferkappe
	_punkt(c, o, s, -29, -26, 6.6, Color("9a7a6a"))
	_punkt(c, o, s, -29, -26, 4.0, Color("ffb8b0"))
	_rund(c, o, s, -18, -19, 11.5, 10.5, Color("c8a890"), 2.2)
	_rund(c, o, s, -7, -15, 5, 4, Color("e0c4ac"), 1.5)
	_punkt(c, o, s, -2.8, -16, 2.2, Color("ff6a7a"))
	_auge(c, o, s, -13, -20, 3.4)
	_f(c, o, s, _weich([[-29, -24], [-26, -33], [-14, -34], [-9, -26]]), farbe, 2.2)
	_strich(c, o, s, [[-12, -26.5], [0, -25]], farbe.darkened(0.3), 4.0)
	_f(c, o, s, _weich([[-34, -12], [-10, -9], [30, 0], [61, 7], [40, 12], [22, 13], [16, 21], [10, 15], [-4, 17], [-10, 27], [-17, 19], [-36, 22]]), Color("ffd24a"), 2.6, 0.24)   # Käse, der herunterläuft
	for e in [[-20, 2, 8.5], [6, 4, 7.0], [-7, 13, 6.0], [30, 6.5, 5.0]]:   # Salami in der eigenen Farbe
		_rund(c, o, s, e[0], e[1], e[2], e[2] * 0.78, farbe, 1.8, 0.2)
		_punkt(c, o, s, e[0] - e[2] * 0.3, e[1] - e[2] * 0.15, e[2] * 0.2, farbe.lightened(0.55))
		_punkt(c, o, s, e[0] + e[2] * 0.3, e[1] + e[2] * 0.2, e[2] * 0.17, farbe.lightened(0.55))
	for e in [[-6, -3], [18, 10], [-27, 13]]:
		Maler.ring(c, o + Vector2(e[0], e[1]) * s, Vector2(3.6, 2.9) * s, Color("2a3a2a"), 2.6 * s)
	for e in [[14, -2, 0.3], [-31, -4, 2.2]]:
		_f(c, o, s, _weich([[e[0] - 5, e[1]], [e[0], e[1] - 3.4], [e[0] + 6, e[1] + 1], [e[0], e[1] + 3]]), Color("4fb048"), 1.2)
	_f(c, o, s, _weich([[-48, -18 + n], [-38, -22 + n], [-31, -10], [-33, 6], [-31, 22], [-38, 30 + n], [-48, 24 + n], [-45, 3]]), Color("e0a050"), 2.8, 0.3)   # Rand
	for e in [[-41, -11], [-40, 6], [-41, 20]]:
		_punkt(c, o, s, e[0], e[1], 2.4, Color("a8652a"))


static func schaf(c: CanvasItem, o: Vector2, s: float, farbe: Color, neig: float) -> void:
	var n := neig * 4.0
	for x in [-20.0, -8.0, 12.0, 24.0]:   # Beinchen
		_strich(c, o, s, [[x, 14], [x - 6, 31 + n * 0.5]], Color("5a5278"), 5.6)
	# Raketenrucksack
	_f(c, o, s, _weich([[-50, -2], [-46, -12], [-20, -14], [-14, -2], [-20, 8], [-46, 7]]), farbe, 2.6, 0.28)
	_f(c, o, s, [[-56, -9], [-48, -8], [-48, 4], [-56, 5]], Color("6a7490"), 2.0)
	_f(c, o, s, [[-40, -11], [-50, -25 + n], [-34, -22 + n], [-26, -12]], farbe.darkened(0.2), 2.2)
	var wolle := [[-22, 2, 15], [-10, -13, 15], [8, -16, 15], [24, -9, 13], [26, 7, 12], [10, 13, 14], [-10, 13, 14], [2, 0, 19]]
	for e in wolle:
		_punkt(c, o, s, e[0], e[1], e[2] + 2.2, Color("8a94b8"))
	for e in wolle:
		_punkt(c, o, s, e[0], e[1], e[2], Color("eef2ff"))
	for e in wolle:
		_punkt(c, o, s, e[0] - e[2] * 0.2, e[1] - e[2] * 0.25, e[2] * 0.62, Color.WHITE)
	for e in [[-12, -4], [4, 6], [10, -8], [-4, 10]]:   # Löckchen
		Maler.bogen(c, o + Vector2(e[0], e[1]) * s, Vector2(4.5, 4.5) * s, 0.4, 4.6, Color("c0c8e4"), 1.8 * s)
	# Kopf
	_f(c, o, s, _weich([[22, -10], [13, -17 - n * 0.3], [10, -11], [24, -4]]), Color("3a3450"), 1.8)
	_rund(c, o, s, 38, -3, 15, 13, Color("4a4468"), 2.4, 0.24)
	_rund(c, o, s, 47, 2, 8, 6.4, Color("6a6490"), 0.0)
	_punkt(c, o, s, 51, 0, 1.5, DUNKEL)
	_strich(c, o, s, [[44, 5.5], [49, 6.6], [53, 5]], DUNKEL, 1.6)
	_auge(c, o, s, 36, -5, 4.4)
	_auge(c, o, s, 46, -6, 4.0)
	_haube(c, o, s, 35, -6, 13, farbe)
	_punkt(c, o, s, 32, -19, 6.0, Color("eef2ff"))
	_strich(c, o, s, [[30, -20], [30, -30]], Color("8a96b0"), 2.4)   # Propellermütze
	_rund(c, o, s, 30, -31, 15, 2.6, Color("ffe45c"), 1.6)


static func pantoffel(c: CanvasItem, o: Vector2, s: float, farbe: Color, neig: float) -> void:
	var n := neig * 4.0
	_f(c, o, s, [[-42, 2], [-56, -12 + n], [-54, 16 + n], [-40, 14]], farbe.darkened(0.3), 2.2)
	# Hamster schaut heraus
	_punkt(c, o, s, -27, -28, 5.0, Color("b8743c"))
	_punkt(c, o, s, -10, -29, 5.0, Color("b8743c"))
	_rund(c, o, s, -18, -18, 13, 12, Color("f0b060"), 2.2)
	_rund(c, o, s, -11, -12, 8.6, 6.8, Color("fff0d8"), 0.0)
	_auge(c, o, s, -16, -20, 3.4)
	_auge(c, o, s, -7, -20, 3.2)
	_punkt(c, o, s, -8, -14.6, 2.0, Color("e85a6a"))
	_haube(c, o, s, -20, -20, 11.5, WEISS)
	# Flauschiger Schuh
	_f(c, o, s, _weich([[-46, 14], [-46, -4], [-34, -8], [-4, -7], [10, -18], [34, -20], [54, -8], [59, 8], [50, 15]]), farbe, 2.8, 0.28)
	for i in 9:
		_punkt(c, o, s, -44 + i * 5.6, -5 - sin(i * 0.5) * 1.5, 5.2, WEISS)
	for e in [[-28, 5], [-14, 9], [-36, 9], [-4, 3]]:
		_strich(c, o, s, [[e[0], e[1]], [e[0] + 4, e[1] - 3]], farbe.lightened(0.3), 2.0)
	# Hasengesicht an der Spitze
	for d: float in [0.0, 1.0]:
		_f(c, o, s, _weich([[22 + d * 9, -17], [10 + d * 8, -34 - n + d * 3], [2 + d * 10, -36 - n + d * 2], [8 + d * 11, -24], [16 + d * 9, -14]]), farbe.lightened(0.08), 2.2)
		_strich(c, o, s, [[18 + d * 9, -19], [9 + d * 9, -31 - n + d * 2]], Color("ffc0d4"), 3.4)
	_auge(c, o, s, 35, -6, 4.6)
	_auge(c, o, s, 48, -4, 4.2)
	_rund(c, o, s, 46, 5, 9, 6, WEISS, 0.0)
	_punkt(c, o, s, 49, 1.5, 3.0, Color("ff7a9a"))
	_strich(c, o, s, [[43, 7], [47, 9], [51, 7]], Color("7a3a4a"), 1.7)
	_f(c, o, s, _weich([[-48, 13], [56, 13], [58, 19], [48, 23], [-42, 23]]), Color("8a5a3a"), 2.4, 0.26)   # Sohle


static func bleistift(c: CanvasItem, o: Vector2, s: float, farbe: Color, neig: float) -> void:
	var n := neig * 6.0
	_f(c, o, s, [[-26, -8], [-44, -34 + n], [-20, -34 + n], [4, -9]], Color("9fe4ff"), 2.4, 0.14)   # Flügel aus Geodreieck
	for i in 4:
		_strich(c, o, s, [[-35 + i * 5, -31 + n + i * 0.5], [-32 + i * 5, -26 + n + i * 1.2]], Color("2f6a9a"), 1.4)
	_f(c, o, s, _weich([[-52, -8], [-44, -11], [-38, -11], [-38, 12], [-44, 12], [-52, 9]]), Color("ff9ab8"), 2.4, 0.26)   # Radierer
	_f(c, o, s, [[-40, -12], [-30, -12], [-30, 13], [-40, 13]], Color("d8dfee"), 2.2, 0.36)
	for x in [-37.0, -33.0]:
		_strich(c, o, s, [[x, -10], [x, 11]], Color("8a96b0"), 1.5)
	# Bücherwurm
	_rund(c, o, s, -10, -14, 9, 8, Color("8fdc5a"), 2.0)
	_rund(c, o, s, -2, -22, 11, 10.5, Color("a4ec6a"), 2.2)
	for d: float in [0.0, 1.0]:
		_rund(c, o, s, -1 + d * 9, -23, 5.0, 5.0, Color.WHITE, 2.0, 0.0)
		_punkt(c, o, s, 0.6 + d * 9, -22.6, 2.4, DUNKEL)
	_strich(c, o, s, [[-1, -15], [3, -13.6], [7, -15.4]], Color("3a7a1a"), 1.7)
	_strich(c, o, s, [[-7, -30], [-11, -38 - n * 0.3]], Color("5aa02a"), 2.2)
	_punkt(c, o, s, -11.4, -39 - n * 0.3, 2.8, farbe)
	_schal(c, o, s, -8, -11, farbe, neig)
	_f(c, o, s, [[-30, -12], [32, -11], [32, -4], [-30, -4]], farbe.lightened(0.22), 0.0, 0.1)   # Schaft
	_f(c, o, s, [[-30, -4], [32, -4], [32, 5], [-30, 5]], farbe, 0.0, 0.1)
	_f(c, o, s, [[-30, 5], [32, 5], [32, 12], [-30, 13]], farbe.darkened(0.2), 0.0, 0.1)
	c.draw_polyline(Maler.v([[-30, -12], [32, -11], [32, 12], [-30, 13], [-30, -12]], o, s), farbe.darkened(0.55), 2.6 * s, true)
	_f(c, o, s, [[32, -11], [52, -1.5], [52, 5], [32, 12], [28, 5], [31, -3]], Color("f4cc94"), 2.4, 0.2)
	_f(c, o, s, [[49, -3], [63, 2.5], [49, 6.5]], farbe.darkened(0.4), 2.0, 0.1)
	Maler.text(c, o + Vector2(-20, 5) * s, "HB", int(13 * s), Color(1, 1, 1, 0.92))
	_f(c, o, s, [[-22, 10], [-42, 30 + n], [-14, 30 + n], [10, 11]], Color("b4ecff"), 2.4, 0.14)
	for i in 4:
		_strich(c, o, s, [[-33 + i * 6, 29 + n], [-31 + i * 6, 24 + n]], Color("2f6a9a"), 1.4)


# ---------- Was vorne herausfliegt ----------

# Alle Schüsse leuchten hellblau, damit man sie nie mit den rosa Kugeln der Gegner verwechselt
static func schuss(c: CanvasItem, nr: int, o: Vector2, s := 1.0) -> void:
	var art: String = wie(nr)["schuss"]
	Maler.weich(c, o, Vector2(22, 12) * s, Color(0.5, 0.9, 1, 0.95))
	match art:
		"keks":
			_rund(c, o, s, 0, 0, 7.5, 7.5, Color("e0a860"), 1.4)
			for e in [[-2.5, -2], [2.5, -1], [0, 3]]:
				_punkt(c, o, s, e[0], e[1], 1.5, Color("5a3018"))
		"ruebe":
			_f(c, o, s, [[-8, -4], [13, 0], [-8, 4]], Color("ff9a3a"), 1.4)
			_strich(c, o, s, [[-8, 0], [-14, -2]], Color("6fe05a"), 2.6)
		"stern":
			Maler.stern(c, o, 9.5 * s, Color("2a5a9a"), 0.3)
			Maler.stern(c, o, 7.5 * s, Color("fff6a0"), 0.3)
		"banane":
			_f(c, o, s, _weich([[-11, -5], [-4, 0], [5, 0], [12, -4], [7, 5], [-4, 6]]), Color("ffe04a"), 1.4)
		"tropfen":
			_f(c, o, s, _weich([[-13, 0], [-2, -5], [8, -5], [12, 0], [8, 5], [-2, 5]]), Color("c8f4ff"), 1.4)
			_punkt(c, o, s, 5, -1.5, 2.0, Color.WHITE)
		"mond":
			_punkt(c, o, s, 1, 0, 8.5, Color("ffe98a"))
			_punkt(c, o, s, -3.5, -2, 7.0, Color("5a9ad8"))
		"note":
			_rund(c, o, s, -4, 4, 5.2, 4.0, WEISS, 1.3)
			_strich(c, o, s, [[1, 3], [1, -8], [8, -5]], WEISS, 2.4)
		"olive":
			_rund(c, o, s, 0, 0, 8, 6.8, Color("a8d048"), 1.4)
			_punkt(c, o, s, 4, 0, 2.6, Color("ff6a4a"))
		"wolle":
			for e in [[-4, 1, 5], [3, -3, 5], [4, 3, 4.6], [0, 0, 6]]:
				_punkt(c, o, s, e[0], e[1], e[2], Color.WHITE)
			Maler.bogen(c, o, Vector2(3, 3) * s, 0.3, 4.4, Color("a8b4d8"), 1.3 * s)
		"knopf":
			_rund(c, o, s, 0, 0, 7.5, 7.5, Color("ffd24a"), 1.4)
			for e in [[-2.3, -2.3], [2.3, -2.3], [-2.3, 2.3], [2.3, 2.3]]:
				_punkt(c, o, s, e[0], e[1], 1.3, DUNKEL)
		_:
			Maler.oval(c, o, Vector2(13, 3.6) * s, Color("e8fcff"))


# ---------- Was hinten herauskommt (im Menü, das Spiel malt es in ansicht.gd mit den Bildern aus bilder.gd) ----------

static func spur(c: CanvasItem, nr: int, o: Vector2, s: float, zeit: float) -> void:
	match wie(nr)["spur"]:
		"dampf":
			for i in 6:
				var t := fposmod(zeit * 0.9 + i / 6.0, 1.0)
				var q := o + Vector2(-50 - t * 62, -4 - t * 10 + sin(zeit * 3.0 + i * 2.0) * 5.0) * s
				Maler.weich(c, q, Vector2(12, 11) * (0.7 + t * 1.2) * s, Color(0.92, 0.95, 1, 0.8 * (1.0 - t)))
		"regenbogen":
			for i in 6:
				var p := []
				for k in 7:
					p.append(o + Vector2(-50 - k * 12, -7.5 + i * 3.0 + sin(zeit * 7.0 - k * 0.8) * k * 0.7) * s)
				c.draw_polyline(PackedVector2Array(p), BUNT[i], 3.3 * s, true)
		"funken":
			for i in 9:
				var t := fposmod(zeit * 1.1 + i / 9.0, 1.0)
				Maler.stern(c, o + Vector2(-46 - t * 66, sin(i * 2.4) * 15.0 * (0.4 + t)) * s, maxf(6.5 * (1.0 - t) * s, 1.0), Color(BUNT[i % 6].lightened(0.25), 1.0 - t * 0.6), zeit * 3.0 + i)
		_:
			for i in 3:
				Maler.weich(c, o + Vector2(-56 - i * 13 - sin(zeit * 30.0 + i) * 5, 0) * s, Vector2(30 - i * 5, 11 - i * 2) * s, [Color("ffe08a"), Color("ff9a3a"), Color("ff5a3a")][i])
