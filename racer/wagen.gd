extends RefCounted
# DIE VERRÜCKTEN FAHRZEUGE. Alle fahren gleich schnell (sonst wären die Bestzeiten unfair), sie sehen nur anders aus.
# Vorne ist +x, oben ist +y, rechts ist +z. Ein normales Auto ist 3,4 lang, 1,9 breit und 1,7 hoch.
#
# Ein neues Fahrzeug: eine Zeile in WAGEN und eine Funktion mit demselben Namen wie "bau". Bitte hinten anhängen!
# Räder:        auto.rad(Ort, Radius, Dicke, Farbe)     die ersten zwei lenken
# Beweglich:    auto.beweglich(Modell, Ort, Art, Takt)  Art: "fluegel", "schwanz", "dreht", "bein", "wackelt", "rollt"
# Auspuff:      auto.auspuff = [Orte]                   dort kommen die Turbo-Flammen heraus

const Bau := preload("res://bau.gd")

const WAGEN := [
	{"name": "Flitzer", "bau": "flitzer"}, {"name": "Monstertruck", "bau": "monster"}, {"name": "Badewanne", "bau": "badewanne"}, {"name": "Quietscheente", "bau": "ente"},
	{"name": "Einhorn", "bau": "einhorn"}, {"name": "Drache", "bau": "drache"}, {"name": "Hai", "bau": "hai"}, {"name": "Turbo-Schnecke", "bau": "schnecke"},
	{"name": "Hotdog", "bau": "hotdog"}, {"name": "Törtchen", "bau": "toertchen"}, {"name": "Ufo", "bau": "ufo"}, {"name": "Rennklo", "bau": "klo"}]

const GUMMI := Color("26242e")
const DUNKEL := Color("23202e")
const WEISS := Color("f6f7fc")
const GOLD := Color("ffc92f")
const BUNT := [Color("ff5a5a"), Color("ff9a3a"), Color("ffe04a"), Color("5fd65a"), Color("4aa8ff"), Color("a56bff")]


# ---------- Bausteine ----------

# Wer fährt? Overall, Arme und Helm in der eigenen Farbe. o = Mitte vom Helm
static func fahrer(b, o: Vector3, farbe: Color, hell: Color) -> void:
	var tief := farbe.darkened(0.35).lerp(Color.WHITE, 0.25)
	b.saeule(o - Vector3(0, 0.6, 0), 0.27, 0.2, 0.36, tief, 8)
	for s in [-1.0, 1.0]:
		b.kasten(o + Vector3(0.28, -0.4, s * 0.2), Vector3(0.5, 0.11, 0.11), tief, Basis(Vector3.UP, s * 0.2))
	b.saeule(o + Vector3(0.54, -0.5, 0), 0.17, 0.17, 0.05, DUNKEL, 10, Basis(Vector3.BACK, 1.1))
	b.kugel(o, Vector3(0.31, 0.3, 0.3), farbe, 7, 11)
	b.kasten(o + Vector3(0.22, 0.02, 0), Vector3(0.2, 0.15, 0.42), Color("1a1f33"))
	b.kasten(o + Vector3(0, 0.29, 0), Vector3(0.46, 0.05, 0.12), hell)


# Eine Schale aus Ringen übereinander: [[Höhe, halbe Länge, halbe Breite, Farbe], ...]. zwei = jede zweite Kachel in dieser Farbe
static func schale(b, m: Vector3, ringe: Array, ecken := 16, zwei = null) -> void:
	for i in ringe.size() - 1:
		var u: Array = ringe[i]
		var o: Array = ringe[i + 1]
		for k in ecken:
			var a := TAU * k / ecken
			var c := TAU * (k + 1) / ecken
			var p := func(r: Array, w: float) -> Vector3: return m + Vector3(cos(w) * r[1], r[0], sin(w) * r[2])
			var w := (a + c) / 2.0
			var steil := Vector3(cos(w) * (o[0] - u[0]), u[1] - o[1], sin(w) * (o[0] - u[0]))   # senkrecht zur Wand
			if steil.length() < 0.001:
				steil = Vector3.UP
			b.viereck(p.call(u, a), p.call(u, c), p.call(o, c), p.call(o, a), zwei if zwei != null and k % 2 == 0 else o[3], steil)


# Deckel oder Boden: eine flache Scheibe
static func scheibe(b, m: Vector3, lang: float, breit: float, farbe: Color, ecken := 16, oben := true) -> void:
	for k in ecken:
		var a := TAU * k / ecken
		var c := TAU * (k + 1) / ecken
		b.dreieck(m, m + Vector3(cos(a) * lang, 0, sin(a) * breit), m + Vector3(cos(c) * lang, 0, sin(c) * breit), farbe, Vector3.UP if oben else Vector3.DOWN)


# Ein Rohr von a nach b
static func rohr(b, von: Vector3, bis: Vector3, dick: float, farbe: Color, ende := -1.0, ecken := 7) -> void:
	var r := bis - von
	var d := r.normalized()
	var quer := d.cross(Vector3.BACK if absf(d.z) < 0.9 else Vector3.RIGHT).normalized()
	b.saeule(von, dick, dick if ende < 0.0 else ende, r.length(), farbe, ecken, Basis(quer, d, quer.cross(d)))


static func auge(b, o: Vector3, gross: float, blick := Vector3(1, 0, 0)) -> void:
	b.kugel(o, Vector3.ONE * gross, WEISS, 5, 9)
	b.kugel(o + blick * gross * 0.62, Vector3.ONE * gross * 0.56, Color("16141f"), 4, 8)
	b.kugel(o + blick * gross * 1.0 + Vector3(0, gross * 0.28, 0), Vector3.ONE * gross * 0.18, WEISS, 3, 5)


# ---------- Die Fahrzeuge ----------

static func monster(auto, b, farbe: Color, hell: Color) -> void:
	var tief := farbe.darkened(0.35)
	b.kasten(Vector3(0, 0.78, 0), Vector3(2.5, 0.14, 0.8), Color("4a4d5c"))
	for x in [-1.1, 1.1]:
		b.kasten(Vector3(x, 0.66, 0), Vector3(0.14, 0.14, 1.7), Color("8a90a0"))
		for s in [-1.0, 1.0]:
			rohr(b, Vector3(x, 0.66, s * 0.5), Vector3(x * 0.8, 1.05, s * 0.42), 0.07, GOLD)
	b.profil([Vector2(-1.6, 0.9), Vector2(1.6, 0.9), Vector2(1.72, 1.1), Vector2(1.6, 1.32), Vector2(0.55, 1.42), Vector2(-1.65, 1.4)], 1.24, farbe, 1.16)
	b.kasten(Vector3(-0.3, 1.42, 0), Vector3(1.0, 0.06, 0.8), DUNKEL)
	b.profil([Vector2(0.28, 1.4), Vector2(0.5, 1.4), Vector2(0.16, 1.74), Vector2(0.08, 1.74)], 0.9, Color("9fdcf4"), 0.74)
	# Monstergesicht: Glubschaugen, Hörner und ein Maul voller Zähne
	for s in [-1.0, 1.0]:
		auge(b, Vector3(1.18, 1.5, s * 0.34), 0.24, Vector3(0.95, 0.1, 0))
		rohr(b, Vector3(0.78, 1.42, s * 0.5), Vector3(0.66, 1.86, s * 0.74), 0.11, WEISS, 0.0)
		rohr(b, Vector3(-1.05, 1.3, s * 0.62), Vector3(-1.12, 1.98, s * 0.7), 0.09, Color("b8bece"))
		b.kasten(Vector3(-1.66, 1.16, s * 0.42), Vector3(0.06, 0.16, 0.24), Color("ff2a2a"))
		b.kasten(Vector3(0, 1.16, s * 0.61), Vector3(1.7, 0.1, 0.05), hell)
	b.kasten(Vector3(1.66, 1.04, 0), Vector3(0.12, 0.26, 1.02), Color("5a1020"))
	for i in 6:
		var z := -0.42 + i * 0.168
		b.saeule(Vector3(1.72, 1.17, z), 0.075, 0.0, 0.15, WEISS, 5, Basis(Vector3.RIGHT, PI))
		b.saeule(Vector3(1.72, 0.92, z + 0.08), 0.065, 0.0, 0.12, WEISS, 5)
	b.kasten(Vector3(-1.45, 1.52, 0), Vector3(0.34, 0.2, 1.0), tief)
	fahrer(b, Vector3(-0.38, 1.98, 0), farbe, hell)
	auto.auspuff = [Vector3(-1.7, 0.95, -0.4), Vector3(-1.7, 0.95, 0.4)]
	for x in [1.12, -1.12]:
		for s in [-1.0, 1.0]:
			auto.rad(Vector3(x, 0.6, s * 0.92), 0.6, 0.54, farbe)


static func badewanne(auto, b, farbe: Color, hell: Color) -> void:
	schale(b, Vector3.ZERO, [[0.36, 0.95, 0.42, farbe.darkened(0.2)], [0.5, 1.3, 0.62, farbe.darkened(0.1)], [0.8, 1.52, 0.76, farbe], [1.06, 1.62, 0.84, farbe], [1.12, 1.76, 0.97, WEISS], [1.2, 1.74, 0.95, WEISS], [1.2, 1.5, 0.74, WEISS], [1.0, 1.44, 0.7, WEISS]], 20)
	scheibe(b, Vector3(0, 0.36, 0), 0.95, 0.42, farbe.darkened(0.3), 20, false)
	scheibe(b, Vector3(0, 1.08, 0), 1.46, 0.71, Color("8fdcff"), 20)
	var z := RandomNumberGenerator.new()
	z.seed = 4
	for i in 26:   # Schaum
		var w := z.randf() * TAU
		var r := z.randf_range(0.55, 0.95)
		var g := z.randf_range(0.13, 0.26)
		b.kugel(Vector3(cos(w) * r * 1.3, 1.14 + g * 0.3, sin(w) * r * 0.6), Vector3.ONE * g, Color.WHITE.lerp(Color("cfeeff"), z.randf()), 4, 7)
	# Wasserhahn vorne, Dusche hinten, Füße aus Gold
	rohr(b, Vector3(1.62, 1.18, 0), Vector3(1.62, 1.6, 0), 0.07, GOLD)
	rohr(b, Vector3(1.62, 1.58, 0), Vector3(1.24, 1.58, 0), 0.07, GOLD)
	rohr(b, Vector3(1.26, 1.6, 0), Vector3(1.26, 1.44, 0), 0.08, GOLD)
	for s in [-1.0, 1.0]:
		b.kugel(Vector3(1.62, 1.34, s * 0.24), Vector3(0.1, 0.1, 0.1), Color("4aa8ff") if s > 0.0 else Color("ff4a4a"), 4, 7)
		b.kasten(Vector3(-1.42, 0.92, s * 0.36), Vector3(0.14, 0.12, 0.2), Color("ff2a2a"))
	rohr(b, Vector3(-1.62, 1.1, 0), Vector3(-1.62, 2.2, 0), 0.05, GOLD)
	rohr(b, Vector3(-1.62, 2.18, 0), Vector3(-1.1, 2.24, 0), 0.05, GOLD)
	b.saeule(Vector3(-1.1, 2.1, 0), 0.2, 0.07, 0.14, GOLD, 10)
	# Eine kleine Ente schwimmt mit
	b.kugel(Vector3(0.75, 1.28, 0.26), Vector3(0.18, 0.13, 0.14), Color("ffd92f"), 5, 8)
	b.kugel(Vector3(0.86, 1.46, 0.26), Vector3.ONE * 0.11, Color("ffd92f"), 5, 8)
	b.kasten(Vector3(0.98, 1.45, 0.26), Vector3(0.1, 0.04, 0.1), Color("ff7a1f"))
	fahrer(b, Vector3(-0.45, 1.66, 0), farbe, hell)
	auto.auspuff = [Vector3(-1.72, 0.7, -0.26), Vector3(-1.72, 0.7, 0.26)]
	auto.mitgift = "blasen"
	for x in [0.95, -0.95]:
		for s in [-1.0, 1.0]:
			auto.rad(Vector3(x, 0.32, s * 0.66), 0.32, 0.24, GOLD)


static func ente(auto, b, farbe: Color, hell: Color) -> void:
	b.kugel(Vector3(-0.1, 0.86, 0), Vector3(1.42, 0.62, 0.86), farbe, 8, 14)
	b.kugel(Vector3(0.02, 0.62, 0), Vector3(1.2, 0.42, 0.78), farbe.lightened(0.25), 6, 14)
	rohr(b, Vector3(-1.1, 1.0, 0), Vector3(-1.72, 1.5, 0), 0.36, farbe, 0.05, 8)
	rohr(b, Vector3(0.82, 1.1, 0), Vector3(1.0, 1.5, 0), 0.42, farbe, 0.36, 10)
	b.kugel(Vector3(1.02, 1.62, 0), Vector3(0.5, 0.46, 0.47), farbe, 8, 13)
	b.kugel(Vector3(1.54, 1.6, 0), Vector3(0.3, 0.09, 0.27), Color("ff8a1f"), 5, 10)
	b.kugel(Vector3(1.48, 1.5, 0), Vector3(0.24, 0.07, 0.22), Color("e8641a"), 5, 10)
	for s in [-1.0, 1.0]:
		auge(b, Vector3(1.3, 1.78, s * 0.24), 0.13, Vector3(0.8, 0.05, s * 0.5))
		b.kasten(Vector3(-1.36, 0.86, s * 0.34), Vector3(0.1, 0.13, 0.2), Color("ff2a2a"))
	for i in 3:   # ein paar Federn auf dem Kopf
		rohr(b, Vector3(0.9, 2.02, 0), Vector3(0.72 - i * 0.12, 2.26 - i * 0.05, (i - 1) * 0.12), 0.05, farbe.darkened(0.15), 0.0, 5)
	b.kasten(Vector3(-0.42, 1.4, 0), Vector3(0.8, 0.1, 0.66), DUNKEL)
	fahrer(b, Vector3(-0.45, 1.98, 0), farbe if hell == Color.WHITE else Color("ff4a3a"), hell)
	for s in [-1.0, 1.0]:
		var f = Bau.new()
		f.kugel(Vector3(-0.32, 0, s * 0.06), Vector3(0.62, 0.3, 0.1), farbe.darkened(0.12), 6, 10)
		f.kugel(Vector3(-0.62, 0.08, s * 0.07), Vector3(0.36, 0.17, 0.08), farbe.darkened(0.2), 5, 8)
		auto.beweglich(f.fertig(), Vector3(0.2, 1.0, s * 0.82), "fluegel", s * 0.6)
	auto.auspuff = [Vector3(-1.5, 0.6, -0.2), Vector3(-1.5, 0.6, 0.2)]
	auto.hopp = 0.10
	for x in [0.85, -0.85]:
		for s in [-1.0, 1.0]:
			auto.rad(Vector3(x, 0.33, s * 0.74), 0.33, 0.28, Color("ff8a1f"))


static func einhorn(auto, b, farbe: Color, hell: Color) -> void:
	var fell := farbe.lerp(Color.WHITE, 0.78) if hell == Color.WHITE else Color("ffe6f4")
	b.kugel(Vector3(-0.15, 1.06, 0), Vector3(1.12, 0.46, 0.46), fell, 8, 13)
	rohr(b, Vector3(0.62, 1.1, 0), Vector3(1.1, 1.72, 0), 0.32, fell, 0.2, 9)
	b.kugel(Vector3(1.24, 1.8, 0), Vector3(0.36, 0.25, 0.21), fell, 7, 11)
	b.kugel(Vector3(1.52, 1.7, 0), Vector3(0.2, 0.17, 0.17), farbe.lerp(Color("ffc0d8"), 0.6), 6, 10)
	rohr(b, Vector3(1.32, 1.98, 0), Vector3(1.62, 2.44, 0), 0.085, GOLD, 0.0, 7)
	for s in [-1.0, 1.0]:
		rohr(b, Vector3(1.1, 1.96, s * 0.13), Vector3(1.05, 2.22, s * 0.18), 0.08, fell.darkened(0.05), 0.0, 5)
		auge(b, Vector3(1.38, 1.86, s * 0.17), 0.075, Vector3(0.5, 0, s * 0.8))
		b.kasten(Vector3(-0.3, 1.18, s * 0.45), Vector3(0.66, 0.42, 0.06), farbe)   # Satteldecke
	b.kasten(Vector3(-0.32, 1.5, 0), Vector3(0.7, 0.12, 0.6), farbe.darkened(0.2))
	for i in 8:   # Regenbogenmähne
		var t := i / 7.0
		b.kugel(Vector3(lerpf(1.18, 0.42, t), lerpf(2.08, 1.36, t), sin(i * 2.4) * 0.05), Vector3(0.17, 0.15, 0.12), BUNT[i % 6], 4, 7)
	fahrer(b, Vector3(-0.36, 2.06, 0), farbe, hell)
	var schweif = Bau.new()
	for i in 6:
		rohr(schweif, Vector3(0, 0.05, (i - 2.5) * 0.035), Vector3(-0.72 - (i % 3) * 0.12, -0.42 + (i % 2) * 0.1, (i - 2.5) * 0.12), 0.09, BUNT[i], 0.02, 5)
	auto.beweglich(schweif.fertig(), Vector3(-1.2, 1.24, 0), "schwanz", 0.5)
	for x in [0.62, -0.92]:   # galoppierende Beine
		for s in [-1.0, 1.0]:
			var f = Bau.new()
			rohr(f, Vector3.ZERO, Vector3(0.03, -0.72, 0), 0.15, fell, 0.09, 7)
			f.saeule(Vector3(0.03, -0.92, 0), 0.13, 0.1, 0.22, GOLD, 8)
			auto.beweglich(f.fertig(), Vector3(x, 0.98, s * 0.26), "bein", (0.0 if x > 0.0 else PI) + s * 0.45)
	auto.auspuff = [Vector3(-1.4, 0.75, -0.12), Vector3(-1.4, 0.75, 0.12)]
	auto.hopp = 0.24
	auto.mitgift = "regenbogen"


static func drache(auto, b, farbe: Color, hell: Color) -> void:
	var bauch := farbe.lerp(Color("fff0b0"), 0.7)
	b.kugel(Vector3(-0.1, 0.84, 0), Vector3(1.3, 0.5, 0.56), farbe, 8, 13)
	b.kugel(Vector3(0.0, 0.7, 0), Vector3(1.12, 0.42, 0.5), bauch, 6, 13)
	rohr(b, Vector3(0.8, 0.95, 0), Vector3(1.25, 1.42, 0), 0.34, farbe, 0.24, 9)
	b.kugel(Vector3(1.32, 1.52, 0), Vector3(0.4, 0.29, 0.31), farbe, 7, 11)
	b.kugel(Vector3(1.66, 1.42, 0), Vector3(0.34, 0.18, 0.24), farbe.lightened(0.1), 6, 10)
	b.kugel(Vector3(1.62, 1.29, 0), Vector3(0.28, 0.08, 0.2), bauch, 5, 10)
	for s in [-1.0, 1.0]:
		b.kugel(Vector3(1.92, 1.52, s * 0.09), Vector3(0.05, 0.05, 0.05), DUNKEL, 3, 6)
		auge(b, Vector3(1.44, 1.72, s * 0.19), 0.12, Vector3(0.8, 0.05, s * 0.4))
		rohr(b, Vector3(1.16, 1.72, s * 0.17), Vector3(0.88, 2.06, s * 0.27), 0.08, Color("fff2d0"), 0.0, 6)
		for i in 2:
			b.saeule(Vector3(1.72 + i * 0.13, 1.33, s * 0.16), 0.035, 0.0, 0.1, WEISS, 4, Basis(Vector3.RIGHT, PI))
	for i in 5:   # Zacken auf dem Rücken
		var x: float = [0.86, 0.5, -0.92, -1.14, -1.34][i]
		rohr(b, Vector3(x, [1.2, 1.26, 1.18, 1.08, 0.98][i], 0), Vector3(x - 0.14, [1.62, 1.58, 1.62, 1.46, 1.3][i], 0), 0.13, hell if hell != Color.WHITE else Color("ffb52f"), 0.0, 4)
	b.kasten(Vector3(-0.32, 1.32, 0), Vector3(0.72, 0.1, 0.6), DUNKEL)
	fahrer(b, Vector3(-0.38, 1.88, 0), farbe, hell)
	var schwanz = Bau.new()
	rohr(schwanz, Vector3(0.1, 0, 0), Vector3(-0.5, -0.06, 0), 0.26, farbe, 0.16, 8)
	rohr(schwanz, Vector3(-0.48, -0.06, 0), Vector3(-1.0, 0.14, 0), 0.16, farbe, 0.07, 8)
	schwanz.profil([Vector2(-0.94, 0.02), Vector2(-1.0, 0.34), Vector2(-1.36, 0.22), Vector2(-1.18, -0.02)], 0.1, Color("ffb52f"))
	auto.beweglich(schwanz.fertig(), Vector3(-1.2, 0.86, 0), "schwanz", 0.38)
	for s in [-1.0, 1.0]:
		var f = Bau.new()
		var a := Vector3(0.34, 0.0, 0)
		var spitze := Vector3(0.12, 0.62, s * 1.0)
		for i in 3:
			var c := Vector3(-0.36 - i * 0.22, 0.42 - i * 0.24, s * (0.86 - i * 0.3))
			f.dreieck(a, spitze, c, bauch if i % 2 else farbe.lightened(0.18), Vector3(0, 1, -s))
			f.dreieck(a + Vector3(0, -0.01, 0), spitze + Vector3(0, -0.01, 0), c + Vector3(0, -0.01, 0), farbe.darkened(0.2), Vector3(0, -1, s))
			spitze = c
		rohr(f, a, Vector3(0.12, 0.64, s * 1.02), 0.06, farbe.darkened(0.25), 0.03, 5)
		auto.beweglich(f.fertig(), Vector3(-0.1, 1.12, s * 0.42), "fluegel", s * 1.0)
	auto.auspuff = [Vector3(-1.5, 0.55, -0.3), Vector3(-1.5, 0.55, 0.3)]
	for x in [0.85, -0.85]:
		for s in [-1.0, 1.0]:
			auto.rad(Vector3(x, 0.34, s * 0.7), 0.34, 0.3, Color("ffb52f"))


static func hai(auto, b, farbe: Color, hell: Color) -> void:
	var haut := farbe.lerp(Color("7f93a8"), 0.25)
	b.kugel(Vector3(0.1, 0.86, 0), Vector3(1.72, 0.54, 0.62), haut, 9, 14)
	b.kugel(Vector3(0.16, 0.68, 0), Vector3(1.55, 0.42, 0.56), WEISS, 7, 14)
	b.profil([Vector2(-0.62, 1.28), Vector2(-1.12, 1.1), Vector2(-1.3, 1.98), Vector2(-1.1, 1.94)], 0.13, haut.darkened(0.15), 0.05)   # Rückenflosse
	b.kugel(Vector3(1.3, 0.66, 0), Vector3(0.42, 0.13, 0.42), Color("7a1028"), 5, 12)   # Maul
	for i in 9:
		var w := -1.15 + i * 2.3 / 8.0
		var o := Vector3(1.3 + cos(w) * 0.4, 0.75, sin(w) * 0.42)
		b.saeule(o, 0.055, 0.0, 0.15, WEISS, 4, Basis(Vector3.RIGHT, PI))
		b.saeule(o - Vector3(0.02, 0.2, 0), 0.05, 0.0, 0.12, WEISS, 4)
	for s in [-1.0, 1.0]:
		auge(b, Vector3(1.12, 1.16, s * 0.36), 0.14, Vector3(0.75, 0.05, s * 0.45))
		b.kasten(Vector3(1.1, 1.32, s * 0.36), Vector3(0.3, 0.05, 0.24), haut.darkened(0.3), Basis(Vector3.BACK, -0.45))   # grimmige Brauen
		for i in 3:
			b.kasten(Vector3(0.52 - i * 0.12, 0.92, s * 0.6), Vector3(0.035, 0.26, 0.05), haut.darkened(0.4), Basis(Vector3.BACK, 0.25))
		b.viereck(Vector3(0.35, 0.72, s * 0.52), Vector3(-0.15, 0.72, s * 0.52), Vector3(-0.5, 0.52, s * 1.2), Vector3(-0.25, 0.54, s * 1.2), haut.darkened(0.12), Vector3.UP)
		b.viereck(Vector3(0.35, 0.68, s * 0.52), Vector3(-0.15, 0.68, s * 0.52), Vector3(-0.5, 0.49, s * 1.2), Vector3(-0.25, 0.51, s * 1.2), haut.darkened(0.3), Vector3.DOWN)
	b.kasten(Vector3(-0.2, 1.33, 0), Vector3(0.84, 0.1, 0.62), DUNKEL)
	fahrer(b, Vector3(-0.28, 1.9, 0), farbe, hell)
	var f = Bau.new()
	f.kugel(Vector3(-0.1, 0, 0), Vector3(0.5, 0.2, 0.17), haut, 6, 9)
	f.profil([Vector2(-0.35, 0.02), Vector2(-0.82, 0.78), Vector2(-0.98, 0.76), Vector2(-0.74, 0.0), Vector2(-0.94, -0.42), Vector2(-0.8, -0.44)], 0.1, haut.darkened(0.15))
	auto.beweglich(f.fertig(), Vector3(-1.42, 0.92, 0), "schwanz", 0.55)
	auto.auspuff = [Vector3(-1.4, 0.6, -0.34), Vector3(-1.4, 0.6, 0.34)]
	for x in [0.9, -0.9]:
		for s in [-1.0, 1.0]:
			auto.rad(Vector3(x, 0.34, s * 0.72), 0.34, 0.3, haut)


static func schnecke(auto, b, farbe: Color, hell: Color) -> void:
	var haut := Color("ffd9a0")
	b.kugel(Vector3(0, 0.44, 0), Vector3(1.72, 0.27, 0.46), haut, 6, 14)
	rohr(b, Vector3(1.1, 0.46, 0), Vector3(1.4, 1.14, 0), 0.34, haut, 0.28, 10)
	b.kugel(Vector3(1.42, 1.2, 0), Vector3(0.34, 0.31, 0.33), haut, 7, 11)
	b.kasten(Vector3(1.72, 1.08, 0), Vector3(0.05, 0.05, 0.28), Color("a03a3a"))
	for s in [-1.0, 1.0]:
		b.kugel(Vector3(1.66, 1.16, s * 0.24), Vector3(0.07, 0.07, 0.08), Color("ff9a8a"), 4, 7)
	# Das Haus: Scheiben, die zur Mitte dicker werden, mit einer Spirale darauf
	b.kugel(Vector3(-0.62, 1.12, 0), Vector3(0.84, 0.82, 0.5), farbe, 9, 15)
	for s in [-1.0, 1.0]:
		var alt := Vector3.ZERO
		for i in 23:
			var t := i / 22.0
			var w := t * TAU * 2.1 + 0.6
			var r := lerpf(0.06, 0.66, t)
			var o := Vector3(-0.62 + cos(w) * r, 1.12 + sin(w) * r, s * (0.53 * sqrt(maxf(1.0 - pow(r / 0.84, 2.0), 0.0)) + 0.0))
			if i > 0:
				rohr(b, alt, o, 0.055, hell, -1.0, 5)
			alt = o
	b.kasten(Vector3(0.36, 0.74, 0), Vector3(0.7, 0.14, 0.6), DUNKEL)
	fahrer(b, Vector3(0.36, 1.42, 0), farbe, hell)
	for s in [-1.0, 1.0]:   # Augen auf wackelnden Stielen
		var f = Bau.new()
		rohr(f, Vector3.ZERO, Vector3(0.06, 0.5, s * 0.05), 0.065, haut, 0.05, 7)
		auge(f, Vector3(0.08, 0.6, s * 0.05), 0.15)
		auto.beweglich(f.fertig(), Vector3(1.4, 1.42, s * 0.16), "wackelt", s)
		rohr(b, Vector3(-1.2, 0.62, s * 0.3), Vector3(-1.72, 0.66, s * 0.3), 0.15, Color("b8bece"), 0.2, 9)   # zwei Raketen
	auto.auspuff = [Vector3(-1.78, 0.66, -0.3), Vector3(-1.78, 0.66, 0.3)]
	auto.mitgift = "schleim"
	for x in [0.95, -0.95]:
		for s in [-1.0, 1.0]:
			auto.rad(Vector3(x, 0.3, s * 0.6), 0.3, 0.24, farbe)


static func hotdog(auto, b, farbe: Color, hell: Color) -> void:
	schale(b, Vector3.ZERO, [[0.42, 1.35, 0.6, farbe.darkened(0.2)], [0.86, 1.62, 0.9, farbe]], 16, hell)   # die Pappschale in der eigenen Farbe
	scheibe(b, Vector3(0, 0.42, 0), 1.35, 0.6, farbe.darkened(0.3), 16, false)
	for s in [-1.0, 1.0]:
		b.kugel(Vector3(0, 0.88, s * 0.42), Vector3(1.6, 0.44, 0.42), Color("e8a24a"), 8, 14)
		for i in 9:   # Sesam
			var x := -1.1 + i * 0.27
			var dz := 0.06 + 0.13 * sin(i * 2.1)
			b.kugel(Vector3(x, 0.89 + 0.44 * sqrt(1.0 - pow(x / 1.6, 2.0) - pow(dz / 0.42, 2.0)), s * (0.42 + dz)), Vector3(0.07, 0.035, 0.045), Color("fff4d8"), 3, 5)
	b.kugel(Vector3(0, 1.06, 0), Vector3(1.92, 0.33, 0.31), Color("c8452f"), 8, 14)
	for s in [-1.0, 1.0]:
		b.kugel(Vector3(s * 1.86, 1.06, 0), Vector3(0.12, 0.12, 0.12), Color("8a2a1c"), 4, 7)
	var alt := Vector3.ZERO
	for i in 15:   # Senf im Zickzack
		var x := -1.5 + i * 0.215
		var o := Vector3(x, 1.06 + 0.33 * sqrt(maxf(1.0 - pow(x / 1.92, 2.0), 0.0)) + 0.02, 0.15 if i % 2 else -0.15)
		if i > 0 and (x < -0.95 or x > 0.35):
			rohr(b, alt, o, 0.06, Color("ffd21f"), -1.0, 5)
		alt = o
	auge(b, Vector3(1.5, 1.34, -0.17), 0.13, Vector3(0.85, 0.05, -0.1))
	auge(b, Vector3(1.5, 1.34, 0.17), 0.13, Vector3(0.85, 0.05, 0.1))
	b.kasten(Vector3(-0.3, 1.4, 0), Vector3(0.8, 0.1, 0.5), DUNKEL)
	fahrer(b, Vector3(-0.38, 1.98, 0), farbe, hell)
	auto.auspuff = [Vector3(-1.6, 0.62, -0.26), Vector3(-1.6, 0.62, 0.26)]
	for x in [1.0, -1.0]:
		for s in [-1.0, 1.0]:
			auto.rad(Vector3(x, 0.36, s * 0.86), 0.36, 0.3, farbe)


static func toertchen(auto, b, farbe: Color, hell: Color) -> void:
	schale(b, Vector3.ZERO, [[0.3, 0.98, 0.66, farbe], [1.0, 1.36, 0.94, farbe]], 24, farbe.lerp(Color.WHITE, 0.55))
	scheibe(b, Vector3(0, 0.3, 0), 0.98, 0.66, farbe.darkened(0.3), 24, false)
	var creme := farbe.lerp(Color("fff4e8"), 0.72) if hell == Color.WHITE else Color("ffd0e4")
	b.kugel(Vector3(0, 1.1, 0), Vector3(1.5, 0.3, 1.04), creme, 6, 16)
	b.kugel(Vector3(-0.05, 1.36, 0), Vector3(1.16, 0.28, 0.8), creme.lightened(0.1), 6, 15)
	var z := RandomNumberGenerator.new()
	z.seed = 7
	for i in 30:   # bunte Streusel
		var w := z.randf() * TAU
		var o := Vector3(cos(w) * 1.33, 1.24 + z.randf_range(-0.05, 0.05), sin(w) * 0.92)
		b.kasten(o, Vector3(0.17, 0.05, 0.05), BUNT[i % 6], Basis(Vector3.UP, z.randf() * PI))
	b.kugel(Vector3(1.0, 1.62, 0), Vector3(0.23, 0.22, 0.23), Color("e01f3a"), 7, 10)   # Kirsche als Kühlerfigur
	rohr(b, Vector3(1.0, 1.8, 0), Vector3(0.9, 2.12, 0.06), 0.025, Color("4a7a2a"), -1.0, 5)
	for s in [-1.0, 1.0]:   # brennende Kerzen hinten
		rohr(b, Vector3(-0.95, 1.4, s * 0.42), Vector3(-0.95, 1.94, s * 0.42), 0.06, WEISS, -1.0, 7)
		for i in 3:
			b.saeule(Vector3(-0.95, 1.46 + i * 0.17, s * 0.42), 0.066, 0.066, 0.07, Color("ff5a7a"), 7)
		var f = Bau.new()
		f.saeule(Vector3(0, -0.02, 0), 0.075, 0.0, 0.26, Color("ffb52f"), 6)
		auto.beweglich(f.fertig(), Vector3(-0.95, 1.97, s * 0.42), "wackelt", s * 2.0, true)
	fahrer(b, Vector3(-0.1, 2.0, 0), farbe, hell)
	auto.auspuff = [Vector3(-1.35, 0.72, -0.26), Vector3(-1.35, 0.72, 0.26)]
	for x in [0.86, -0.86]:
		for s in [-1.0, 1.0]:
			auto.rad(Vector3(x, 0.34, s * 0.82), 0.34, 0.28, Color("ff8fc0"))


static func ufo(auto, b, farbe: Color, hell: Color) -> void:
	schale(b, Vector3(0, 0.42, 0), [[0.0, 0.5, 0.42, Color("6a7086")], [0.12, 0.95, 0.78, Color("9aa2ba")], [0.34, 1.72, 1.2, farbe.darkened(0.25)], [0.44, 1.78, 1.25, hell], [0.52, 1.68, 1.17, farbe], [0.74, 0.92, 0.72, farbe.lightened(0.12)], [0.8, 0.86, 0.66, Color("c8cedd")]], 22)
	scheibe(b, Vector3(0, 0.42, 0), 0.5, 0.42, Color("aef4ff"), 22, false)
	scheibe(b, Vector3(0, 1.2, 0), 0.86, 0.66, DUNKEL, 22)
	fahrer(b, Vector3(-0.1, 1.76, 0), farbe, hell)
	for s in [-1.0, 1.0]:   # Fühler mit Kugeln
		rohr(b, Vector3(-0.1, 2.02, s * 0.1), Vector3(-0.2, 2.42, s * 0.26), 0.025, Color("c8cedd"), -1.0, 5)
		b.kugel(Vector3(-0.2, 2.46, s * 0.26), Vector3.ONE * 0.085, Color("8dff6a"), 5, 8)
	var kuppel = Bau.new()
	kuppel.kugel(Vector3.ZERO, Vector3(0.86, 0.98, 0.68), Color(0.66, 0.93, 1.0, 0.26), 9, 16)
	auto.beweglich(kuppel.fertig(), Vector3(0, 1.22, 0), "glas", 0.0)
	var lichter = Bau.new()
	for i in 12:
		var w := TAU * i / 12.0
		lichter.kugel(Vector3(cos(w), 0, sin(w)), Vector3(0.065, 0.1, 0.065), BUNT[i % 6], 4, 7)
	auto.beweglich(lichter.fertig(), Vector3(0, 0.88, 0), "lichter", 0.0, true)
	var strahl = Bau.new()
	schale(strahl, Vector3.ZERO, [[-0.42, 1.0, 0.8, Color(0.5, 1.0, 0.9, 0.0)], [0.0, 0.46, 0.38, Color(0.5, 1.0, 0.9, 0.55)]], 18)
	auto.beweglich(strahl.fertig(), Vector3(0, 0.42, 0), "glas", 0.0)
	auto.auspuff = [Vector3(-1.75, 0.8, -0.3), Vector3(-1.75, 0.8, 0.3)]
	auto.schwebt = 0.16


static func klo(auto, b, farbe: Color, hell: Color) -> void:
	schale(b, Vector3(0.2, 0, 0), [[0.34, 0.62, 0.46, Color("d8dce8")], [0.6, 0.5, 0.38, WEISS], [0.86, 0.88, 0.6, WEISS], [1.08, 1.02, 0.7, WEISS]], 18)
	scheibe(b, Vector3(0.2, 0.34, 0), 0.62, 0.46, Color("a8aebe"), 18, false)
	schale(b, Vector3(0.2, 0, 0), [[1.08, 1.08, 0.75, farbe], [1.18, 1.08, 0.75, farbe], [1.18, 0.7, 0.45, farbe.lightened(0.1)], [1.04, 0.68, 0.43, farbe.darkened(0.2)]], 18)   # Brille
	scheibe(b, Vector3(0.2, 1.06, 0), 0.72, 0.47, Color("6fd0ff"), 18)
	b.kasten(Vector3(-1.12, 1.2, 0), Vector3(0.5, 0.92, 1.24), WEISS)   # Spülkasten
	b.kasten(Vector3(-1.12, 1.71, 0), Vector3(0.6, 0.12, 1.36), farbe)
	b.kasten(Vector3(-1.12, 1.81, 0), Vector3(0.22, 0.08, 0.3), Color("c8cedd"))
	b.kasten(Vector3(-0.98, 0.58, 0), Vector3(0.9, 0.4, 0.8), Color("d8dce8"))
	b.kasten(Vector3(-1.38, 1.24, 0), Vector3(0.03, 0.34, 0.62), hell if hell != Color.WHITE else farbe)   # Startnummer
	b.kasten(Vector3(-1.4, 1.24, -0.12), Vector3(0.03, 0.22, 0.07), DUNKEL if hell == Color.WHITE else WEISS)
	b.kasten(Vector3(-1.4, 1.24, 0.12), Vector3(0.03, 0.22, 0.07), DUNKEL if hell == Color.WHITE else WEISS)
	for s in [-1.0, 1.0]:
		b.kasten(Vector3(-1.38, 0.86, s * 0.46), Vector3(0.05, 0.14, 0.2), Color("ff2a2a"))
		b.kugel(Vector3(1.16, 0.9, s * 0.36), Vector3(0.12, 0.13, 0.13), Color("fffbe0"), 5, 8)
	rohr(b, Vector3(0.95, 1.12, -0.72), Vector3(0.4, 1.9, -0.86), 0.04, Color("c98a4a"))   # Pömpel
	b.saeule(Vector3(1.0, 1.0, -0.7), 0.21, 0.09, 0.2, Color("d8402f"), 10, Basis(Vector3.BACK, 0.6))
	fahrer(b, Vector3(-0.12, 1.92, 0), farbe, hell)
	var rolle = Bau.new()   # die Klorolle dreht sich mit
	var quer := Basis(Vector3.RIGHT, PI / 2.0)
	rolle.saeule(Vector3(0, 0, -0.16), 0.24, 0.24, 0.32, WEISS, 14, quer)
	rolle.saeule(Vector3(0, 0, -0.17), 0.09, 0.09, 0.34, Color("b88a5a"), 8, quer)
	rolle.kasten(Vector3(0.24, 0.02, 0), Vector3(0.03, 0.2, 0.3), Color("dfe4f0"))
	auto.beweglich(rolle.fertig(), Vector3(-0.4, 1.3, 0.94), "rollt", 0.0)
	rohr(b, Vector3(-0.86, 1.3, 0.6), Vector3(-0.4, 1.3, 0.78), 0.04, Color("c8cedd"))
	var fahne = Bau.new()   # und ihr Papier flattert hinterher
	for i in 5:
		var x := -0.05 - i * 0.24
		fahne.viereck(Vector3(x, sin(i * 1.3) * 0.07, -0.13), Vector3(x - 0.24, sin((i + 1) * 1.3) * 0.07, -0.13), Vector3(x - 0.24, sin((i + 1) * 1.3) * 0.07, 0.13), Vector3(x, sin(i * 1.3) * 0.07, 0.13), WEISS if i % 2 else Color("e4e8f4"), Vector3.UP)
		fahne.viereck(Vector3(x, sin(i * 1.3) * 0.07 - 0.01, -0.13), Vector3(x - 0.24, sin((i + 1) * 1.3) * 0.07 - 0.01, -0.13), Vector3(x - 0.24, sin((i + 1) * 1.3) * 0.07 - 0.01, 0.13), Vector3(x, sin(i * 1.3) * 0.07 - 0.01, 0.13), Color("d0d6e6"), Vector3.DOWN)
	auto.beweglich(fahne.fertig(), Vector3(-0.5, 1.52, 0.94), "schwanz", 0.3)
	auto.auspuff = [Vector3(-1.45, 0.52, -0.24), Vector3(-1.45, 0.52, 0.24)]
	for x in [0.85, -0.95]:
		for s in [-1.0, 1.0]:
			auto.rad(Vector3(x, 0.36, s * 0.78), 0.36, 0.3, farbe)
