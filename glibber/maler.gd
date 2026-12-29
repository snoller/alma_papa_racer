extends RefCounted
# Malt die Glibberlinge und alles, was mehrere Szenen brauchen.
# Aufruf z.B.: Maler.glibber(self, Vector2(100, 300), 1.0, 3, {"zeit": uhr})

# ================================================================
#  HIER DARFST DU AUSPROBIEREN! (die zehn Geschmacksrichtungen)
# ================================================================
const FARBEN := [Color("ff4f79"), Color("ffb01f"), Color("5fd13a"), Color("2fb8ff"), Color("a35cff"),
	Color("ff7a2e"), Color("19cdb0"), Color("ffe03d"), Color("ff8fd6"), Color("a0643c")]
const SORTEN := ["Kirsche", "Mango", "Waldmeister", "Blaubeere", "Traube", "Orange", "Minze", "Zitrone", "Himbeere", "Schoko"]
# ================================================================
const DUNKEL := Color("3b1645")


# Text mit dickem Rand
static func text(ci: CanvasItem, ort: Vector2, t: String, groesse: int, farbe := Color.WHITE, breite := 0.0, rand := DUNKEL) -> void:
	var schrift := ThemeDB.fallback_font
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


# Eckige Form, die sich der Maler merkt (wie flaeche(), nur ohne Rundungen)
static func eckig(ci: CanvasItem, o: Vector2, ecken: Array, farbe: Color, dick := 2.0, licht := 0.16) -> void:
	var name := hash(["eckig", ecken, farbe, licht])
	if not _formen.has(name):
		_merke(name, PackedVector2Array(ecken), farbe, licht)
	_male_form(ci, name, o, Vector2.ONE, farbe, dick)


# Eckige Fläche für Einzelstücke (wird nicht gemerkt)
static func flaeche_eckig(ci: CanvasItem, ecken: Array, farbe: Color, dick := 2.0, licht := 0.16) -> void:
	form(ci, PackedVector2Array(ecken), farbe, dick, licht)


static func kiste(ci: CanvasItem, r: Rect2, farbe: Color, dick := 2.2) -> void:
	form(ci, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), farbe, dick, 0.13)
	ci.draw_line(r.position + Vector2(2, 2.2), Vector2(r.end.x - 2, r.position.y + 2.2), Color(1, 1, 1, 0.35), 1.8, true)


# Holz mit Maserung
static func holz(ci: CanvasItem, r: Rect2, farbe: Color) -> void:
	kiste(ci, r, farbe, minf(2.2, r.size.y * 0.22))
	_maserung(ci, r, farbe)


static func _maserung(ci: CanvasItem, r: Rect2, farbe: Color) -> void:
	var n := maxi(int(r.size.y / 6.0), 1)
	for i in n:
		var y := r.position.y + (i + 0.7) * r.size.y / n
		var p := PackedVector2Array()
		for k in 7:
			p.append(Vector2(r.position.x + 3.0 + k * (r.size.x - 6.0) / 6.0, y + sin(k * 1.4 + i * 2.3 + r.position.x) * minf(r.size.y / n * 0.2, 1.8)))
		ci.draw_polyline(p, Color(farbe.darkened(0.35), 0.45), 1.1, true)


# =================================================================
#  DIE GLIBBERLINGE
# =================================================================

static var _pudding := []       # 8 Wabbel-Phasen: [Form, Umriss]
static var _rillen := []        # die senkrechten Rillen aus der Puddingform
static var _glanz := PackedVector2Array()

# Die Puddingform einmal ausrechnen (Fuß bei 0/0, 50 breit, 44 hoch). Beim Malen wird sie nur noch verzerrt.
static func _baue_pudding() -> void:
	for phase in 8:
		var p := PackedVector2Array()
		for i in 25:
			var t := i / 24.0
			var winkel := PI + PI * t
			var rx := 25.0 * (1.0 + 0.045 * sin(phase * TAU / 8.0 + t * 7.0))
			var hoehe := pow(maxf(-sin(winkel), 0.0), 0.55)
			p.append(Vector2(signf(cos(winkel)) * pow(absf(cos(winkel)), 0.6) * rx * (1.1 - 0.24 * hoehe), -hoehe * 44.0))
		for i in range(9, 0, -1):   # welliger Saum
			p.append(Vector2(27.0 * (i / 5.0 - 1.0), 3.4 * (i % 2)))
		var rand := p.duplicate()
		rand.append(p[0])
		_pudding.append([p, rand])
	for x in [-0.62, -0.24, 0.2, 0.6]:
		_rillen.append(PackedVector2Array([Vector2(x * 27.0, -1), Vector2(x * 25.5, -14), Vector2(x * 23.0, -27), Vector2(x * 18.0, -37)]))
	_glanz = PackedVector2Array([Vector2(-18, -12), Vector2(-17.5, -24), Vector2(-14, -33), Vector2(-8, -38.5), Vector2(-5, -37), Vector2(-10.5, -31), Vector2(-13.5, -23), Vector2(-14.5, -12)])


# w: "zeit", "stauch" (1 = normal, kleiner = platt, größer = lang), "neig" (schräg), "blick" (-1/1),
#    "gesicht" ("froh"/"autsch"/"platt"/"jubel"), "alpha"
static func glibber(ci: CanvasItem, fuss: Vector2, s: float, sorte: int, w := {}) -> void:
	if _pudding.is_empty():
		_baue_pudding()
	sorte = posmod(sorte, 10)
	var farbe: Color = FARBEN[sorte]
	var zeit: float = w.get("zeit", 0.0)
	var hoch: float = clampf(w.get("stauch", 1.0), 0.3, 1.7)
	var breit := 1.0 / sqrt(hoch)
	var neig: float = w.get("neig", 0.0)
	var blick: float = w.get("blick", 1.0)
	var a: float = w.get("alpha", 1.0)
	var gesicht: String = w.get("gesicht", "froh")
	var h := 44.0 * s * hoch
	# Verzerrung: Breite, Höhe und Schräglage stecken in einer Matrix, das ist viel schneller als alle Punkte umzurechnen
	var lage := grund * Transform2D(Vector2(s * breit, 0), Vector2(-neig * 0.5 * hoch * s, s * hoch), fuss)
	var dunkel := farbe.darkened(0.5)
	weich(ci, fuss + Vector2(0, 2) * s, Vector2(34 * breit, 8) * s, Color(0.15, 0.03, 0.12, 0.5 * a))
	var f: Array = _pudding[int(fposmod(zeit * 9.0 / TAU, 1.0) * 8.0)]
	ci.draw_set_transform_matrix(lage)
	ci.draw_polygon(f[0], _pudding_farben(sorte, a))
	for i in _rillen.size():
		ci.draw_polyline(_rillen[i], Color(farbe.darkened(0.22), 0.4 * a), 3.2, true)
	# Licht scheint durch den Wackelpudding
	_weich_hier(ci, Vector2(7, -11), Vector2(20, 13), Color(farbe.lightened(0.6), 0.75 * a))
	_weich_hier(ci, Vector2(-3, -30), Vector2(17, 12), Color(farbe.lightened(0.4), 0.5 * a))
	for i in 4:   # Bläschen steigen auf
		var t := fposmod(zeit * (0.16 + i * 0.05) + i * 0.31, 1.0)
		var m := Vector2(-13.0 + i * 8.6 + sin(zeit * 2.0 + i) * 1.5, -5.0 - t * 30.0)
		var r := 1.5 + i % 3 * 0.8
		ci.draw_texture_rect(_bild("ring"), Rect2(m - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1, 1, 1, 0.6 * a * (1.0 - t)))
	ci.draw_polyline(f[1], Color(dunkel, a), 2.8, true)
	ci.draw_colored_polygon(_glanz, Color(1, 1, 1, 0.72 * a))
	_weich_hier(ci, Vector2(12, -36), Vector2(5, 3.4), Color(1, 1, 1, 0.8 * a))
	ci.draw_set_transform_matrix(grund)
	_glibber_gesicht(ci, fuss + Vector2(blick * 5.0 * s * breit + neig * h * 0.27, -h * 0.52), s, breit, hoch, blick, gesicht, zeit, sorte, a)
	if hoch > 0.5:
		_deko(ci, fuss + Vector2(neig * h * 0.5, -h + 1.0 * s), s, sorte, zeit, a)


static func _weich_hier(ci: CanvasItem, m: Vector2, r: Vector2, farbe: Color) -> void:
	ci.draw_texture_rect(_bild("weich"), Rect2(m - r, r * 2.0), false, farbe)


static var _pfarben := {}

static func _pudding_farben(sorte: int, a: float) -> PackedColorArray:
	var name := sorte * 100 + int(a * 50.0)
	if not _pfarben.has(name):
		var farbe: Color = FARBEN[sorte]
		var c := PackedColorArray()
		for p in _pudding[0][0]:
			var t := clampf(-p.y / 44.0 * 0.75 - p.x / 25.0 * 0.25, -0.2, 1.0)   # oben links hell, unten rechts satt
			c.append(Color(farbe.darkened(0.26).lerp(farbe.lightened(0.16), t), (0.9 if t > 0.4 else 0.95) * a))
		_pfarben[name] = c
	return _pfarben[name]


static func _glibber_gesicht(ci: CanvasItem, m: Vector2, s: float, breit: float, hoch: float, blick: float, gesicht: String, zeit: float, sorte: int, a: float) -> void:
	var d := Color(DUNKEL, a)
	for seite in [-1.0, 1.0]:
		var auge := m + Vector2(seite * 9.2 * s * breit, 0)
		weich(ci, m + Vector2(seite * 15.5 * breit, 8.5) * s, Vector2(6.5, 4.5) * s, Color(1, 0.35, 0.45, 0.55 * a))
		if gesicht == "autsch" or gesicht == "platt":
			for k in [-1.0, 1.0]:
				ci.draw_line(auge + Vector2(-4.4, -4.4 * k) * s, auge + Vector2(4.4, 4.4 * k) * s, d, 3.0 * s, true)
		elif gesicht == "jubel":
			ci.draw_arc(auge + Vector2(0, 2) * s, 5.4 * s, PI + 0.15, TAU - 0.15, 8, d, 3.2 * s, true)
		elif fmod(zeit + sorte * 0.7, 3.4) < 0.12:   # blinzeln
			ci.draw_line(auge + Vector2(-5.4, 0.5) * s, auge + Vector2(5.4, 0.5) * s, d, 3.0 * s, true)
		else:
			ovalflaeche(ci, auge, Vector2(6.6, 7.6) * s, Color(1, 1, 1, a), 1.8 * s, 0.05)
			var schau := auge + Vector2(blick * 2.2, 0.6) * s
			scheibe(ci, schau, 4.2 * s, d)
			scheibe(ci, schau + Vector2(-1.4, -1.7) * s, 1.6 * s, Color(1, 1, 1, a))
			scheibe(ci, schau + Vector2(1.4, 1.5) * s, 0.8 * s, Color(1, 1, 1, 0.8 * a))
	var mund := m + Vector2(blick * 1.5 * s, 10.0 * s * hoch)
	if gesicht == "jubel":
		oval(ci, mund, Vector2(6.4, 6.0) * s, d)
		oval(ci, mund + Vector2(0, 2.6) * s, Vector2(4.2, 2.8) * s, Color(1, 0.45, 0.5, a))
		ci.draw_line(mund + Vector2(-3.8, -3.6) * s, mund + Vector2(3.8, -3.6) * s, Color(1, 1, 1, a), 2.2 * s, true)
	elif gesicht == "froh":
		ci.draw_arc(mund + Vector2(0, -4) * s, 5.8 * s, 0.25, PI - 0.25, 9, d, 2.8 * s, true)
	else:
		ci.draw_arc(mund + Vector2(0, 4) * s, 5 * s, PI + 0.3, TAU - 0.3, 8, d, 2.8 * s, true)


# Jede Sorte hat etwas anderes auf dem Kopf, damit man sich auch bei zehn Leuten wiederfindet
static func _deko(ci: CanvasItem, o: Vector2, s: float, sorte: int, zeit: float, a: float) -> void:
	var w := sin(zeit * 6.0) * 2.0
	match sorte:
		0:   # Kirsche mit Stiel und Blatt
			ci.draw_arc(o + Vector2(11, -15) * s, 12 * s, PI, PI * 1.6, 8, Color(0.25, 0.42, 0.12, a), 3 * s, true)
			flaeche(ci, o + Vector2(9, -25) * s, s, [Vector2(-7, 0), Vector2(0, -5), Vector2(9, -2), Vector2(1, 3)], Color(0.35, 0.68, 0.22, a), 1.6 * s)
			ovalflaeche(ci, o + Vector2(0, -7) * s, Vector2(9.6, 9.2) * s, Color(0.86, 0.06, 0.16, a), 2.2 * s)
			scheibe(ci, o + Vector2(-3.4, -10.5) * s, 2.6 * s, Color(1, 1, 1, 0.85 * a))
		1:   # Cocktail-Schirmchen
			ci.draw_line(o, o + Vector2(6 + w, -26) * s, Color(0.55, 0.35, 0.16, a), 2.8 * s, true)
			var spitze := o + Vector2(7 + w, -34) * s
			for i in 4:
				var l := Vector2(-15 + i * 10.0, 17.0 + (2.5 if i in [1, 2] else 0.0) - i * 0.4) * s
				var r := Vector2(-15 + (i + 1) * 10.0, 17.0 + (2.5 if i in [0, 1] else 0.0) - (i + 1) * 0.4) * s
				ci.draw_colored_polygon(PackedVector2Array([spitze, spitze + l, spitze + r]), Color("ff5f8f", a) if i % 2 else Color("3fd0e8", a))
			ci.draw_line(spitze + Vector2(-15, 17) * s, spitze + Vector2(25, 15.4) * s, Color(DUNKEL, 0.5 * a), 1.6 * s, true)
			scheibe(ci, spitze, 2.4 * s, Color(1, 0.85, 0.2, a))
		2:   # Waldmeister-Blätter
			for r in [-1.0, 0.0, 1.0]:
				var spitz := Vector2(r * 21 + w * 0.6, -13 if r != 0.0 else -22) * s
				var quer := spitz.orthogonal().normalized() * 6.0 * s
				ci.draw_polygon(PackedVector2Array([o, o + spitz * 0.55 + quer, o + spitz, o + spitz * 0.55 - quer]),
					PackedColorArray([Color(0.12, 0.4, 0.12, a), Color(0.25, 0.62, 0.2, a), Color(0.5, 0.82, 0.3, a), Color(0.2, 0.55, 0.18, a)]))
				ci.draw_line(o, o + spitz * 0.85, Color(0.08, 0.3, 0.1, a), 1.5 * s, true)
		3:   # Propellermütze
			flaeche(ci, o, s, [Vector2(-15, 2), Vector2(-12, -7), Vector2(0, -12), Vector2(12, -7), Vector2(15, 2), Vector2(0, 5)], Color(1, 0.28, 0.25, a), 2.0 * s)
			flaeche(ci, o, s, [Vector2(-5, 3), Vector2(-4, -8), Vector2(0, -11), Vector2(4, -8), Vector2(5, 3)], Color(1, 0.86, 0.2, a), 1.2 * s)
			var p := cos(zeit * 14.0) * 18.0
			ci.draw_line(o + Vector2(0, -10) * s, o + Vector2(0, -17) * s, Color(DUNKEL, a), 3 * s, true)
			for r in [-1.0, 1.0]:
				ovalflaeche(ci, o + Vector2(r * p * 0.55, -18) * s, Vector2(absf(p) * 0.52 + 1.0, 3.0) * s, Color("3fa0ff", a) if r > 0 else Color("ffe45c", a), 1.4 * s)
		4:   # Krone mit Juwelen
			eckig(ci, o, [Vector2(-14, 2) * s, Vector2(-17, -15) * s, Vector2(-7, -7) * s, Vector2(0, -20) * s, Vector2(7, -7) * s, Vector2(17, -15) * s, Vector2(14, 2) * s], Color(1, 0.82, 0.2, a), 2.2 * s, 0.24)
			for i in 3:
				scheibe(ci, o + Vector2([-17, 0, 17][i], [-16, -21, -16][i]) * s, 2.8 * s, Color(1, 0.95, 0.6, a))
				scheibe(ci, o + Vector2(-8 + i * 8, -2.5) * s, 2.3 * s, [Color("ff4f6f", a), Color("4fd0ff", a), Color("6fe06a", a)][i])
		5:   # Kerze mit Flamme
			eckig(ci, o, [Vector2(-4.6, 1) * s, Vector2(-4.6, -19) * s, Vector2(4.6, -19) * s, Vector2(4.6, 1) * s], Color(1, 1, 1, a), 2.0 * s)
			for i in 3:
				ci.draw_line(o + Vector2(-4, -3 - i * 6) * s, o + Vector2(4, -6 - i * 6) * s, Color(1, 0.4, 0.55, a), 2.4 * s, true)
			weich(ci, o + Vector2(w * 0.4, -26) * s, Vector2(19, 19) * s, Color(1, 0.75, 0.25, 0.6 * a))
			flaeche(ci, o + Vector2(w * 0.4, -26) * s, s, [Vector2(0, -10), Vector2(4.6, 1), Vector2(0, 6), Vector2(-4.6, 1)], Color(1, 0.62, 0.12, a), 0.0)
			scheibe(ci, o + Vector2(w * 0.3, -24) * s, 2.6 * s, Color(1, 1, 0.75, a))
		6:   # Sahnehaube mit Streuseln
			for k in 4:
				ovalflaeche(ci, o + Vector2(w * 0.2 * k, 1.0 - k * 5.6) * s, Vector2(14.5 - k * 3.4, 6.4 - k * 0.7) * s, Color(1, 0.99, 0.94, a), 1.8 * s, 0.12)
			for i in 6:
				var p := o + Vector2(-9 + (i * 7) % 19, 0 - (i * 5) % 14) * s
				ci.draw_line(p, p + Vector2.from_angle(i * 1.9) * 3.4 * s, Color(FARBEN[(i * 3) % 9], a), 2.0 * s, true)
		7:   # Schleife mit Punkten
			for r in [-1.0, 1.0]:
				flaeche(ci, o + Vector2(0, -6) * s, s, [Vector2(r * 1, 0), Vector2(r * 8, -9), Vector2(r * 19, -11), Vector2(r * 17, 0), Vector2(r * 19, 9), Vector2(r * 8, 7)], Color(1, 0.32, 0.56, a), 2.0 * s)
				scheibe(ci, o + Vector2(r * 12, -9) * s, 1.8 * s, Color(1, 1, 1, 0.9 * a))
				scheibe(ci, o + Vector2(r * 14, -2) * s, 1.5 * s, Color(1, 1, 1, 0.9 * a))
			ovalflaeche(ci, o + Vector2(0, -6) * s, Vector2(5, 5.6) * s, Color(0.85, 0.16, 0.42, a), 1.8 * s)
		8:   # Fühler mit leuchtenden Kugeln
			for r in [-1.0, 1.0]:
				var e := o + Vector2(r * 12 + w, -21) * s
				ci.draw_line(o + Vector2(r * 5, 2) * s, e, Color(DUNKEL, a), 3 * s, true)
				weich(ci, e, Vector2(12, 12) * s, Color(1, 0.9, 0.3, 0.6 * a))
				ovalflaeche(ci, e, Vector2(5.4, 5.4) * s, Color(1, 0.88, 0.25, a), 1.6 * s)
		9:   # Zylinder
			eckig(ci, o, [Vector2(-11, -2) * s, Vector2(-12.5, -25) * s, Vector2(12.5, -25) * s, Vector2(11, -2) * s], Color(0.2, 0.12, 0.3, a), 2.0 * s, 0.3)
			ovalflaeche(ci, o + Vector2(0, -25) * s, Vector2(12.5, 3.2) * s, Color(0.3, 0.2, 0.42, a), 1.6 * s)
			eckig(ci, o, [Vector2(-11.3, -5) * s, Vector2(-11.7, -11) * s, Vector2(11.7, -11) * s, Vector2(11.3, -5) * s], Color(1, 0.3, 0.4, a), 1.0 * s)
			ovalflaeche(ci, o + Vector2(0, -1) * s, Vector2(19, 4) * s, Color(0.2, 0.12, 0.3, a), 1.8 * s)


static var _stern_form := PackedVector2Array()

static func stern(ci: CanvasItem, m: Vector2, r: float, farbe := Color("ffe45c"), dreh := 0.0) -> void:
	if r < 1.0:
		return
	if _stern_form.is_empty():
		for i in 10:
			_stern_form.append(Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * (1.0 if i % 2 == 0 else 0.52))
	_hin(ci, m, Vector2(r, r), dreh)
	ci.draw_colored_polygon(_stern_form, farbe)
	ci.draw_set_transform_matrix(grund)


# Der Zuckerstern zum Einsammeln: mit Schein, Rand und Glanz
static func zuckerstern(ci: CanvasItem, m: Vector2, zeit: float) -> void:
	var dreh := sin(zeit * 2.0 + m.x) * 0.3
	weich(ci, m, Vector2(34, 34), Color(1, 0.9, 0.35, 0.45 + 0.12 * sin(zeit * 4.0 + m.x)))
	stern(ci, m, 20.5, Color("a85a10"), dreh)
	stern(ci, m, 16.5, Color("ffcf3a"), dreh)
	stern(ci, m + Vector2(-1.5, -2), 10.5, Color("fff2a0"), dreh)
	scheibe(ci, m + Vector2(-5, -6), 2.2, Color.WHITE)


# Bildchen für die Überraschungen
static func ding(ci: CanvasItem, m: Vector2, s: float, was: String) -> void:
	match was:
		"chili":
			flaeche(ci, m, s, [Vector2(-12, -9), Vector2(-3, -15), Vector2(7, -9), Vector2(13, 4), Vector2(11, 19), Vector2(3, 10), Vector2(-7, 2)], Color("ff3b30"), 2.2 * s, 0.22)
			ci.draw_line(m + Vector2(-6, -8) * s, m + Vector2(4, 3) * s, Color(1, 1, 1, 0.6), 2.6 * s, true)
			flaeche(ci, m + Vector2(-7, -13) * s, s, [Vector2(-7, 2), Vector2(-2, -4), Vector2(6, -2), Vector2(4, 4), Vector2(-3, 5)], Color("4fae3a"), 1.6 * s)
			ci.draw_line(m + Vector2(-8, -16) * s, m + Vector2(-12, -22) * s, Color("3a7a2a"), 4 * s, true)
		"sahne":
			for k in 4:
				ovalflaeche(ci, m + Vector2(0, 11 - k * 8) * s, Vector2(18 - k * 4, 7.4 - k * 0.8) * s, Color("fffbee"), 1.8 * s, 0.12)
			ovalflaeche(ci, m + Vector2(0, -19) * s, Vector2(4.8, 4.8) * s, Color("ff3b60"), 1.6 * s)
			scheibe(ci, m + Vector2(-1.5, -20.5) * s, 1.3 * s, Color.WHITE)
		"riese":   # Pilz
			flaeche(ci, m + Vector2(0, 10) * s, s, [Vector2(-6, -9), Vector2(6, -9), Vector2(8, 7), Vector2(0, 10), Vector2(-8, 7)], Color("fff2d8"), 2.0 * s)
			flaeche(ci, m + Vector2(0, -3) * s, s, [Vector2(-19, 6), Vector2(-15, -9), Vector2(0, -16), Vector2(15, -9), Vector2(19, 6), Vector2(0, 9)], Color("ff5048"), 2.2 * s, 0.22)
			for p in [Vector2(-8, -7), Vector2(4, -12), Vector2(11, -3), Vector2(0, -2)]:
				ovalflaeche(ci, m + p * s, Vector2(3.6, 3.2) * s, Color.WHITE, 0.0, 0.05)
		"gummi":
			ovalflaeche(ci, m, Vector2(15, 15) * s, Color("ff8fd6"), 2.2 * s)
			scheibe(ci, m + Vector2(-5, -6) * s, 4 * s, Color(1, 1, 1, 0.85))
			ci.draw_arc(m, 10 * s, 0.3, 1.5, 8, Color("d85aa8"), 2.4 * s, true)
		"?":   # Geschenk
			weich(ci, m, Vector2(38, 38) * s, Color(0.75, 0.5, 1.0, 0.6))
			flaeche(ci, m, s, [Vector2(-19, -19), Vector2(0, -21), Vector2(19, -19), Vector2(21, 0), Vector2(19, 19), Vector2(0, 21), Vector2(-19, 19), Vector2(-21, 0)], Color("a35cff"), 2.8 * s, 0.2)
			ci.draw_rect(Rect2(m + Vector2(-15, -15) * s, Vector2(30, 30) * s), Color(1, 1, 1, 0.45), false, 2.0 * s)
			for d in [-1.0, 1.0]:
				flaeche(ci, m + Vector2(0, -21) * s, s, [Vector2(0, 0), Vector2(d * 5, -8), Vector2(d * 13, -7), Vector2(d * 11, 0)], Color("ffe45c"), 1.6 * s)
			text(ci, m + Vector2(0, 12) * s, "?", int(34 * s), Color("ffe45c"), 40 * s)


# =================================================================
#  DER GIERIGE RIESENLÖFFEL (m = Mitte der Löffelschale)
# =================================================================

static func loeffel(c: CanvasItem, m: Vector2, s: float, zeit: float, boese: bool) -> void:
	# Stiel aus poliertem Silber
	var a := m + Vector2(-46, -205) * s
	var b := m + Vector2(-336, -1100) * s
	for z in [[80.0, Color("3f4a63"), 0.0], [68.0, Color("9aa8c4"), 0.0], [34.0, Color("e9f0fa"), -9.0], [10.0, Color.WHITE, -15.0], [9.0, Color("66738f"), 26.0]]:
		c.draw_line(a + Vector2(z[2], 0) * s, b + Vector2(z[2], 0) * s, z[1], z[0] * s, true)
	# Schale mit dickem Rand und gewölbtem Inneren
	weich(c, m + Vector2(30, 20) * s, Vector2(260, 350) * s, Color(0.2, 0.05, 0.25, 0.5))
	oval(c, m, Vector2(168, 268) * s, Color("3f4a63"))
	ovalflaeche(c, m, Vector2(161, 261) * s, Color("d4deee"), 0.0, 0.24)
	ovalflaeche(c, m + Vector2(9, 11) * s, Vector2(134, 226) * s, Color("8d9bb8"), 0.0, -0.3)
	weich(c, m + Vector2(-64, -112) * s, Vector2(60, 120) * s, Color(1, 1, 1, 0.75))
	weich(c, m + Vector2(82, 132) * s, Vector2(56, 80) * s, Color(1, 1, 1, 0.45))
	c.draw_arc(m, 150 * s, PI * 0.86, PI * 1.2, 16, Color(1, 1, 1, 0.8), 9 * s, true)
	# Sein hungriges Gesicht
	for d in [-1.0, 1.0]:
		var auge := m + Vector2(36 + d * 48, -72) * s
		weich(c, auge, Vector2(66, 66) * s, Color(0.15, 0.05, 0.2, 0.5) if not boese else Color(1, 0.1, 0.1, 0.55))
		scheibe(c, auge, 42 * s, DUNKEL)
		scheibe(c, auge, 36 * s, Color.WHITE if not boese else Color("ffe0d0"))
		var schau := auge + Vector2(13 + sin(zeit * 1.3) * 3.0, 6) * s
		scheibe(c, schau, (18 if not boese else 13) * s, Color("5a2f8a") if not boese else Color("ff1f2f"))
		scheibe(c, schau, (9 if not boese else 6) * s, Color("140818"))
		scheibe(c, schau + Vector2(-5, -6) * s, 4.4 * s, Color.WHITE)
		if boese:   # rote Äderchen
			for i in 3:
				var w := 2.4 + i * 0.5
				c.draw_line(auge + Vector2.from_angle(w) * 34 * s, auge + Vector2.from_angle(w + 0.2) * 20 * s, Color(0.9, 0.15, 0.15, 0.6), 2.0 * s, true)
		c.draw_line(auge + Vector2(-38, -46 if d > 0 else -64) * s, auge + Vector2(38, -64 if d > 0 else -30) * s, Color("2a1236"), 17 * s, true)
	var maul := m + Vector2(42, 70) * s
	var auf := 30.0 + 15.0 * absf(sin(zeit * 7.0)) + (36.0 if boese else 0.0)
	oval(c, maul, Vector2(84, auf + 7.0) * s, Color("2a1236"))
	oval(c, maul, Vector2(76, auf) * s, Color("5a0f22"))
	oval(c, maul + Vector2(0, auf * 0.5) * s, Vector2(46, auf * 0.46) * s, Color("ff5a78"))
	c.draw_line(maul + Vector2(0, auf * 0.3) * s, maul + Vector2(0, auf * 0.85) * s, Color("c83a58"), 3.0 * s, true)
	for i in 5:   # Zähne oben und unten
		var x := -50.0 + i * 25.0
		var y := auf * sqrt(maxf(1.0 - pow(x / 76.0, 2.0), 0.0))
		c.draw_colored_polygon(PackedVector2Array([maul + Vector2(x - 11, -y) * s, maul + Vector2(x + 11, -y) * s, maul + Vector2(x, -y + 21 + (7 if i in [1, 3] else 0)) * s]), Color("fffdf0"))
		if i in [1, 2, 3]:
			c.draw_colored_polygon(PackedVector2Array([maul + Vector2(x - 8, y) * s, maul + Vector2(x + 8, y) * s, maul + Vector2(x, y - 14) * s]), Color("f0e8d8"))
	var tropf := fposmod(zeit * 0.9, 1.0)   # ihm läuft das Wasser im Mund zusammen
	c.draw_line(maul + Vector2(46, auf * 0.6) * s, maul + Vector2(48, auf * 0.6 + 40 + tropf * 26) * s, Color(0.7, 0.92, 1.0, 0.85), 7 * s, true)
	scheibe(c, maul + Vector2(48, auf * 0.6 + 44 + tropf * 26) * s, 8 * s, Color(0.7, 0.92, 1.0, 0.9))
