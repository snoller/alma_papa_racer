extends RefCounted
# Oma zum Aufpassen im Urlaub. Eine Kopie vom Maler aus "Kein Handy bei Tisch" (dort wohnt sie eigentlich).

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
const FARBEN := [Color("e8503a"), Color("f2a71b"), Color("4fae4a"), Color("2f8fd8"), Color("8a5cd0"),
	Color("ef7fa8"), Color("17a99a"), Color("c9b400"), Color("6b7a90"), Color("a8623a")]
const HAUT := [Color("f6cfa6"), Color("8d5a3b"), Color("e8b088"), Color("c98c5e"), Color("5e3a26"),
	Color("f9d9bd"), Color("b87a50"), Color("f0c39a"), Color("d9a273"), Color("7a4b30")]
const HAARE := [Color("5a3018"), Color("1f1712"), Color("e8b83a"), Color("2b1c14"), Color("3a2a20"),
	Color("c8502a"), Color("1f1712"), Color("8a5a30"), Color("dcdcdc"), Color("2b1c14")]
# ================================================================
const DUNKEL := Color("2a2140")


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


# Arm mit Ellbogen (beuge: positiv = Ellbogen nach rechts, negativ = nach links). Ärmel bis zum Handgelenk (lang = 1) oder nur am Oberarm (lang = 0)
static func arm(ci: CanvasItem, schulter: Vector2, hand: Vector2, s: float, aermel: Color, haut: Color, beuge := 1.0, lang := 0.6, dick := 1.0) -> void:
	var weg := hand - schulter
	var halb := maxf(weg.length() / 2.0, 0.01)
	var knochen := maxf(halb * 1.03, 29.0 * s)
	var quer_zu := weg.normalized().orthogonal()
	if quer_zu.dot(Vector2(signf(beuge), 0.8)) < 0.0:
		quer_zu = -quer_zu
	var ellbogen := schulter + weg / 2.0 + quer_zu * absf(beuge) * sqrt(maxf(knochen * knochen - halb * halb, 0.0))
	var ende := ellbogen.lerp(hand, lang)
	var b := 17.0 * s * dick
	for pass_nr in 2:   # erst der dunkle Umriss, dann die Farbe
		var plus := 4.0 * s if pass_nr == 0 else 0.0
		var ha := haut.darkened(0.5) if pass_nr == 0 else haut
		var ae := aermel.darkened(0.52) if pass_nr == 0 else aermel
		ci.draw_line(ellbogen, hand, ha, b * 0.62 + plus, true)
		scheibe(ci, schulter, (b + plus) / 2.0, ae)
		ci.draw_line(schulter, ellbogen, ae, b + plus, true)
		scheibe(ci, ellbogen, (b * 0.92 + plus) / 2.0, ae)
		if lang > 0.0:
			ci.draw_line(ellbogen, ende, ae, b * 0.86 + plus, true)
	# Licht auf dem Ärmel und ein Bündchen
	var seite := Vector2(-0.22, -0.2) * b
	ci.draw_line(schulter + seite, ellbogen + seite, Color(aermel.lightened(0.3), 0.55), b * 0.26, true)
	if lang > 0.0:
		var quer := (hand - ellbogen).normalized().orthogonal() * b * 0.46
		ci.draw_line(ende - quer, ende + quer, aermel.darkened(0.25), 4.5 * s, true)


# Hand. wie: "flach" (liegt auf dem Tisch), "faust" (hält etwas), "zeigt" (Zeigefinger), "offen" (winkt)
static func hand(ci: CanvasItem, m: Vector2, richtung: Vector2, s: float, haut: Color, wie: String) -> void:
	var r := richtung.normalized()
	var q := r.orthogonal()
	var rand := haut.darkened(0.5)
	var finger := []   # [Anfang, Ende]
	match wie:
		"flach":
			for i in 4:
				finger.append([m + (r * 3.0 + q * (i - 1.5) * 4.1) * s, m + (r * (13.5 - absf(i - 1.4) * 1.8) + q * (i - 1.5) * 4.8) * s])
			finger.append([m + q * 5.0 * s, m + (q * 10.5 + r * 5.0) * s])
		"offen":
			for i in 4:
				finger.append([m, m + r.rotated((i - 1.5) * 0.33) * (16.0 - absf(i - 1.5) * 1.6) * s])
			finger.append([m, m + r.rotated(1.25) * 12.0 * s])
		"zeigt":
			finger.append([m, m + r * 21.0 * s])
			finger.append([m, m + (q * 8.5 + r * 4.0) * s])
		"faust":
			finger.append([m, m + (r * 6.0 + q * 6.0) * s])
	for f in finger:
		ci.draw_line(f[0], f[1], rand, 7.6 * s, true)
		scheibe(ci, f[1], 3.8 * s, rand)
	scheibe(ci, m, 9.6 * s, rand)
	for f in finger:
		ci.draw_line(f[0], f[1], haut, 4.8 * s, true)
		scheibe(ci, f[1], 2.4 * s, haut.lightened(0.08))
	scheibe(ci, m, 7.8 * s, haut)
	scheibe(ci, m + Vector2(-2, -2.4) * s, 3.6 * s, Color(haut.lightened(0.28), 0.6))
	if wie in ["faust", "zeigt"]:   # eingeklappte Finger
		for i in 3:
			var a := m + (q * (i - 1.3) * 4.4 + r * 2.0) * s
			ci.draw_line(a, a + r * 5.0 * s, Color(rand, 0.75), 1.6 * s, true)


static func loeffel(ci: CanvasItem, griff: Vector2, spitze: Vector2, s: float, inhalt := Color.TRANSPARENT) -> void:
	var r := (spitze - griff).normalized()
	ci.draw_line(griff - r * 9.0 * s, spitze, Color("6f7b90"), 5.4 * s, true)
	ci.draw_line(griff - r * 9.0 * s, spitze, Color("e6ecf4"), 3.0 * s, true)
	ovalflaeche(ci, spitze + r * 5.0 * s, Vector2(6.4, 7.4) * s, Color("d3dbe6"), 1.5 * s)
	if inhalt.a > 0.0:
		oval(ci, spitze + (r * 4.5 + Vector2(0, -2.5)) * s, Vector2(5.4, 5.0) * s, inhalt)


# =================================================================
#  DIE GÄSTE
# =================================================================

# Zehn verschiedene Looks: Frisur, Oberteil und was sonst noch dazugehört
const LOOKS := [
	{"haar": "lang", "kleid": "ringel"}, {"haar": "locken", "kleid": "kapuze"}, {"haar": "scheitel", "kleid": "hemd"},
	{"haar": "lang", "kleid": "sterne", "reif": Color("ffe45c")}, {"haar": "afro", "kleid": "hemd", "brille": Color("2a2140")},
	{"haar": "zoepfe", "kleid": "punkte", "sprossen": true}, {"haar": "strubbel", "kleid": "ringel"}, {"haar": "locken", "kleid": "latz", "sprossen": true},
	{"haar": "kranz", "kleid": "weste", "schnurrbart": true, "brille": Color("7a5a2a")}, {"haar": "dutt", "kleid": "kapuze"}]


# Ein Gast von der Hüfte aufwärts (o = Tischkante vor ihm).
# w: "zeit", "handy" (Sekunden, <0 = weg), "erlaubt", "isst", "traurig", "jubel", "blick" (-1 bis 1), "dunkel",
#    "tisch" (sitzt am Tisch, die Hände liegen darauf), "essen" (Farbe auf dem Löffel),
#    "teil": "koerper" (hinter dem Tisch) oder "arme" (davor), ohne Angabe beides
static func gast(ci: CanvasItem, o: Vector2, s: float, sorte: int, w := {}) -> void:
	sorte = posmod(sorte, 10)
	var zeit: float = w.get("zeit", 0.0)
	var atmen := (absf(sin(zeit * 9.0)) * 9.0 if w.get("jubel", false) else sin(zeit * 1.7) * 1.5) * s
	var teil: String = w.get("teil", "")
	if teil != "arme":
		_gast_koerper(ci, o - Vector2(0, atmen), s, sorte, w)
	# Heimlich am Handy: Die Arme verschwinden unterm Tisch, also hinter der Tischkante
	var heimlich: bool = w.get("handy", -1.0) >= 0.0 and not w.get("erlaubt", false)
	if teil.is_empty() or (teil == "koerper") == heimlich:
		_gast_arme(ci, o - Vector2(0, atmen * 0.5), s, sorte, w, heimlich)
	if teil != "arme" and w.get("handy", -1.0) >= 0.0:
		_handyschein(ci, o - Vector2(0, atmen), s, w)


static func _gast_arme(ci: CanvasItem, o: Vector2, s: float, sorte: int, w: Dictionary, heimlich: bool) -> void:
	var zeit: float = w.get("zeit", 0.0)
	var haut: Color = HAUT[sorte]
	var stoff: Color = FARBEN[sorte]
	var lang := 0.72 if LOOKS[sorte]["kleid"] in ["kapuze", "hemd", "ringel"] else 0.0
	if LOOKS[sorte]["kleid"] in ["weste", "latz"]:
		stoff = Color("f4efe4")
		lang = 0.7
	var links := o + Vector2(-32, -27) * s
	var rechts := o + Vector2(32, -27) * s
	var tief := 24.0 if w.get("tisch", false) else 12.0
	if w.get("jubel", false):
		for d in [-1.0, 1.0]:
			var h := o + Vector2(d * (54.0 + sin(zeit * 9.0 + d) * 5.0), -92.0 - absf(sin(zeit * 9.0)) * 8.0) * s
			arm(ci, o + Vector2(d * 32, -27) * s, h, s, stoff, haut, d * 0.8, lang)
			hand(ci, h, Vector2(d * 0.25, -1), s, haut, "offen")
	elif heimlich:   # beide Hände unterm Tisch
		for d in [-1.0, 1.0]:
			arm(ci, o + Vector2(d * 32, -27) * s, o + Vector2(d * 9, 20) * s, s, stoff, haut, d * 0.7, lang)
	elif w.get("handy", -1.0) >= 0.0:   # ganz offiziell: Handy in beiden Händen, man sieht die Rückseite
		var m := o + Vector2(0, -8 + sin(zeit * 2.0) * 1.5) * s
		for d in [-1.0, 1.0]:
			arm(ci, o + Vector2(d * 32, -27) * s, m + Vector2(d * 17, 8) * s, s, stoff, haut, d * 1.0, lang)
		flaeche(ci, m, s, [Vector2(-14, -25), Vector2(14, -25), Vector2(15, 0), Vector2(14, 25), Vector2(-14, 25), Vector2(-15, 0)], Color("3a3358"), 2.0 * s)
		scheibe(ci, m + Vector2(-7, -17) * s, 3.4 * s, Color("14101f"))
		scheibe(ci, m + Vector2(-7, -17) * s, 1.6 * s, Color("6fa8d8"))
		herz(ci, m + Vector2(0, 5) * s, 5.0 * s, Color("ff6f9a"))
		for d in [-1.0, 1.0]:
			hand(ci, m + Vector2(d * 17, 8) * s, Vector2(-d, -0.4), s * 0.9, haut, "faust")
	elif w.get("isst", false):
		arm(ci, links, o + Vector2(-37, tief) * s, s, stoff, haut, -0.7, lang)
		hand(ci, o + Vector2(-37, tief) * s, Vector2(0.75, 0.55), s, haut, "flach")
		# Löffel vom Teller zum Mund
		var hoch := smoothstep(0.15, 0.85, 0.5 - 0.5 * cos(zeit * 9.0))
		var h := o + Vector2(lerpf(29.0, 27.0, hoch), lerpf(tief - 4.0, -47.0, hoch)) * s
		var spitze := o + Vector2(lerpf(12.0, 7.0, hoch), lerpf(tief + 8.0, -58.0, hoch)) * s
		arm(ci, rechts, h, s, stoff, haut, 1.0, lang)
		loeffel(ci, h, spitze, s, w.get("essen", Color("e8862a")) if hoch > 0.25 else Color.TRANSPARENT)
		hand(ci, h, Vector2(-0.9, -0.3), s, haut, "faust")
	elif w.get("traurig", false):   # Arme verschränkt
		arm(ci, rechts, o + Vector2(-19, 4) * s, s, stoff, haut, 0.75, lang)
		hand(ci, o + Vector2(-19, 4) * s, Vector2(-1, -0.3), s * 0.9, haut, "flach")
		arm(ci, links, o + Vector2(20, -2) * s, s, stoff, haut, -0.75, lang)
		hand(ci, o + Vector2(20, -2) * s, Vector2(1, -0.35), s * 0.9, haut, "flach")
	else:   # Hände neben dem Teller, eine trommelt ab und zu
		for d in [-1.0, 1.0]:
			var klopf := absf(sin(zeit * 11.0)) * 3.0 if d > 0.0 and fposmod(zeit + sorte * 1.3, 6.0) < 1.1 else 0.0
			var h := o + Vector2(d * 38, tief - klopf) * s
			arm(ci, o + Vector2(d * 32, -27) * s, h, s, stoff, haut, d * 0.75, lang)
			hand(ci, h, Vector2(-d * 0.7, 0.6), s, haut, "flach")


static func _gast_koerper(ci: CanvasItem, o: Vector2, s: float, sorte: int, w: Dictionary) -> void:
	var zeit: float = w.get("zeit", 0.0)
	var look: Dictionary = LOOKS[sorte]
	var handy: float = w.get("handy", -1.0)
	var blick: float = w.get("blick", 0.0)
	var haar: Color = HAARE[sorte]
	var haut: Color = HAUT[sorte]
	var stoff: Color = FARBEN[sorte]
	var runter := clampf(handy * 3.0, 0.0, 1.0) if handy >= 0.0 else 0.0
	var kopf := o + Vector2(blick * 5.0, -76 + runter * 8.0) * s
	_haar_hinten(ci, kopf, s, look["haar"], haar, zeit)
	_kleidung(ci, o, s, look["kleid"], stoff)
	# Hals und Ohren
	flaeche(ci, o + Vector2(blick * 2.0, -46) * s, s, [Vector2(-9, -12), Vector2(9, -12), Vector2(11, 3), Vector2(0, 9), Vector2(-11, 3)], haut.darkened(0.14), 0.0)
	for d in [-1.0, 1.0]:
		ovalflaeche(ci, kopf + Vector2(d * 25.5, 3) * s, Vector2(5.5, 7.5) * s, haut.darkened(0.06), 1.8 * s)
	flaeche(ci, kopf, s, [Vector2(0, -29), Vector2(19, -23), Vector2(26, -3), Vector2(21, 15), Vector2(9, 26), Vector2(0, 28), Vector2(-9, 26), Vector2(-21, 15), Vector2(-26, -3), Vector2(-19, -23)], haut, 2.2 * s, 0.13)
	_gesicht(ci, kopf + Vector2(blick * 6.0, runter * 6.0) * s, s, sorte, runter, w)
	_haar_vorne(ci, kopf, s, look["haar"], haar)
	if look.has("reif"):
		ci.draw_arc(kopf + Vector2(0, -4) * s, 26.5 * s, PI * 1.13, PI * 1.87, 18, look["reif"], 5.0 * s, true)
	if w.get("traurig", false):   # beleidigte Wölkchen
		for i in 3:
			ci.draw_line(kopf + Vector2(-10 + i * 10, -46) * s, kopf + Vector2(-14 + i * 10, -38 + sin(zeit * 4.0 + i) * 2.0) * s, Color(0.3, 0.3, 0.5, 0.6), 2.6 * s, true)


static func _gesicht(ci: CanvasItem, g: Vector2, s: float, sorte: int, runter: float, w: Dictionary) -> void:
	var zeit: float = w.get("zeit", 0.0)
	var look: Dictionary = LOOKS[sorte]
	var haut: Color = HAUT[sorte]
	var traurig: bool = w.get("traurig", false)
	var jubel: bool = w.get("jubel", false)
	var blick: float = w.get("blick", 0.0)
	var braue: Color = HAARE[sorte].darkened(0.15) if sorte != 8 else Color("b8b4bc")
	var blinzelt := fposmod(zeit + sorte * 0.7, 3.9) < 0.13
	for d in [-1.0, 1.0]:
		weich(ci, g + Vector2(d * 15.0, 9) * s, Vector2(9, 7) * s, Color(0.95, 0.3, 0.3, 0.42))
		var a := g + Vector2(d * 9.8, -2) * s
		if jubel or blinzelt:   # zugekniffen vor Freude
			ci.draw_arc(a + Vector2(0, 2) * s, 5.2 * s, PI + 0.25, TAU - 0.25, 10, DUNKEL, 2.6 * s, true)
		else:
			ovalflaeche(ci, a, Vector2(6.0, 7.2) * s, Color.WHITE, 1.4 * s, 0.05)
			var schau := a + Vector2(blick * 2.2, 0.6 + runter * 3.0) * s
			scheibe(ci, schau, 3.9 * s, [Color("5a3a1f"), Color("3a2a1a"), Color("3f7fb0"), Color("4a7a3a")][sorte % 4])
			scheibe(ci, schau, 2.2 * s, Color("100c18"))
			scheibe(ci, schau + Vector2(-1.4, -1.6) * s, 1.2 * s, Color.WHITE)
			if runter > 0.3 or traurig:   # Lider halb zu
				var p := PackedVector2Array()
				for i in 9:
					p.append(a + Vector2(cos(PI + i * PI / 8.0) * 6.6, sin(PI + i * PI / 8.0) * 7.8 + 1.0) * s)
				ci.draw_colored_polygon(p, haut.darkened(0.07))
				ci.draw_line(p[0], p[8], DUNKEL, 2.2 * s, true)
			else:
				ci.draw_arc(a, 6.6 * s, PI + 0.35, TAU - 0.35, 10, DUNKEL, 2.2 * s, true)
		var hebt := 3.5 if jubel or (runter > 0.5 and d > 0.0) else 0.0   # eine Braue hoch: verdächtig!
		var schief: float = (4.5 if traurig else 0.0) * d
		ci.draw_line(g + Vector2(d * 15.0, -13.0 - hebt + schief * 0.5) * s, g + Vector2(d * 5.0, -13.6 - hebt - schief * 0.5) * s, braue, 3.4 * s, true)
	ci.draw_arc(g + Vector2(0.5, 5.0) * s, 3.4 * s, 0.35, PI - 0.6, 8, haut.darkened(0.38), 2.2 * s, true)   # Nase
	if look.get("sprossen", false):
		for p in [[-15, 5], [-11, 7], [-14, 9], [15, 5], [11, 7], [14, 9]]:
			scheibe(ci, g + Vector2(p[0], p[1]) * s, 1.1 * s, haut.darkened(0.35))
	# Mund
	var m := g + Vector2(0, 15) * s
	if w.get("isst", false):
		var auf := 2.5 + 4.5 * (0.5 - 0.5 * cos(zeit * 9.0))
		ovalflaeche(ci, m, Vector2(6.0, auf) * s, Color("6a1a28"), 1.6 * s)
		oval(ci, m + Vector2(0, auf * 0.45) * s, Vector2(3.8, auf * 0.4) * s, Color("e8707a"))
	elif jubel:
		flaeche(ci, m, s, [Vector2(-9.5, -4), Vector2(0, -2.5), Vector2(9.5, -4), Vector2(6, 5), Vector2(0, 8), Vector2(-6, 5)], Color("6a1a28"), 1.6 * s)
		ci.draw_line(m + Vector2(-6.5, -1.6) * s, m + Vector2(6.5, -1.6) * s, Color.WHITE, 3.0 * s, true)
	elif traurig:
		ci.draw_arc(m + Vector2(0, 6) * s, 7.0 * s, PI + 0.4, TAU - 0.4, 10, Color("7a2a30"), 2.8 * s, true)
	elif w.get("handy", -1.0) >= 0.0:   # verdächtiges Grinsen
		ci.draw_arc(m + Vector2(2, -4) * s, 7.5 * s, 0.05, PI * 0.72, 12, Color("7a2a30"), 2.8 * s, true)
	else:
		ci.draw_arc(m + Vector2(0, -5) * s, 8.0 * s, 0.45, PI - 0.45, 12, Color("7a2a30"), 2.8 * s, true)
	if look.get("schnurrbart", false):
		for d in [-1.0, 1.0]:
			flaeche(ci, g + Vector2(d * 6.0, 11.5) * s, s, [Vector2(-d * 5.0, -2.5), Vector2(d * 4.0, -2.5), Vector2(d * 9.0, 2.0), Vector2(d * 2.0, 3.0), Vector2(-d * 5.0, 1.5)], Color("cfcbd2"), 1.4 * s)
	if look.has("brille"):
		for d in [-1.0, 1.0]:
			scheibe(ci, g + Vector2(d * 10.2, -1.5) * s, 9.0 * s, Color(0.85, 0.95, 1.0, 0.2))
			ci.draw_arc(g + Vector2(d * 10.2, -1.5) * s, 9.4 * s, 0, TAU, 22, look["brille"], 2.4 * s, true)
		ci.draw_line(g + Vector2(-1.5, -2.5) * s, g + Vector2(1.5, -2.5) * s, look["brille"], 2.4 * s, true)


static func _kleidung(ci: CanvasItem, o: Vector2, s: float, art: String, stoff: Color) -> void:
	var hell := stoff.lightened(0.42)
	var weiss := Color("f4efe4")
	flaeche(ci, o, s, [Vector2(-13, -45), Vector2(13, -45), Vector2(31, -38), Vector2(40, -20), Vector2(38, 6), Vector2(35, 32), Vector2(0, 36), Vector2(-35, 32), Vector2(-38, 6), Vector2(-40, -20), Vector2(-31, -38)], weiss if art in ["weste", "latz"] else stoff, 2.4 * s)
	match art:
		"ringel":
			for i in 4:
				var y := -24.0 + i * 14.0
				var b := 36.0 - absf(i - 1.0) * 1.2
				ci.draw_polyline(PackedVector2Array([o + Vector2(-b, y) * s, o + Vector2(-b * 0.4, y + 3.5) * s, o + Vector2(b * 0.4, y + 3.5) * s, o + Vector2(b, y) * s]), Color(hell, 0.9), 5.0 * s, true)
			ci.draw_arc(o + Vector2(0, -48) * s, 14.0 * s, 0.25, PI - 0.25, 14, stoff.darkened(0.2), 5.0 * s, true)
		"kapuze":
			flaeche(ci, o + Vector2(0, -40) * s, s, [Vector2(-26, 2), Vector2(-20, -9), Vector2(0, -4), Vector2(20, -9), Vector2(26, 2), Vector2(10, 13), Vector2(0, 16), Vector2(-10, 13)], stoff.lightened(0.1), 2.0 * s)
			for d in [-1.0, 1.0]:
				ci.draw_line(o + Vector2(d * 6, -28) * s, o + Vector2(d * 7, -10) * s, Color.WHITE, 2.6 * s, true)
				scheibe(ci, o + Vector2(d * 7, -9) * s, 2.4 * s, Color.WHITE)
			flaeche(ci, o + Vector2(0, 16) * s, s, [Vector2(-17, -9), Vector2(17, -9), Vector2(22, 8), Vector2(-22, 8)], stoff.darkened(0.1), 1.8 * s)
		"hemd":
			for d in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -38) * s, o + Vector2(d * 14, -48) * s, o + Vector2(d * 19, -34) * s, o + Vector2(d * 8, -28) * s]), hell)
			ci.draw_line(o + Vector2(0, -36) * s, o + Vector2(0, 32) * s, stoff.darkened(0.28), 2.0 * s, true)
			for i in 4:
				scheibe(ci, o + Vector2(0, -24 + i * 14) * s, 2.5 * s, Color("fff8e8"))
		"punkte":
			for i in 14:
				scheibe(ci, o + Vector2(-27 + (i * 17) % 56, -28 + int(i / 3.5) * 14 + (i % 2) * 5) * s, 3.2 * s, Color(hell, 0.95))
			for d in [-1.0, 1.0]:   # Bubikragen
				ovalflaeche(ci, o + Vector2(d * 9, -39) * s, Vector2(11, 6.5) * s, Color.WHITE, 1.4 * s, 0.05)
		"sterne":
			stern(ci, o + Vector2(0, -8) * s, 14.0 * s, Color("ffe45c"))
			for p in [[-22, -20], [23, -16], [-24, 12], [22, 16]]:
				stern(ci, o + Vector2(p[0], p[1]) * s, 5.5 * s, hell)
			ci.draw_arc(o + Vector2(0, -48) * s, 14.0 * s, 0.25, PI - 0.25, 14, hell, 4.5 * s, true)
		"latz":
			flaeche(ci, o, s, [Vector2(-19, -18), Vector2(19, -18), Vector2(23, 4), Vector2(35, 14), Vector2(34, 33), Vector2(0, 36), Vector2(-34, 33), Vector2(-35, 14), Vector2(-23, 4)], stoff, 2.0 * s)
			for d in [-1.0, 1.0]:
				ci.draw_line(o + Vector2(d * 17, -16) * s, o + Vector2(d * 24, -41) * s, stoff, 7.0 * s, true)
				scheibe(ci, o + Vector2(d * 16, -14) * s, 3.0 * s, Color("ffe45c"))
		"weste":
			for d in [-1.0, 1.0]:
				flaeche(ci, o, s, [Vector2(d * 15, -44), Vector2(d * 32, -36), Vector2(d * 38, -18), Vector2(d * 36, 32), Vector2(d * 5, 34), Vector2(d * 3, 0)], stoff, 2.0 * s)
			flaeche(ci, o + Vector2(0, -36) * s, s, [Vector2(-12, -6), Vector2(0, -2), Vector2(12, -6), Vector2(12, 6), Vector2(0, 2), Vector2(-12, 6)], Color("c8321f"), 1.6 * s)   # Fliege


static func _haar_hinten(ci: CanvasItem, k: Vector2, s: float, art: String, haar: Color, zeit: float) -> void:
	var tief := haar.darkened(0.14)
	match art:
		"lang":
			flaeche(ci, k, s, [Vector2(0, -34), Vector2(26, -26), Vector2(33, 2), Vector2(35, 34), Vector2(24, 46), Vector2(0, 40), Vector2(-24, 46), Vector2(-35, 34), Vector2(-33, 2), Vector2(-26, -26)], tief, 2.2 * s)
		"zoepfe":
			for d in [-1.0, 1.0]:
				var weht := roundf(sin(zeit * 2.2) * 2.5)
				flaeche(ci, k + Vector2(d * 33, 14) * s, s, [Vector2(0, -19), Vector2(9, -8), Vector2(9 + weht, 12), Vector2(weht, 27), Vector2(-9 + weht, 12), Vector2(-9, -8)], tief, 2.2 * s)
				scheibe(ci, k + Vector2(d * 31, -5) * s, 5.0 * s, Color("ff4f79"))
		"dutt":
			ovalflaeche(ci, k + Vector2(0, -36) * s, Vector2(14, 13) * s, haar, 2.2 * s)
			ci.draw_arc(k + Vector2(1, -36) * s, 7.0 * s, 0.4, 4.2, 14, haar.lightened(0.18), 2.0 * s, true)
		"afro":
			ovalflaeche(ci, k + Vector2(0, -12) * s, Vector2(37, 33) * s, haar, 2.2 * s)
		"kranz":
			for d in [-1.0, 1.0]:
				ovalflaeche(ci, k + Vector2(d * 25, -5) * s, Vector2(8, 12) * s, haar, 2.0 * s)


static func _haar_vorne(ci: CanvasItem, k: Vector2, s: float, art: String, haar: Color) -> void:
	var glanz := Color(haar.lightened(0.35), 0.55)
	match art:
		"lang":
			flaeche(ci, k, s, [Vector2(-29, 4), Vector2(-29, -18), Vector2(-12, -35), Vector2(12, -35), Vector2(29, -18), Vector2(29, 4), Vector2(22, -9), Vector2(4, -17), Vector2(-14, -11), Vector2(-23, -6)], haar, 2.2 * s)
			ci.draw_arc(k + Vector2(-2, -4) * s, 25.0 * s, PI * 1.2, PI * 1.5, 10, glanz, 3.4 * s, true)
		"scheitel", "dutt":
			flaeche(ci, k, s, [Vector2(-28, -2), Vector2(-28, -20), Vector2(-10, -35), Vector2(14, -34), Vector2(28, -18), Vector2(28, -2), Vector2(22, -12), Vector2(8, -15), Vector2(-10, -21), Vector2(-22, -12)], haar, 2.2 * s)
			ci.draw_arc(k + Vector2(0, -4) * s, 25.0 * s, PI * 1.22, PI * 1.55, 10, glanz, 3.4 * s, true)
		"zoepfe":
			flaeche(ci, k, s, [Vector2(-28, -1), Vector2(-27, -20), Vector2(-10, -34), Vector2(10, -34), Vector2(27, -20), Vector2(28, -1), Vector2(18, -14), Vector2(0, -22), Vector2(-18, -14)], haar, 2.2 * s)
			ci.draw_line(k + Vector2(0, -33) * s, k + Vector2(0, -22) * s, haar.darkened(0.3), 1.8 * s, true)
		"locken":
			for p in [[-25, -7, 9], [-22, -20, 11], [-9, -29, 12], [7, -30, 12], [21, -21, 11], [26, -7, 9], [0, -20, 9], [-13, -17, 8], [13, -17, 8]]:
				ovalflaeche(ci, k + Vector2(p[0], p[1]) * s, Vector2(p[2], p[2]) * s, haar, 2.0 * s)
				weich(ci, k + Vector2(p[0] - 3, p[1] - 3.5) * s, Vector2(p[2], p[2]) * 0.55 * s, glanz)
		"afro":
			flaeche(ci, k, s, [Vector2(-27, -4), Vector2(-24, -24), Vector2(0, -33), Vector2(24, -24), Vector2(27, -4), Vector2(17, -16), Vector2(0, -19), Vector2(-17, -16)], haar, 0.0)
			for i in 14:
				weich(ci, k + Vector2(-28 + (i * 23) % 57, -40 + (i * 11) % 26) * s, Vector2(5, 5) * s, Color(haar.lightened(0.3), 0.6))
		"strubbel":
			var p := PackedVector2Array([k + Vector2(-28, 1) * s])
			for i in 8:
				var a := PI * (1.04 + i * 0.131)
				p.append(k + Vector2(cos(a) * 27.0, sin(a) * 27.0 - 2.0) * s)
				p.append(k + Vector2(cos(a + 0.2) * 40.0, sin(a + 0.2) * 40.0 - 1.0) * s)
			p.append_array(PackedVector2Array([k + Vector2(28, 1) * s, k + Vector2(19, -13) * s, k + Vector2(11, -8) * s, k + Vector2(3, -17) * s, k + Vector2(-6, -9) * s, k + Vector2(-14, -16) * s, k + Vector2(-21, -8) * s]))
			form(ci, p, haar, 2.2 * s)
		"kranz":   # ein paar letzte Haare
			for i in 3:
				ci.draw_arc(k + Vector2(-6 + i * 6, -30) * s, 7.0 * s, PI * 1.1, PI * 1.7, 8, haar, 2.0 * s, true)
			weich(ci, k + Vector2(-8, -20) * s, Vector2(9, 5) * s, Color(1, 1, 1, 0.5))


# Das verräterische blaue Leuchten: je länger, desto heller. Bei Stromausfall sofort gut zu sehen
static func _handyschein(ci: CanvasItem, o: Vector2, s: float, w: Dictionary) -> void:
	var zeit: float = w.get("zeit", 0.0)
	var handy: float = w.get("handy", 0.0)
	var hell := clampf((handy - 0.4) / 5.0, 0.0, 0.72) * (0.78 + 0.22 * sin(zeit * 7.0)) + (0.3 if w.get("dunkel", false) else 0.0)
	if w.get("erlaubt", false):
		hell = 0.4
	weich(ci, o + Vector2(0, -58) * s, Vector2(42, 40) * s, Color(0.35, 0.78, 1.0, hell))
	weich(ci, o + Vector2(0, -4) * s, Vector2(46, 34) * s, Color(0.45, 0.85, 1.0, hell * 0.9))


static func handybild(ci: CanvasItem, m: Vector2, s: float) -> void:
	flaeche(ci, m, s, [Vector2(-19, -34), Vector2(19, -34), Vector2(21, 0), Vector2(19, 34), Vector2(-19, 34), Vector2(-21, 0)], Color("3a3358"), 2.4 * s)
	ci.draw_polygon(PackedVector2Array([m + Vector2(-16, -28) * s, m + Vector2(16, -28) * s, m + Vector2(16, 26) * s, m + Vector2(-16, 26) * s]),
		PackedColorArray([Color("bdeeff"), Color("8fdcff"), Color("6fb8f8"), Color("8fdcff")]))
	ci.draw_line(m + Vector2(-5, 30) * s, m + Vector2(5, 30) * s, Color(1, 1, 1, 0.5), 2.0 * s, true)
	herz(ci, m + Vector2(0, -2) * s, 8.5 * s, Color("ff4f79"))


static func herz(ci: CanvasItem, o: Vector2, r: float, farbe: Color) -> void:
	for d in [-0.5, 0.5]:
		scheibe(ci, o + Vector2(d * r, -r * 0.3), r * 0.58, farbe)
	ci.draw_colored_polygon(PackedVector2Array([o + Vector2(-r * 1.0, -r * 0.05), o + Vector2(r * 1.0, -r * 0.05), o + Vector2(0, r * 1.1)]), farbe)


# Fünfzackiger Stern
static func stern(ci: CanvasItem, m: Vector2, r: float, farbe: Color) -> void:
	var p := PackedVector2Array()
	for i in 10:
		p.append(m + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * (r if i % 2 == 0 else r * 0.45))
	ci.draw_colored_polygon(p, farbe)


# =================================================================
#  OMA
# =================================================================

const OMA_HAUT := Color("f0c8a4")
const OMA_KLEID := Color("8a5aa0")

# phase: 0 isst gemütlich, 1 hebt den Kopf, 2 guckt streng und zeigt mit dem Finger.
# teil wie bei gast(): "koerper" oder "arme", leer = beides
static func oma(ci: CanvasItem, o: Vector2, s: float, phase: int, richtung: Vector2, zeit: float, teil := "") -> void:
	var hebt := 0.0 if phase == 0 else 1.0
	var essen := smoothstep(0.2, 0.8, 0.5 - 0.5 * cos(zeit * 2.3)) if phase == 0 else 0.0
	if teil != "arme":
		_oma_koerper(ci, o, s, phase, richtung, zeit, hebt, essen)
	if teil != "koerper":
		_oma_arme(ci, o, s, phase, richtung, zeit, essen)


static func _oma_arme(ci: CanvasItem, o: Vector2, s: float, phase: int, richtung: Vector2, zeit: float, essen: float) -> void:
	var jacke := OMA_KLEID.lightened(0.12)
	var l := o + Vector2(-36, -26) * s
	var r := o + Vector2(36, -26) * s
	if phase < 2:
		arm(ci, l, o + Vector2(-46, 24) * s, s, jacke, OMA_HAUT, -0.7, 0.8, 1.12)
		hand(ci, o + Vector2(-46, 24) * s, Vector2(0.75, 0.5), s * 1.05, OMA_HAUT, "flach")
		_ring(ci, o + Vector2(-41, 29) * s, s)
	if phase == 0:
		var h := o + Vector2(lerpf(34.0, 30.0, essen), lerpf(20.0, -46.0, essen)) * s
		arm(ci, r, h, s, jacke, OMA_HAUT, 1.0, 0.8, 1.12)
		loeffel(ci, h, o + Vector2(lerpf(14.0, 8.0, essen), lerpf(32.0, -54.0, essen)) * s, s * 1.05, Color("e8862a") if essen > 0.2 else Color.TRANSPARENT)
		hand(ci, h, Vector2(-0.9, -0.3), s * 1.05, OMA_HAUT, "faust")
	elif phase == 1:   # der Löffel bleibt in der Luft stehen
		var h := o + Vector2(42, -2) * s
		arm(ci, r, h, s, jacke, OMA_HAUT, 1.0, 0.8, 1.12)
		loeffel(ci, h, h + Vector2(-5, -30) * s, s * 1.05)
		hand(ci, h, Vector2(-0.4, -0.9), s * 1.05, OMA_HAUT, "faust")
	else:   # Zeigefinger auf den Übeltäter, die andere Hand in die Hüfte
		var d := 1.0 if richtung.x >= 0.0 else -1.0
		var ruhig := o + Vector2(-d * 34, 6) * s
		arm(ci, o + Vector2(-d * 36, -26) * s, ruhig, s, jacke, OMA_HAUT, -d * 1.3, 0.8, 1.12)
		hand(ci, ruhig, Vector2(d, 0.2), s * 1.05, OMA_HAUT, "faust")
		var zu := Vector2(richtung.x, clampf(richtung.y, -0.35, 0.75)).normalized().rotated(sin(zeit * 16.0) * 0.07)
		var h := o + Vector2(d * 34, -30) * s + zu * 50.0 * s
		arm(ci, o + Vector2(d * 36, -26) * s, h, s, jacke, OMA_HAUT, d * 0.5, 0.8, 1.12)
		hand(ci, h, zu, s * 1.15, OMA_HAUT, "zeigt")


static func _ring(ci: CanvasItem, m: Vector2, s: float) -> void:
	scheibe(ci, m, 2.6 * s, Color("ffd23f"))
	scheibe(ci, m, 1.3 * s, Color("e8506a"))


static func _oma_koerper(ci: CanvasItem, o: Vector2, s: float, phase: int, richtung: Vector2, zeit: float, hebt: float, essen: float) -> void:
	var grau := Color("d6d2de")
	var kopf := o + Vector2(richtung.x * 4.0 * hebt, -78 - 9 * hebt + essen * 2.0) * s
	# Dutt mit Stricknadeln
	ci.draw_line(kopf + Vector2(-19, -56) * s, kopf + Vector2(17, -30) * s, Color("c8321f"), 3.4 * s, true)
	ci.draw_line(kopf + Vector2(19, -56) * s, kopf + Vector2(-17, -30) * s, Color("c8321f"), 3.4 * s, true)
	for d in [-1.0, 1.0]:
		scheibe(ci, kopf + Vector2(d * 19, -56) * s, 4.0 * s, Color("ffd23f"))
	ovalflaeche(ci, kopf + Vector2(0, -41) * s, Vector2(17, 15) * s, grau, 2.2 * s)
	ci.draw_arc(kopf + Vector2(1, -41) * s, 9.0 * s, 0.3, 4.4, 14, grau.darkened(0.2), 2.0 * s, true)
	ci.draw_arc(kopf + Vector2(1, -41) * s, 4.5 * s, 0.8, 5.0, 10, grau.darkened(0.2), 1.8 * s, true)
	flaeche(ci, kopf, s, [Vector2(0, -38), Vector2(26, -31), Vector2(36, -8), Vector2(32, 13), Vector2(20, 18), Vector2(-20, 18), Vector2(-32, 13), Vector2(-36, -8), Vector2(-26, -31)], grau.darkened(0.08), 2.2 * s)
	# Kleid und Strickjacke
	flaeche(ci, o, s, [Vector2(-15, -46), Vector2(15, -46), Vector2(36, -38), Vector2(47, -18), Vector2(46, 10), Vector2(43, 36), Vector2(0, 40), Vector2(-43, 36), Vector2(-46, 10), Vector2(-47, -18), Vector2(-36, -38)], OMA_KLEID, 2.4 * s)
	for b in [[-9, -24], [6, -17], [-3, -5], [11, 1], [-12, 7], [2, 14], [-8, 24], [10, 27]]:   # Blümchenstoff
		var p := o + Vector2(b[0], b[1]) * s
		for k in 4:
			scheibe(ci, p + Vector2.from_angle(k * TAU / 4.0 + 0.4) * 2.3 * s, 1.7 * s, Color("e8b8e8"))
		scheibe(ci, p, 1.4 * s, Color("ffe45c"))
	for d in [-1.0, 1.0]:
		flaeche(ci, o, s, [Vector2(d * 17, -45), Vector2(d * 36, -38), Vector2(d * 47, -18), Vector2(d * 46, 10), Vector2(d * 43, 36), Vector2(d * 21, 38), Vector2(d * 18, 0)], OMA_KLEID.lightened(0.12), 2.0 * s)
		for i in 4:   # Strickmuster
			ci.draw_line(o + Vector2(d * (25 + i * 5), -28 + i * 3) * s, o + Vector2(d * (25 + i * 5), 33) * s, Color(OMA_KLEID.darkened(0.15), 0.45), 1.6 * s, true)
	# Hals, Spitzenkragen, Perlenkette
	flaeche(ci, o + Vector2(0, -46) * s, s, [Vector2(-10, -12), Vector2(10, -12), Vector2(12, 4), Vector2(0, 9), Vector2(-12, 4)], OMA_HAUT.darkened(0.12), 0.0)
	for i in 7:
		scheibe(ci, o + Vector2(-21 + i * 7, -38 + (9 - pow(i - 3.0, 2.0)) * 0.7) * s, 5.6 * s, Color("fffaf0"))
	for i in 9:
		var p := o + Vector2(-16 + i * 4, -44 + (16 - pow(i - 4.0, 2.0)) * 0.95) * s
		scheibe(ci, p, 3.1 * s, Color("b8a890"))
		scheibe(ci, p, 2.5 * s, Color("fff8ec"))
		scheibe(ci, p + Vector2(-0.8, -0.8) * s, 0.9 * s, Color.WHITE)
	# Kopf
	for d in [-1.0, 1.0]:
		ovalflaeche(ci, kopf + Vector2(d * 27, 5) * s, Vector2(5.5, 7.5) * s, OMA_HAUT.darkened(0.06), 1.8 * s)
		scheibe(ci, kopf + Vector2(d * 28, 14) * s, 3.0 * s, Color("ffd23f"))
	flaeche(ci, kopf, s, [Vector2(0, -27), Vector2(20, -21), Vector2(28, 0), Vector2(23, 18), Vector2(10, 28), Vector2(0, 30), Vector2(-10, 28), Vector2(-23, 18), Vector2(-28, 0), Vector2(-20, -21)], OMA_HAUT, 2.2 * s, 0.13)
	flaeche(ci, kopf, s, [Vector2(-32, 4), Vector2(-31, -18), Vector2(-14, -35), Vector2(14, -35), Vector2(31, -18), Vector2(32, 4), Vector2(25, -8), Vector2(12, -20), Vector2(0, -15), Vector2(-12, -20), Vector2(-25, -8)], grau, 2.2 * s)
	for d in [-1.0, 1.0]:
		ci.draw_arc(kopf + Vector2(d * 15, -15) * s, 11.0 * s, PI * 1.15, PI * 1.85, 9, grau.lightened(0.5), 2.2 * s, true)
	# Gesicht
	var g := kopf + (richtung * 6.0 * hebt + Vector2(0, 5 - 2 * hebt)) * s
	for d in [-1.0, 1.0]:
		weich(ci, g + Vector2(d * 17, 9) * s, Vector2(10, 8) * s, Color(0.95, 0.3, 0.35, 0.5))
		ci.draw_arc(g + Vector2(d * 21, 0) * s, 5.0 * s, -0.5 if d > 0 else PI - 0.5, 0.5 if d > 0 else PI + 0.5, 6, OMA_HAUT.darkened(0.25), 1.4 * s, true)   # Lachfältchen
		var a := g + Vector2(d * 11, 0) * s
		scheibe(ci, a, 10.5 * s, Color(0.95, 0.98, 1.0, 0.9))
		if phase == 0:
			ci.draw_arc(a + Vector2(0, 1) * s, 5.2 * s, 0.15, PI - 0.15, 10, DUNKEL, 2.4 * s, true)
		else:
			var schau := a + richtung * 4.6 * s
			scheibe(ci, schau, 4.6 * s, Color("4a6fa8") if phase == 1 else Color("d81f2f"))
			scheibe(ci, schau, 2.4 * s, Color("100c18"))
			scheibe(ci, schau + Vector2(-1.5, -1.6) * s, 1.3 * s, Color.WHITE)
		ci.draw_arc(a, 10.8 * s, 0, TAU, 26, Color("a8742a"), 3.0 * s, true)
		ci.draw_arc(a, 8.0 * s, PI * 1.1, PI * 1.45, 7, Color(1, 1, 1, 0.8), 2.0 * s, true)
		var innen := -9.5 if phase == 2 else -15.0
		ci.draw_line(g + Vector2(d * 19, -16.0 if phase else -14.0) * s, g + Vector2(d * 5, innen) * s, grau.darkened(0.25), 4.0 * s, true)
		# Brillenkette
		ci.draw_polyline(PackedVector2Array([g + Vector2(d * 21, 2) * s, g + Vector2(d * 28, 20) * s, o + Vector2(d * 24, -40) * s]), Color(1.0, 0.82, 0.3, 0.9), 1.6 * s, true)
	ci.draw_line(g + Vector2(-1.5, -1) * s, g + Vector2(1.5, -1) * s, Color("a8742a"), 3.0 * s, true)
	ci.draw_arc(g + Vector2(0.5, 7) * s, 4.0 * s, 0.3, PI - 0.5, 8, OMA_HAUT.darkened(0.35), 2.4 * s, true)
	var m := g + Vector2(0, 17) * s
	if phase == 2:
		ovalflaeche(ci, m, Vector2(7, 4.5 + 2.0 * absf(sin(zeit * 11.0))) * s, Color("6a1a28"), 1.8 * s)
	elif phase == 1:
		ci.draw_line(m + Vector2(-6, 1) * s, m + Vector2(6, -1) * s, Color("8a3a40"), 3.0 * s, true)
	elif essen > 0.55:
		ovalflaeche(ci, m, Vector2(6, 5) * s, Color("6a1a28"), 1.6 * s)
	else:
		ci.draw_arc(m + Vector2(0, -5) * s, 8.0 * s, 0.45, PI - 0.45, 12, Color("8a3a40"), 2.8 * s, true)


# =================================================================
#  DAS ESSEN
# =================================================================

const ESSEN_FARBEN := [Color("e8862a"), Color("f0c860"), Color("ffc0d4")]

# Teller mit dem, was noch drauf ist (rest: 1 = voll, 0 = leer)
static func teller(ci: CanvasItem, o: Vector2, s: float, gang: int, rest: float, zeit := 0.0) -> void:
	weich(ci, o + Vector2(3, 11) * s, Vector2(82, 34) * s, Color(0.25, 0.15, 0.3, 0.42))
	ovalflaeche(ci, o + Vector2(0, 3) * s, Vector2(64, 28) * s, Color("cfd4e2"), 0.0, 0.1)
	ovalflaeche(ci, o, Vector2(64, 27) * s, Color("fdfdff"), 1.4 * s, 0.05)
	ring(ci, o, Vector2(57, 23.5) * s, Color("5a8fd0"), 2.2 * s)
	for i in 12:   # blauer Zierrand
		scheibe(ci, o + Vector2(cos(i * TAU / 12.0) * 52.0, sin(i * TAU / 12.0) * 21.0) * s, 1.7 * s, Color("5a8fd0"))
	ovalflaeche(ci, o + Vector2(0, 1.5) * s, Vector2(45, 17.5) * s, Color("e2e6f0"), 0.0, -0.06)
	if rest > 0.01:
		match posmod(gang, 3):
			0: _suppe(ci, o, s, sqrt(rest), zeit)
			1: _spaghetti(ci, o, s, rest)
			2: _eis(ci, o, s, rest)
		if posmod(gang, 3) < 2 and rest > 0.2:   # es dampft
			for i in 2:
				var p := PackedVector2Array()
				for k in 7:
					p.append(o + Vector2(-12 + i * 24 + sin(zeit * 2.0 + k * 0.9 + i * 2.0) * 4.0, -16 - k * 6.5) * s)
				ci.draw_polyline(p, Color(1, 1, 1, 0.3), 4.0 * s, true)


static func _suppe(ci: CanvasItem, o: Vector2, s: float, r: float, zeit: float) -> void:
	ovalflaeche(ci, o + Vector2(0, 1.5) * s, Vector2(43, 16.5) * s * r, Color("ee8f2e"), 1.6 * s, 0.14)
	weich(ci, o + Vector2(-12, -3) * s * r, Vector2(17, 6) * s * r, Color(1, 0.92, 0.6, 0.65))
	for i in 9:
		var a := i * 2.4 + sin(zeit * 0.5 + i) * 0.12
		var p := o + Vector2(cos(a) * (7.0 + i * 3.4), sin(a) * (3.0 + i * 1.25) + 1.5) * s * r
		match i % 3:
			0:   # Möhre
				ovalflaeche(ci, p, Vector2(4.8, 3.0) * s, Color("ff6a1f"), 1.0 * s)
				scheibe(ci, p, 1.2 * s, Color("ffb070"))
			1:   # Erbse
				scheibe(ci, p, 2.9 * s, Color("3f8a34"))
				scheibe(ci, p + Vector2(-0.8, -0.9) * s, 1.4 * s, Color("8fd86a"))
			2:   # Nudel
				ci.draw_arc(p, 3.6 * s, 0.5, 4.0, 8, Color("fff0b8"), 2.4 * s, true)


static func _spaghetti(ci: CanvasItem, o: Vector2, s: float, rest: float) -> void:
	var viele := int(30 * rest) + 4
	var b := 12.0 + 24.0 * sqrt(rest)
	ovalflaeche(ci, o + Vector2(0, 1 - 5 * rest) * s, Vector2(b + 4, 7.0 + 9.0 * rest) * s, Color("d8a840"), 0.0)
	for i in viele:
		var a := i * 2.4
		var t := sqrt(float(i) / viele)
		var m := o + Vector2(cos(a) * b * t * 0.72, sin(a) * b * t * 0.27 - 13.0 * rest * (1.0 - t)) * s
		var r := (8.5 + i % 4 * 2.8) * s
		var k := Vector2(r, r * (0.55 + 0.4 * absf(sin(a))))   # jede Nudel ist ein flacher Kringel
		ci.draw_texture_rect(_bild("ring"), Rect2(m - k * 1.16, k * 2.32), false, Color("a87828"))
		ci.draw_texture_rect(_bild("ring"), Rect2(m - k * 1.04, k * 2.08), false, Color("fbe294") if i % 2 else Color("f2cc64"))
	if rest > 0.25:
		var k := o + Vector2(0, -15 * rest) * s
		flaeche(ci, k, s * sqrt(rest), [Vector2(-22, 2), Vector2(-15, -9), Vector2(0, -12), Vector2(15, -9), Vector2(22, 2), Vector2(12, 8), Vector2(3, 6), Vector2(-9, 9)], Color("d02f1c"), 1.8 * s)
		for p in [[-8, -6], [8, -5], [0, 1]]:
			ovalflaeche(ci, k + Vector2(p[0], p[1]) * s, Vector2(6.0, 5.4) * s, Color("8a4a28"), 1.4 * s)
		for d in [-1.0, 1.0]:   # Basilikum
			ovalflaeche(ci, k + Vector2(d * 4.0, -12) * s, Vector2(5.0, 2.8) * s, Color("3f9a3a"), 1.2 * s)


static func _eis(ci: CanvasItem, o: Vector2, s: float, rest: float) -> void:
	for i in 3:
		if rest <= i * 0.33:
			continue
		var r := 17.0 * minf(0.5 + (rest - i * 0.33) * 1.5, 1.0)
		var farbe: Color = [Color("ff8fb4"), Color("8a5230"), Color("fff0c0")][i]
		var m := o + Vector2([-17, 17, 0][i], [-10, -10, -25][i]) * s
		var p := PackedVector2Array()
		for k in 30:   # unten schmilzt der Rand ein bisschen
			var a := k * TAU / 30.0
			var well := 1.0 + (0.07 * sin(k * 1.9) if sin(a) > 0.1 else 0.0)
			p.append(m + Vector2(cos(a), sin(a) * 0.95) * r * well * s)
		form(ci, p, farbe, 1.8 * s, 0.2)
		weich(ci, m + Vector2(-6, -7) * s, Vector2(7, 5) * s, Color(1, 1, 1, 0.75))
		for k in 5:
			scheibe(ci, m + Vector2(-7 + (k * 7) % 16, -2 + (k * 5) % 10) * s, 1.2 * s, farbe.darkened(0.25))
	if rest > 0.66:
		var k := o + Vector2(0, -40) * s   # Schokosoße, Waffel, Kirsche
		flaeche(ci, k, s, [Vector2(-14, 4), Vector2(-9, -4), Vector2(0, -6), Vector2(9, -4), Vector2(14, 4), Vector2(10, 11), Vector2(6, 4), Vector2(1, 14), Vector2(-4, 5), Vector2(-9, 10)], Color("4a2816"), 0.0)
		ci.draw_colored_polygon(PackedVector2Array([k + Vector2(8, 6) * s, k + Vector2(26, -22) * s, k + Vector2(33, -15) * s, k + Vector2(16, 11) * s]), Color("d89a4a"))
		for i in 3:
			ci.draw_line(k + Vector2(13 + i * 5, -2 - i * 7) * s, k + Vector2(20 + i * 5, 5 - i * 7) * s, Color("a86a28"), 1.6 * s, true)
		ovalflaeche(ci, k + Vector2(-1, -9) * s, Vector2(6.4, 6.2) * s, Color("d81f2f"), 1.6 * s)
		scheibe(ci, k + Vector2(-3, -11) * s, 1.6 * s, Color.WHITE)
		ci.draw_arc(k + Vector2(5, -15) * s, 7.0 * s, PI, PI * 1.6, 8, Color("4f7a2a"), 1.8 * s, true)


# Wasserglas
static func glas(ci: CanvasItem, o: Vector2, s: float, farbe := Color(0.55, 0.8, 1.0, 0.55)) -> void:
	weich(ci, o + Vector2(2, 1) * s, Vector2(15, 6) * s, Color(0.2, 0.15, 0.3, 0.35))
	ci.draw_colored_polygon(PackedVector2Array([o + Vector2(-8, -28) * s, o + Vector2(8, -28) * s, o + Vector2(6, 0) * s, o + Vector2(-6, 0) * s]), Color(1, 1, 1, 0.4))
	ci.draw_colored_polygon(PackedVector2Array([o + Vector2(-7.4, -19) * s, o + Vector2(7.4, -19) * s, o + Vector2(6, -1) * s, o + Vector2(-6, -1) * s]), farbe)
	oval(ci, o + Vector2(0, -19) * s, Vector2(7.4, 2.4) * s, farbe.lightened(0.3))
	ring(ci, o + Vector2(0, -28) * s, Vector2(8, 2.6) * s, Color(1, 1, 1, 0.9), 1.4 * s)
	ci.draw_line(o + Vector2(-5, -24) * s, o + Vector2(-4, -5) * s, Color(1, 1, 1, 0.8), 1.8 * s, true)
