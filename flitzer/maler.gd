extends RefCounted
# Malt Schiffe, Gegner, Bosse und Effekte. Das meiste davon wird beim Start einmal auf ein großes Bild gemalt (bilder.gd).

# ================================================================
#  HIER DARFST DU AUSPROBIEREN! Die Farben der Schiffe
# ================================================================
const FARBEN := [Color("ff5f7a"), Color("ffb02a"), Color("5fd86a"), Color("4fb4ff"), Color("b07aff"),
	Color("ff8fd0"), Color("3fd8c8"), Color("ffe04a"), Color("ff7a3a"), Color("c8d4e8")]
# ================================================================
const DUNKEL := Color("14122e")


# Text mit dickem Rand
static func text(ci: CanvasItem, ort: Vector2, t: String, groesse: int, farbe := Color.WHITE, breite := 0.0, rand := DUNKEL) -> void:
	var schrift := ThemeDB.fallback_font
	while breite > 0.0 and groesse > 12 and schrift.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse).x > breite - 6.0:
		groesse -= 1   # lieber etwas kleiner als abgeschnitten
	var links := ort - Vector2(breite / 2.0, 0)
	var wie := HORIZONTAL_ALIGNMENT_CENTER if breite > 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	var b := breite if breite > 0.0 else -1.0
	ci.draw_string_outline(schrift, links, t, wie, b, groesse, maxi(int(groesse * 0.26), 5), Color(rand, farbe.a))
	ci.draw_string(schrift, links, t, wie, b, groesse, farbe)


static var _kreis := PackedVector2Array()

static func oval(ci: CanvasItem, m: Vector2, r: Vector2, farbe: Color) -> void:
	if maxf(r.x, r.y) < 50.0:
		ci.draw_texture_rect(_bild("scheibe"), Rect2(m - r, r * 2.0), false, farbe)
		return
	if _kreis.is_empty():
		_kreis = ovalform(Vector2.ZERO, Vector2.ONE, 64)
	_hin(ci, m, r)
	ci.draw_colored_polygon(_kreis, farbe)
	ci.draw_set_transform_matrix(grund)


static func r(ci: CanvasItem, x: float, y: float, b: float, h: float, farbe: Color) -> void:
	ci.draw_rect(Rect2(x, y, b, h), farbe)


# =================================================================
#  BAUSTEINE: weiche Formen mit Licht und Schatten, Arme, Hände
# =================================================================

# Kreise einzeln auszurechnen kostet viel Zeit. Darum gibt es vier fertige kleine Bilder, die beim Malen
# nur noch gestreckt und eingefärbt werden: "weich" (Schein), "scheibe", "kugel" (mit Licht), "ring".
static var _bilder := {}

static func _bild(name: String) -> Texture2D:
	if not _bilder.has(name):
		var g := 64
		var b := Image.create(g, g, true, Image.FORMAT_RGBA8)
		for y in g:
			for x in g:
				var m := Vector2(x + 0.5, y + 0.5) / g * 2.0 - Vector2.ONE
				var d := m.length()
				var hell := 1.0
				var a := clampf((1.0 - d) * g / 2.6, 0.0, 1.0)   # weiche Kante
				match name:
					"weich":
						a = pow(clampf(1.0 - d, 0.0, 1.0), 1.5)
					"kugel":
						hell = clampf(0.93 - (m.x * 0.4 + m.y * 0.6) * 0.22, 0.0, 1.0)
					"ring":
						a = minf(a, clampf((d - 0.7) * g / 2.6, 0.0, 1.0))
				b.set_pixel(x, y, Color(hell, hell, hell, a))
		b.generate_mipmaps()
		_bilder[name] = ImageTexture.create_from_image(b)
	return _bilder[name]


# Weicher Fleck ohne harten Rand: für Schatten, Lichtschein und rote Backen
static func weich(ci: CanvasItem, m: Vector2, r: Vector2, farbe: Color) -> void:
	ci.draw_texture_rect(_bild("weich"), Rect2(m - r, r * 2.0), false, farbe)


static func scheibe(ci: CanvasItem, m: Vector2, r: float, farbe: Color) -> void:
	ci.draw_texture_rect(_bild("scheibe"), Rect2(m - Vector2(r, r), Vector2(r, r) * 2.0), false, farbe)


# Wer etwas vergrößert malen will, stellt das hier ein statt mit draw_set_transform():
#   Maler.vergroessere(self, Vector2(300, 200), 2.5)  ... malen ...  Maler.vergroessere(self)
static var grund := Transform2D.IDENTITY

static func vergroessere(ci: CanvasItem, o := Vector2.ZERO, s := 1.0) -> void:
	grund = Transform2D(0.0, Vector2(s, s), 0.0, o)
	ci.draw_set_transform_matrix(grund)


static func _hin(ci: CanvasItem, o: Vector2, s := Vector2.ONE, winkel := 0.0) -> void:
	ci.draw_set_transform_matrix(grund * Transform2D(winkel, s, 0.0, o))


# Runde Formen auszurechnen ist teuer. Darum merkt sich der Maler jede fertige Form mit ihren Farben
# und verschiebt sie beim Malen nur noch an die richtige Stelle.
static var _formen := {}

# Runde, geschlossene Fläche aus wenigen Eckpunkten. o = Ort, s = Größe, dick = Umriss (0 = keiner)
static func flaeche(ci: CanvasItem, o: Vector2, s: float, ecken: Array, farbe: Color, dick := 2.0, licht := 0.16) -> void:
	var name := hash([ecken, farbe, licht])
	if not _formen.has(name):
		var p := PackedVector2Array()
		var n := ecken.size()
		for i in n:
			var a: Vector2 = ecken[posmod(i - 1, n)]
			var b: Vector2 = ecken[i]
			var c: Vector2 = ecken[(i + 1) % n]
			var d: Vector2 = ecken[(i + 2) % n]
			for k in 5:
				p.append(b.cubic_interpolate(c, a, d, k / 5.0))
		_merke(name, p, farbe, licht)
	_male_form(ci, name, o, Vector2(s, s), farbe, dick / s)


# Ovale Fläche (r = halbe Breite und halbe Höhe)
static func ovalflaeche(ci: CanvasItem, m: Vector2, r: Vector2, farbe: Color, dick := 2.0, licht := 0.16) -> void:
	if dick > 0.0:
		oval(ci, m, r + Vector2(dick, dick) * 0.6, farbe.darkened(0.52))
	if maxf(r.x, r.y) < 50.0:
		ci.draw_texture_rect(_bild("kugel" if licht >= 0.1 else "scheibe"), Rect2(m - r, r * 2.0), false, farbe.lightened(0.05))
		return
	var name := hash(["oval", farbe, licht])   # große Flächen brauchen eine scharfe Kante
	if not _formen.has(name):
		_merke(name, ovalform(Vector2.ZERO, Vector2.ONE, 64), farbe, licht)
	_male_form(ci, name, m, r, farbe, 0.0)


static func _merke(name: int, p: PackedVector2Array, farbe: Color, licht: float) -> void:
	if _formen.size() > 2000:   # sicherheitshalber
		_formen.clear()
	var rand := p.duplicate()
	rand.append(p[0])
	_formen[name] = [p, _farbverlauf(p, farbe, licht), rand]


static func _male_form(ci: CanvasItem, name: int, o: Vector2, s: Vector2, farbe: Color, dick: float) -> void:
	var f: Array = _formen[name]
	_hin(ci, o, s)
	ci.draw_polygon(f[0], f[1])
	if dick > 0.0:
		ci.draw_polyline(f[2], farbe.darkened(0.52), dick, true)
	ci.draw_set_transform_matrix(grund)


# Oben links fällt Licht darauf, unten rechts ist Schatten
static func _farbverlauf(p: PackedVector2Array, farbe: Color, licht: float) -> PackedColorArray:
	var von := p[0]
	var bis := p[0]
	for q in p:
		von = von.min(q)
		bis = bis.max(q)
	var g := (bis - von).max(Vector2(0.01, 0.01))
	var farben := PackedColorArray()
	for q in p:
		var t := ((q.x - von.x) / g.x * 0.4 + (q.y - von.y) / g.y * 0.6) * 2.0 - 1.0
		farben.append(farbe.darkened(licht * 1.5 * t) if t > 0.0 else farbe.lightened(-licht * t))
	return farben


static func ovalform(m: Vector2, r: Vector2, n := 32) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		p.append(m + Vector2(cos(i * TAU / n) * r.x, sin(i * TAU / n) * r.y))
	return p


# Füllt eine beliebige Form aus Punkten (wird nicht gemerkt, also nur für Einzelstücke)
static func form(ci: CanvasItem, p: PackedVector2Array, farbe: Color, dick := 2.0, licht := 0.16) -> void:
	ci.draw_polygon(p, _farbverlauf(p, farbe, licht))
	if dick > 0.0:
		var rand := p.duplicate()
		rand.append(p[0])
		ci.draw_polyline(rand, farbe.darkened(0.52), dick, true)


static func ring(ci: CanvasItem, m: Vector2, r: Vector2, farbe: Color, dick: float) -> void:
	var name := hash(["ring", r])
	if not _formen.has(name):
		_merke(name, ovalform(Vector2.ZERO, r, 40), Color.WHITE, 0.0)
	_hin(ci, m)
	ci.draw_polyline(_formen[name][2], farbe, dick, true)
	ci.draw_set_transform_matrix(grund)


static func herz(ci: CanvasItem, m: Vector2, r: float, farbe: Color) -> void:
	if r < 1.0:
		return
	scheibe(ci, m + Vector2(-r * 0.48, -r * 0.3), r * 0.56, farbe)
	scheibe(ci, m + Vector2(r * 0.48, -r * 0.3), r * 0.56, farbe)
	ci.draw_colored_polygon(PackedVector2Array([m + Vector2(-r * 0.98, -r * 0.08), m + Vector2(0, -r * 0.45), m + Vector2(r * 0.98, -r * 0.08), m + Vector2(0, r)]), farbe)


static func stern(ci: CanvasItem, m: Vector2, r: float, farbe: Color, dreh := 0.0) -> void:
	if r < 1.0:
		return
	var p := PackedVector2Array()
	for i in 10:
		p.append(m + Vector2.from_angle(dreh - PI / 2.0 + i * PI / 5.0) * (r if i % 2 == 0 else r * 0.48))
	ci.draw_colored_polygon(p, farbe)


static func linie(ci: CanvasItem, p: Array, farbe: Color, dick: float) -> void:
	ci.draw_polyline(PackedVector2Array(p), farbe, dick, true)
	scheibe(ci, p[0], dick / 2.0, farbe)
	scheibe(ci, p[-1], dick / 2.0, farbe)


static func bogen(ci: CanvasItem, m: Vector2, r: Vector2, von: float, bis: float, farbe: Color, dick: float) -> void:
	var p := []
	for i in 13:
		p.append(m + Vector2(cos(lerpf(von, bis, i / 12.0)) * r.x, sin(lerpf(von, bis, i / 12.0)) * r.y))
	linie(ci, p, farbe, dick)



static func v(punkte: Array, o: Vector2, s: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for e in punkte:
		p.append(o + Vector2(e[0], e[1]) * s)
	return p


# Leuchtender Fleck (für Kerne, Triebwerke, Augen)
static func glut(ci: CanvasItem, m: Vector2, r: float, farbe: Color) -> void:
	weich(ci, m, Vector2(r, r) * 2.0, Color(farbe, 0.75))
	scheibe(ci, m, r * 0.72, farbe)
	scheibe(ci, m, r * 0.42, farbe.lerp(Color.WHITE, 0.75))


static func niet(ci: CanvasItem, m: Vector2, r: float, farbe: Color) -> void:
	scheibe(ci, m + Vector2(0.8, 1.2), r, farbe.darkened(0.5))
	scheibe(ci, m, r * 0.85, farbe.lightened(0.25))


# =================================================================
#  UNSERE SCHIFFE
# =================================================================

# neig: -1 (nach oben) bis 1 (nach unten)
static func schiff(ci: CanvasItem, o: Vector2, s: float, farbe: Color, neig := 0.0) -> void:
	var grau := Color("dfe6f4")
	var dreh := 6.0 * neig
	# hinterer Flügel (oben)
	form(ci, v([[-26, -8], [-44, -34 + dreh], [-18, -30 + dreh], [10, -9]], o, s), farbe.darkened(0.28), 2.4 * s, 0.2)
	# Triebwerk
	form(ci, v([[-46, -9], [-34, -13], [-30, 11], [-44, 9]], o, s), Color("6a7490"), 2.2 * s, 0.3)
	ovalflaeche(ci, o + Vector2(-46, 0) * s, Vector2(4.5, 8) * s, Color("ffd86a"), 1.6 * s)
	# Rumpf
	form(ci, v([[-36, -11], [-8, -15], [24, -10], [50, 0], [58, 4], [44, 8], [10, 14], [-34, 12]], o, s), grau, 2.6 * s, 0.24)
	form(ci, v([[-36, 1], [44, 3.5], [44, 8], [10, 14], [-34, 12]], o, s), farbe, 0.0, 0.2)
	ci.draw_polyline(v([[-36, 1], [50, 3.5]], o, s), farbe.darkened(0.45), 2.0 * s, true)
	# Kanzel mit Kopf drin
	form(ci, v([[-14, -13], [-4, -25], [12, -25], [24, -10]], o, s), Color("2f5fa8"), 2.4 * s, 0.1)
	scheibe(ci, o + Vector2(3, -16) * s, 6.6 * s, Color("ffd8b0"))
	scheibe(ci, o + Vector2(5.5, -17) * s, 1.7 * s, DUNKEL)
	ci.draw_arc(o + Vector2(2.5, -17) * s, 6.6 * s, PI * 0.95, TAU * 0.98, 12, farbe, 3.4 * s, true)
	ci.draw_colored_polygon(v([[-9, -14], [-3, -23], [2, -23], [-3, -13]], o, s), Color(1, 1, 1, 0.45))
	# vorderer Flügel (unten)
	form(ci, v([[-24, 7], [-42, 28 + dreh], [-14, 24 + dreh], [16, 8]], o, s), farbe.lightened(0.06), 2.6 * s, 0.24)
	ci.draw_polyline(v([[-33, 22 + dreh], [2, 9]], o, s), Color(1, 1, 1, 0.55), 2.2 * s, true)
	stern(ci, o + Vector2(-18, 15 + dreh * 0.5) * s, 5.0 * s, Color.WHITE)
	ci.draw_line(o + Vector2(30, 5) * s, o + Vector2(62, 5) * s, Color("8a96b0"), 4.0 * s, true)


static func begleiter(ci: CanvasItem, o: Vector2, s: float, f: float) -> void:
	weich(ci, o, Vector2(30, 24) * s, Color(1, 0.55, 0.1, 0.8))
	ovalflaeche(ci, o, Vector2(17 + sin(f * TAU) * 2.0, 12) * s, Color("ff9a2a"), 2.0 * s, 0.2)
	oval(ci, o + Vector2(-2, -3) * s, Vector2(9, 4.5) * s, Color(1, 0.95, 0.7, 0.9))
	scheibe(ci, o + Vector2(6, 1) * s, 3.6 * s, Color.WHITE)
	scheibe(ci, o + Vector2(7, 1) * s, 1.9 * s, DUNKEL)


static func schild(ci: CanvasItem, o: Vector2, s: float, f: float) -> void:
	weich(ci, o, Vector2(74, 54) * s, Color(0.3, 0.8, 1, 0.42))
	for i in 3:
		bogen(ci, o, Vector2(66 - i * 5, 46 - i * 4) * s, -PI * 0.42 + sin(f * TAU + i) * 0.2, PI * 0.42 + sin(f * TAU + i) * 0.2, Color(0.6, 0.95, 1, 0.9 - i * 0.25), (6.0 - i) * s)
	ring(ci, o, Vector2(64, 44) * s, Color(0.5, 0.9, 1, 0.5), 2.0 * s)


# =================================================================
#  GEGNER (f läuft von 0 bis 1 und ist die Bewegung)
# =================================================================

static func faecher(ci: CanvasItem, o: Vector2, s: float, f: float) -> void:
	for i in 5:
		var w := (i + f) * TAU / 5.0
		var e := Vector2.from_angle(w)
		var q := e.orthogonal()
		form(ci, PackedVector2Array([o + q * 5.0 * s, o + (e * 14.0 + q * 12.0) * s, o + (e * 27.0 + q * 5.0) * s, o + (e * 23.0 - q * 5.0) * s, o + e * 6.0 * s]), Color("ff6a4a"), 2.0 * s, 0.25)
	ovalflaeche(ci, o, Vector2(11, 11) * s, Color("ffe08a"), 2.2 * s)
	scheibe(ci, o + Vector2(-3, -1) * s, 4.0 * s, Color.WHITE)
	scheibe(ci, o + Vector2(-4.4, -1) * s, 2.2 * s, DUNKEL)


static func pfeil(ci: CanvasItem, o: Vector2, s: float, f: float) -> void:
	weich(ci, o + Vector2(30, 0) * s, Vector2(24 + sin(f * TAU) * 6.0, 10) * s, Color(0.4, 0.8, 1, 0.9))
	form(ci, v([[-6, -4], [22, -26], [28, -22], [14, -2]], o, s), Color("7a5fd8"), 2.2 * s, 0.25)
	form(ci, v([[-36, 0], [-8, -9], [24, -6], [26, 6], [-8, 9]], o, s), Color("a98bff"), 2.4 * s, 0.28)
	form(ci, v([[-6, 4], [22, 26], [28, 22], [14, 2]], o, s), Color("8f72ea"), 2.2 * s, 0.25)
	glut(ci, o + Vector2(-10, 0) * s, 5.5 * s, Color("ff4f6a"))


static func qualle(ci: CanvasItem, o: Vector2, s: float, f: float) -> void:
	var p := sin(f * TAU)
	weich(ci, o, Vector2(52, 52) * s, Color(0.3, 1, 0.9, 0.35))
	for i in 5:
		var b := []
		for k in 6:
			b.append(o + Vector2(-20 + i * 10 + sin(f * TAU + k * 1.1 + i) * 4.0, 6 + k * (7.0 + p)) * s)
		linie(ci, b, Color("3fc8b8") if i % 2 else Color("8ff0e0"), 4.0 * s)
	var kappe := []
	for i in 13:
		kappe.append(o + Vector2(cos(PI + i * PI / 12.0) * (29 - p * 3.0), sin(PI + i * PI / 12.0) * (27 + p * 3.0) + 6) * s)
	for i in 5:
		kappe.append(o + Vector2(24 - i * 12, 11 + (i % 2) * 5) * s)
	form(ci, PackedVector2Array(kappe), Color("4fe0d0"), 2.6 * s, 0.28)
	oval(ci, o + Vector2(-9, -10) * s, Vector2(9, 6) * s, Color(1, 1, 1, 0.6))
	for d: float in [-1.0, 1.0]:
		scheibe(ci, o + Vector2(-4 + d * 9, 0) * s, 5.4 * s, Color.WHITE)
		scheibe(ci, o + Vector2(-6 + d * 9, 0.5) * s, 3.0 * s, DUNKEL)
		linie(ci, [o + Vector2(-4 + d * 13, -9 + d * 0.5) * s, o + Vector2(-4 + d * 4, -5) * s], DUNKEL, 2.6 * s)


static func kugelfisch(ci: CanvasItem, o: Vector2, s: float, f: float) -> void:
	var r := 27.0 + 7.0 * f   # f = wie aufgepustet
	for i in 14:
		var w := i * TAU / 14.0
		var e := Vector2.from_angle(w)
		form(ci, PackedVector2Array([o + (e * (r - 4) + e.orthogonal() * 5) * s, o + e * (r + 6 + 6 * f) * s, o + (e * (r - 4) - e.orthogonal() * 5) * s]), Color("ffd86a"), 1.8 * s)
	form(ci, v([[r - 2, 0], [r + 16, -13], [r + 13, 0], [r + 16, 13]], o, s), Color("ff9a3a"), 2.2 * s)
	ovalflaeche(ci, o, Vector2(r, r * 0.94) * s, Color("ffc04a"), 2.8 * s, 0.26)
	oval(ci, o + Vector2(-2, r * 0.42) * s, Vector2(r * 0.7, r * 0.42) * s, Color("fff0c8"))
	for d: float in [-1.0, 1.0]:
		scheibe(ci, o + Vector2(-9 + d * 9, -8) * s, 7.5 * s, Color.WHITE)
		scheibe(ci, o + Vector2(-11 + d * 9, -7) * s, 3.8 * s, DUNKEL)
	linie(ci, [o + Vector2(-26, -20) * s, o + Vector2(-13, -15) * s], DUNKEL, 3.0 * s)
	linie(ci, [o + Vector2(8, -20) * s, o + Vector2(-5, -15) * s], DUNKEL, 3.0 * s)
	ovalflaeche(ci, o + Vector2(-15, 9) * s, Vector2(6, 4 + 4 * f) * s, Color("8a2a3a"), 2.0 * s)


static func stein(ci: CanvasItem, o: Vector2, r: float, sorte: int, heiss := false) -> void:
	var p := []
	for i in 9:
		p.append(Vector2.from_angle(i * TAU / 9.0) * (0.86 + 0.2 * sin(i * 2.7 + sorte * 1.9)))
	if heiss:
		weich(ci, o, Vector2(r, r) * 2.0, Color(1, 0.45, 0.1, 0.8))
	var farbe: Color = Color("c8502a") if heiss else [Color("8a7a92"), Color("7a86a0"), Color("9a8478")][sorte % 3]
	flaeche(ci, o, r, p, farbe, 2.8, 0.3)
	for i in 4:
		var m := o + Vector2.from_angle(i * 1.7 + sorte) * r * 0.48
		var g := r * (0.2 - i * 0.03)
		scheibe(ci, m, g, farbe.darkened(0.35))
		scheibe(ci, m + Vector2(g, g) * 0.2, g * 0.8, farbe.darkened(0.16) if not heiss else Color("ffb03a"))


static func geschuetz(ci: CanvasItem, o: Vector2, s: float) -> void:   # steht auf dem Boden, o = Drehpunkt vom Rohr
	form(ci, v([[-30, 22], [-20, 4], [20, 4], [30, 22]], o, s), Color("5a6a8a"), 2.6 * s, 0.3)
	ovalflaeche(ci, o, Vector2(18, 17) * s, Color("e8505f"), 2.6 * s, 0.26)
	glut(ci, o + Vector2(0, -1) * s, 6.5 * s, Color("ffd84a"))
	for d: float in [-1.0, 1.0]:
		niet(ci, o + Vector2(d * 20, 16) * s, 3.0 * s, Color("8a9ab8"))


static func rohr(ci: CanvasItem, o: Vector2, s: float) -> void:   # zeigt nach rechts
	form(ci, v([[0, -6], [27, -5], [27, 5], [0, 6]], o, s), Color("9aa8c4"), 2.2 * s, 0.3)
	form(ci, v([[25, -8], [33, -8], [33, 8], [25, 8]], o, s), Color("6a7894"), 2.2 * s)


static func kaefer(ci: CanvasItem, o: Vector2, s: float, f: float) -> void:
	for i in 3:
		for d: float in [-1.0, 1.0]:
			var w := sin(f * TAU + i * 2.1 + d) * 6.0
			var h := o + Vector2(-14 + i * 14, 2) * s
			linie(ci, [h, h + Vector2(w - 6, 10) * s, h + Vector2(w - 2, 20) * s], Color("2a3a4a") if d < 0 else Color("4a5f74"), 4.0 * s)
	ovalflaeche(ci, o + Vector2(3, -6) * s, Vector2(25, 17) * s, Color("5fc85a"), 2.6 * s, 0.3)
	ci.draw_line(o + Vector2(4, -22) * s, o + Vector2(12, 8) * s, Color("2a6a3a"), 2.6 * s, true)
	for e in [[-4, -12, 4], [14, -12, 4], [18, -2, 3], [2, -1, 3.4]]:
		scheibe(ci, o + Vector2(e[0], e[1]) * s, e[2] * s, Color("2a7a3a"))
	ovalflaeche(ci, o + Vector2(-21, -4) * s, Vector2(11, 10) * s, Color("37506a"), 2.4 * s)
	scheibe(ci, o + Vector2(-25, -6) * s, 4.4 * s, Color("ffe45c"))
	scheibe(ci, o + Vector2(-26, -6) * s, 2.0 * s, DUNKEL)
	linie(ci, [o + Vector2(-24, -12) * s, o + Vector2(-34, -24) * s], Color("37506a"), 2.6 * s)


static func luke(ci: CanvasItem, o: Vector2, s: float, f: float) -> void:   # f = wie weit offen
	form(ci, v([[-46, 24], [-36, -14], [36, -14], [46, 24]], o, s), Color("4a5876"), 3.0 * s, 0.3)
	ovalflaeche(ci, o + Vector2(0, -12) * s, Vector2(34, 12) * s, Color("1a1430"), 2.8 * s)
	glut(ci, o + Vector2(0, -10) * s, 8.0 * s * f + 1.5, Color("ff8a3a"))
	for d: float in [-1.0, 1.0]:
		form(ci, v([[d * (2 + 25 * f), -12], [d * (34 + 10 * f), -13 - 14 * f], [d * (34 + 8 * f), -7 - 10 * f], [d * (4 + 25 * f), -5]], o, s), Color("e8a03a"), 2.4 * s)
		niet(ci, o + Vector2(d * 32, 14) * s, 4.0 * s, Color("8a9ab8"))
	ci.draw_line(o + Vector2(-26, 8) * s, o + Vector2(26, 8) * s, Color("e8a03a"), 4.0 * s)


static func motte(ci: CanvasItem, o: Vector2, s: float, f: float) -> void:
	var w := sin(f * TAU)
	for d: float in [-1.0, 1.0]:
		form(ci, v([[2, d * 3], [-6, d * (14 + 10 * w)], [10, d * (22 + 8 * w)], [18, d * (8 + 4 * w)]], o, s), Color("d86ae0") if d < 0 else Color("f08af0"), 2.0 * s, 0.25)
	ovalflaeche(ci, o, Vector2(15, 7) * s, Color("5a2a78"), 2.0 * s)
	scheibe(ci, o + Vector2(-10, -2) * s, 4.6 * s, Color("ffe45c"))
	scheibe(ci, o + Vector2(-11.4, -2) * s, 2.2 * s, DUNKEL)


static func zelle(ci: CanvasItem, o: Vector2, s: float, f: float) -> void:
	ovalflaeche(ci, o, Vector2(25 + sin(f * TAU) * 1.5, 25 - sin(f * TAU) * 1.5) * s, Color("e8607a"), 2.8 * s, 0.28)
	ovalflaeche(ci, o + Vector2(3, 3) * s, Vector2(11, 10) * s, Color("9a2a5a"), 1.6 * s)
	scheibe(ci, o + Vector2(5, 5) * s, 4.0 * s, Color("ffb0c0"))
	oval(ci, o + Vector2(-9, -11) * s, Vector2(8, 5) * s, Color(1, 1, 1, 0.55))


static func glied(ci: CanvasItem, o: Vector2, r: float) -> void:
	ovalflaeche(ci, o, Vector2(r, r), Color("c8406a"), 2.6, 0.3)
	scheibe(ci, o + Vector2(-r, -r) * 0.3, r * 0.3, Color(1, 0.8, 0.85, 0.7))


static func klaue(ci: CanvasItem, o: Vector2, s: float, f: float) -> void:   # zeigt nach rechts
	for d: float in [-1.0, 1.0]:
		var w := d * (0.35 + 0.3 * f)
		var e := Vector2.from_angle(w)
		var q := e.orthogonal() * -d
		form(ci, PackedVector2Array([o + (e * 6 - q * 6) * s, o + (e * 22 + q * -12) * s, o + (e * 42 + q * 2) * s, o + (e * 22 + q * 3) * s, o + (e * 6 + q * 6) * s]), Color("ffe8c0"), 2.4 * s, 0.22)
	ovalflaeche(ci, o, Vector2(21, 21) * s, Color("e8486a"), 2.8 * s, 0.28)
	scheibe(ci, o + Vector2(2, -2) * s, 9.5 * s, Color.WHITE)
	scheibe(ci, o + Vector2(5, -1) * s, 5.0 * s, DUNKEL)


# Statue von einem Gartenzwerg. f = wie weit der Mund offen ist
static func zwerg(ci: CanvasItem, o: Vector2, s: float, f: float) -> void:
	var st := Color("a8b0c0")
	form(ci, v([[-44, 48], [-40, 34], [44, 34], [48, 48]], o, s), st.darkened(0.3), 3.0 * s, 0.25)
	form(ci, v([[-34, 36], [-40, 4], [-30, -14], [34, -14], [40, 36]], o, s), st.darkened(0.08), 3.0 * s, 0.3)
	form(ci, v([[-44, -12], [-22, -46], [22, -86], [30, -40], [40, -12], [0, -5]], o, s), Color("c8606a"), 3.2 * s, 0.32)   # Zipfelmütze
	ovalflaeche(ci, o + Vector2(24, -86) * s, Vector2(9, 9) * s, st.lightened(0.3), 2.4 * s)
	var bart := v([[-42, 2], [-36, 30], [-14, 46], [16, 40], [32, 16], [34, -2], [0, 8]], o, s)
	form(ci, bart, Color("e8ecf4"), 3.0 * s, 0.25)
	for i in 4:
		ci.draw_line(o + Vector2(-28 + i * 14, 24) * s, o + Vector2(-24 + i * 11, 36) * s, Color("a0a8ba"), 2.4 * s, true)
	ovalflaeche(ci, o + Vector2(-20, 14) * s, Vector2(13, 5 + 11 * f) * s, Color("2a1430"), 2.6 * s)
	if f > 0.4:
		glut(ci, o + Vector2(-20, 14) * s, 7.0 * s * f, Color("ff5ac0"))
	ovalflaeche(ci, o + Vector2(-30, 0) * s, Vector2(12, 9) * s, st.lightened(0.12), 2.6 * s)
	for d: float in [0.0, 1.0]:
		scheibe(ci, o + Vector2(-18 + d * 24, -7) * s, 6.0 * s, Color("ffe45c") if f > 0.4 else Color("5a6478"))
		linie(ci, [o + Vector2(-26 + d * 24, -16 + d * 4) * s, o + Vector2(-10 + d * 24, -13 - d * 4) * s], Color("e8ecf4"), 5.0 * s)
	for e in [[[14, -30], [8, -16], [16, -8]], [[-30, 22], [-24, 32]]]:   # Risse im Stein
		linie(ci, e.map(func(p): return o + Vector2(p[0], p[1]) * s), Color(0.2, 0.15, 0.3, 0.6), 2.0 * s)


static func tor(ci: CanvasItem, o: Vector2, s: float) -> void:   # Laser-Sender, strahlt nach oben
	form(ci, v([[-30, 14], [-22, -14], [22, -14], [30, 14]], o, s), Color("4a5876"), 2.8 * s, 0.3)
	for i in 4:
		ci.draw_line(o + Vector2(-20 + i * 12, 12) * s, o + Vector2(-14 + i * 12, 2) * s, Color("ffc82a"), 5.0 * s)
	form(ci, v([[-11, -12], [-8, -24], [8, -24], [11, -12]], o, s), Color("e8404f"), 2.4 * s)


static func vulkan(ci: CanvasItem, o: Vector2, s: float) -> void:   # o = Mitte vom Fuß
	weich(ci, o + Vector2(0, -170) * s, Vector2(120, 80) * s, Color(1, 0.4, 0.1, 0.7))
	form(ci, v([[-170, 30], [-120, -40], [-74, -100], [-42, -158], [-20, -148], [0, -154], [22, -147], [44, -158], [80, -96], [118, -46], [170, 30]], o, s), Color("6a5078"), 3.0 * s, 0.3)
	ovalflaeche(ci, o + Vector2(0, -154) * s, Vector2(42, 10) * s, Color("ff7a2a"), 2.6 * s)
	oval(ci, o + Vector2(0, -154) * s, Vector2(28, 6) * s, Color("ffe08a"))
	for e in [[[-22, -146], [-30, -110], [-18, -80], [-34, -40]], [[14, -146], [22, -100], [10, -70]], [[34, -146], [52, -104]]]:
		linie(ci, e.map(func(p): return o + Vector2(p[0], p[1]) * s), Color("ff8a2a"), 9.0 * s)
		linie(ci, e.map(func(p): return o + Vector2(p[0], p[1]) * s), Color("ffd86a"), 4.0 * s)


# =================================================================
#  BOSSE
# =================================================================

static func riegel(ci: CanvasItem, o: Vector2, s: float) -> void:
	weich(ci, o, Vector2(22, 44) * s, Color(0.3, 0.7, 1, 0.6))
	form(ci, v([[-8, -30], [8, -30], [11, 0], [8, 30], [-8, 30], [-11, 0]], o, s), Color("5fc8ff"), 2.6 * s, 0.35)
	ci.draw_line(o + Vector2(-3, -22) * s, o + Vector2(-4, 20) * s, Color(1, 1, 1, 0.75), 4.0 * s, true)


static func boss1(ci: CanvasItem, o: Vector2, s: float) -> void:   # ein Raumschiff wie eine Krabbe, der Kern ist bei o
	for d: float in [-1.0, 1.0]:
		# Scheren
		form(ci, v([[60, d * 50], [10, d * 96], [-70, d * 118], [-168, d * 96], [-120, d * 86], [-172, d * 66], [-90, d * 72], [-20, d * 60], [40, d * 30]], o, s), Color("d8503f"), 3.6 * s, 0.32)
		ci.draw_polyline(v([[30, d * 72], [-60, d * 98], [-130, d * 94]], o, s), Color("ffb08a"), 4.0 * s, true)
		form(ci, v([[-160, d * 88], [-186, d * 82], [-186, d * 76], [-160, d * 74]], o, s), Color("9aa8c4"), 2.4 * s)
		# hintere Flügel
		form(ci, v([[70, d * 26], [160, d * 70], [196, d * 120], [140, d * 96], [60, d * 76]], o, s), Color("9a3448"), 3.4 * s, 0.3)
		weich(ci, o + Vector2(196, d * 34) * s, Vector2(54, 20) * s, Color(0.4, 0.8, 1, 0.9))
		form(ci, v([[150, d * 22], [190, d * 24], [190, d * 46], [150, d * 44]], o, s), Color("6a7894"), 2.8 * s)
	form(ci, v([[-60, -44], [-10, -66], [90, -58], [168, -22], [168, 22], [90, 58], [-10, 66], [-60, 44], [-34, 0]], o, s), Color("e8604a"), 4.0 * s, 0.34)
	form(ci, v([[-36, -30], [40, -36], [100, -18], [100, 18], [40, 36], [-36, 30]], o, s), Color("3a2a4a"), 3.0 * s, 0.2)
	for d: float in [-1.0, 1.0]:   # Augen auf Stielen
		linie(ci, [o + Vector2(20, d * 58) * s, o + Vector2(-6, d * 84) * s], Color("b8402f"), 9.0 * s)
		ovalflaeche(ci, o + Vector2(-10, d * 88) * s, Vector2(15, 15) * s, Color.WHITE, 2.8 * s, 0.1)
		scheibe(ci, o + Vector2(-16, d * 87) * s, 7.0 * s, DUNKEL)
	for i in 5:
		niet(ci, o + Vector2(14 + i * 26, -47 + absf(i - 1) * 3) * s, 4.4 * s, Color("ffb08a"))
		niet(ci, o + Vector2(14 + i * 26, 47 - absf(i - 1) * 3) * s, 4.4 * s, Color("ffb08a"))


# Der Grummelkloß im Walbauch. offen = wie weit das Auge auf ist
static func boss2(ci: CanvasItem, o: Vector2, s: float, offen: float, f: float) -> void:
	weich(ci, o, Vector2(250, 230) * s, Color(0.5, 0.05, 0.3, 0.6))
	for i in 11:
		var w := i * TAU / 11.0 + 0.2
		var r := 128.0 + 9.0 * sin(f * TAU + i * 1.9)
		ovalflaeche(ci, o + Vector2(cos(w) * r, sin(w) * r * 0.92) * s, Vector2(46, 44) * s, Color("b8386a").lightened(0.06 * (i % 3)), 3.4 * s, 0.3)
	ovalflaeche(ci, o, Vector2(138, 128) * s, Color("d8487a"), 3.4 * s, 0.32)
	for e in [[-70, -84, 24], [40, -96, 18], [92, -30, 26], [80, 62, 20], [-20, 100, 24], [-90, 66, 17]]:   # Pusteln
		ovalflaeche(ci, o + Vector2(e[0], e[1]) * s, Vector2(e[2], e[2]) * s, Color("e8708a"), 2.4 * s)
		scheibe(ci, o + Vector2(e[0] - 5, e[1] - 6) * s, e[2] * 0.3 * s, Color("fff0b0"))
	# das große Auge
	ovalflaeche(ci, o + Vector2(-34, 0) * s, Vector2(68, 60) * s, Color("8a1f4a"), 3.4 * s, 0.2)
	ovalflaeche(ci, o + Vector2(-38, 0) * s, Vector2(58, maxf(50.0 * offen, 3.0)) * s, Color("fffbe8"), 2.8 * s, 0.1)
	if offen > 0.3:
		ovalflaeche(ci, o + Vector2(-54, 0) * s, Vector2(27, minf(27.0, 46.0 * offen)) * s, Color("ffb02a"), 2.4 * s, 0.25)
		oval(ci, o + Vector2(-60, 0) * s, Vector2(9, minf(20.0, 40.0 * offen)) * s, DUNKEL)
		scheibe(ci, o + Vector2(-66, -12) * s, 6.0 * s, Color.WHITE)
	for i in 5:   # grimmiger Mund
		var x := -84.0 + i * 24.0
		form(ci, v([[x, 76 + sin(i * 1.3) * 5], [x + 22, 77 + sin(i * 1.3 + 1.0) * 5], [x + 11, 96]], o, s), Color("fff6e0"), 2.2 * s)
	linie(ci, [o + Vector2(-96, -70) * s, o + Vector2(-46, -56) * s, o + Vector2(6, -74) * s], Color("5a0f2f"), 11.0 * s)


static func boss3(ci: CanvasItem, o: Vector2, s: float, f: float) -> void:   # der Meisterkern
	weich(ci, o, Vector2(200, 200) * s, Color(0.4, 0.3, 1, 0.5))
	for i in 8:
		var e := Vector2.from_angle(i * TAU / 8.0 + f * TAU / 8.0)
		var q := e.orthogonal()
		form(ci, PackedVector2Array([o + (e * 60 + q * 16) * s, o + (e * 92 + q * 11) * s, o + (e * 100) * s, o + (e * 92 - q * 11) * s, o + (e * 60 - q * 16) * s]), Color("7a86b0"), 3.0 * s, 0.3)
		glut(ci, o + e * 86.0 * s, 5.0 * s, Color("6fe0ff"))
	ovalflaeche(ci, o, Vector2(76, 76) * s, Color("4a5488"), 4.0 * s, 0.34)
	ring(ci, o, Vector2(66, 66) * s, Color("9ab0ff"), 4.0 * s)
	ovalflaeche(ci, o, Vector2(52, 52) * s, Color("241a48"), 3.0 * s)


static func kern(ci: CanvasItem, o: Vector2, r: float, f: float) -> void:
	var an := 0.5 + 0.5 * sin(f * TAU)
	weich(ci, o, Vector2(r, r) * 2.3, Color(1, 0.3 + 0.3 * an, 0.2, 0.85))
	ovalflaeche(ci, o, Vector2(r, r), Color("ff4a3a").lerp(Color("ffb03a"), an), 3.0, 0.3)
	scheibe(ci, o + Vector2(-r, -r) * 0.28, r * 0.34, Color(1, 1, 0.9, 0.9))


# =================================================================
#  KAPSELN, SCHÜSSE, EFFEKTE
# =================================================================

static func kapsel(ci: CanvasItem, o: Vector2, s: float, blau: bool, f: float) -> void:
	var farbe := Color("4fb0ff") if blau else Color("ff5a4a")
	weich(ci, o, Vector2(44, 34) * s, Color(farbe, 0.65))
	for d: float in [-1.0, 1.0]:
		form(ci, v([[d * 12, -11], [d * 24, -15], [d * 24, 15], [d * 12, 11]], o, s), Color("c8d2e4"), 2.2 * s, 0.3)
	ovalflaeche(ci, o, Vector2(16, 14) * s, farbe, 2.4 * s, 0.32)
	scheibe(ci, o, (6.0 + 2.0 * sin(f * TAU)) * s, Color(1, 1, 1, 0.92))


static func walfisch(ci: CanvasItem, o: Vector2, s: float, zeit: float, wohl := 0.0) -> void:   # der Weltraumwal
	var w := sin(zeit * 1.4) * 10.0
	weich(ci, o, Vector2(330, 190) * s, Color(0.3, 0.6, 1, 0.35))
	form(ci, v([[170, -10], [226, -50 + w], [284, -84 + w], [262, -26 + w], [290, 24 + w], [226, 4 + w], [172, 34]], o, s), Color("3f6ac8"), 3.4 * s, 0.3)
	var p := []
	for e in [[-210, 10], [-190, -52], [-120, -98], [-20, -108], [80, -72], [160, -20], [190, 8], [150, 44], [60, 78], [-60, 94], [-160, 70]]:
		p.append(Vector2(e[0], e[1]))
	flaeche(ci, o, s, p, Color("4f86e8"), 4.0, 0.3)
	var bauch := []
	for e in [[-204, 22], [-120, 36], [0, 40], [90, 40], [140, 42], [60, 76], [-60, 91], [-158, 68]]:
		bauch.append(Vector2(e[0], e[1]))
	flaeche(ci, o, s, bauch, Color("e8f0ff"), 0.0, 0.14)
	for i in 5:
		linie(ci, [o + Vector2(-150 + i * 42, 48 + i * 1.5) * s, o + Vector2(-130 + i * 40, 76 - i * 1.5) * s], Color("b8c8e8"), 3.6 * s)
	form(ci, v([[-30, 40], [-6, 116 - w], [44, 124 - w], [36, 60]], o, s), Color("3f72d0"), 3.4 * s, 0.26)
	linie(ci, [o + Vector2(-206, 16) * s, o + Vector2(-150, 24 + 14 * wohl) * s, o + Vector2(-104, 14 - 10 * wohl) * s], Color("1f3a78"), 6.0 * s)
	ovalflaeche(ci, o + Vector2(-122, -22) * s, Vector2(20, 22) * s, Color.WHITE, 3.0 * s, 0.1)
	scheibe(ci, o + Vector2(-126, -20) * s, 11.0 * s, DUNKEL)
	scheibe(ci, o + Vector2(-131, -26) * s, 4.4 * s, Color.WHITE)
	if wohl < 0.5:
		linie(ci, [o + Vector2(-148, -52) * s, o + Vector2(-108, -44) * s], Color("1f3a78"), 6.0 * s)
	for e in [[-40, -66, 9], [0, -52, 6], [50, -40, 8], [96, -16, 5], [-86, -72, 6]]:
		scheibe(ci, o + Vector2(e[0], e[1]) * s, e[2] * s, Color("8fb8ff"))
	stern(ci, o + Vector2(70, -10) * s, 12.0 * s, Color("ffe45c"), zeit * 0.4)
