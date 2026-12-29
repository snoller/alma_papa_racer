extends RefCounted
# Malt Leute, Mäuse, Möbel und alles, was mehrere Szenen brauchen.
# (Bausteine, Gesichter und Frisuren sind dieselben wie in tisch/maler.gd.)

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
const FARBEN := [Color("e8503a"), Color("f2a71b"), Color("4fae4a"), Color("2f8fd8"), Color("8a5cd0"),
	Color("ef7fa8"), Color("17a99a"), Color("c9b400"), Color("6b7a90"), Color("a8623a")]
const HAUT := [Color("f6cfa6"), Color("8d5a3b"), Color("e8b088"), Color("c98c5e"), Color("5e3a26"),
	Color("f9d9bd"), Color("b87a50"), Color("f0c39a"), Color("d9a273"), Color("7a4b30")]
const HAARE := [Color("5a3018"), Color("1f1712"), Color("e8b83a"), Color("2b1c14"), Color("3a2a20"),
	Color("c8502a"), Color("1f1712"), Color("8a5a30"), Color("dcdcdc"), Color("2b1c14")]
const TAPETEN := [Color("d9c3a0"), Color("e6bcc4"), Color("c8c2e8"), Color("b8e0e6"), Color("ffe1a0"), Color("c4dcb4"),
	Color("ffd9b0"), Color("e4dccb"), Color("f0c4a8")]
# ================================================================
const FAMILIEN_FARBEN := [Color("f2a71b"), Color("4fae4a"), Color("2f8fd8"), Color("8a5cd0"), Color("ef5f8f")]
const DUNKEL := Color("3a2416")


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
#  DIE LEUTE
# =================================================================

# Zehn verschiedene Looks: Frisur, Oberteil und was sonst noch dazugehört
const LOOKS := [
	{"haar": "lang", "kleid": "ringel"}, {"haar": "locken", "kleid": "kapuze"}, {"haar": "scheitel", "kleid": "hemd"},
	{"haar": "lang", "kleid": "sterne", "reif": Color("ffe45c")}, {"haar": "afro", "kleid": "hemd", "brille": Color("2a2140")},
	{"haar": "zoepfe", "kleid": "punkte", "sprossen": true}, {"haar": "strubbel", "kleid": "ringel"}, {"haar": "locken", "kleid": "latz", "sprossen": true},
	{"haar": "kranz", "kleid": "weste", "schnurrbart": true, "brille": Color("7a5a2a")}, {"haar": "dutt", "kleid": "kapuze"}]


# w: "zeit", "blick", "laeuft", "arbeitet", "traegt" (eine gefangene Maus), "werkzeug" ("hammer", "schwamm" oder leer)
static func mensch(ci: CanvasItem, fuss: Vector2, s: float, sorte: int, w := {}) -> void:
	sorte = posmod(sorte, 10)
	var zeit: float = w.get("zeit", 0.0)
	var blick: float = w.get("blick", 1.0)
	var laeuft: bool = w.get("laeuft", false)
	var arbeitet: bool = w.get("arbeitet", false)
	var look: Dictionary = LOOKS[sorte]
	var haut: Color = HAUT[sorte]
	var stoff: Color = FARBEN[sorte]
	var hose: Color = stoff.darkened(0.12) if look["kleid"] == "latz" else [Color("3f4a78"), Color("5a4a3a"), Color("4a5a6a"), Color("6a3f5a")][sorte % 4]
	var t := s * 0.5
	var takt := zeit * 13.0
	var hopp := absf(cos(takt)) * 4.0 * s if laeuft else 0.0
	var huefte := fuss + Vector2(0, -21.0 * s - hopp)
	weich(ci, fuss + Vector2(0, 1) * s, Vector2(27, 7) * s, Color(0.1, 0.05, 0.05, 0.5))
	for d in [-1.0, 1.0]:   # Beine mit Knie, dann die Schuhe
		var f := fuss + Vector2(d * 6.0, -3.0) * s
		if laeuft:
			var phase := takt + (PI if d > 0.0 else 0.0)
			f = fuss + Vector2(sin(phase) * 13.0 * blick, -3.0 - maxf(cos(phase), 0.0) * 9.0) * s
		arm(ci, huefte + Vector2(d * 5.0, 0) * s, f, t * 0.72, hose, hose, blick, 1.0, 1.35)
		ovalflaeche(ci, f + Vector2(blick * 3.0, 1.0) * s, Vector2(8.0, 4.4) * s, Color("e8503a") if sorte % 2 else Color("fff4e0"), 1.6 * s)
	var o := huefte + Vector2(laeuft_vor(laeuft, blick) * s, -15.0 * s)
	var kopf := o + Vector2(blick * 2.0, -38.0 + sin(zeit * 1.8) * 0.5) * s
	_haar_hinten(ci, kopf, t, look["haar"], HAARE[sorte], zeit)
	var hinten := o + Vector2(-blick * 15.0, -13.0) * s
	var vorne := o + Vector2(blick * 14.0, -13.0) * s
	var aermel := Color("f4efe4") if look["kleid"] in ["weste", "latz"] else stoff
	var lang := 0.72 if look["kleid"] in ["kapuze", "hemd", "ringel", "weste", "latz"] else 0.0
	# Wo sind die Hände?
	var h1 := o + Vector2(-blick * 19.0, 9.0) * s
	var h2 := o + Vector2(blick * 19.0, 9.0) * s
	if w.get("traegt", false):
		h1 = o + Vector2(blick * 16.0, 2.0) * s
		h2 = o + Vector2(blick * 34.0, 0.0) * s
	elif arbeitet:
		var schlag := sin(zeit * 17.0)
		if w.get("werkzeug", "") == "hammer":
			h1 = o + Vector2(blick * 21.0, 6.0) * s
			h2 = o + Vector2(blick * (25.0 - schlag * 3.0), -16.0 - schlag * 11.0) * s
		else:
			h1 = o + Vector2(blick * 20.0, 5.0) * s
			h2 = o + Vector2(blick * 29.0 + schlag * 8.0, -6.0 + cos(zeit * 17.0) * 4.0) * s
	elif laeuft:
		h1 += Vector2(-sin(takt) * 12.0 * blick, -7.0) * s
		h2 += Vector2(sin(takt) * 12.0 * blick, -7.0) * s
	arm(ci, hinten, h1, t, aermel, haut, -blick, lang, 1.05)
	hand(ci, h1, Vector2(blick, 0.6), t * 1.05, haut, "faust")
	_kleidung(ci, o, t, look["kleid"], stoff)
	flaeche(ci, o + Vector2(blick, -23) * s, t, [Vector2(-9, -12), Vector2(9, -12), Vector2(11, 3), Vector2(0, 9), Vector2(-11, 3)], haut.darkened(0.14), 0.0)
	for d in [-1.0, 1.0]:
		ovalflaeche(ci, kopf + Vector2(d * 12.7, 1.5) * s, Vector2(2.8, 3.8) * s, haut.darkened(0.06), 1.0 * s)
	flaeche(ci, kopf, t, [Vector2(0, -29), Vector2(19, -23), Vector2(26, -3), Vector2(21, 15), Vector2(9, 26), Vector2(0, 28), Vector2(-9, 26), Vector2(-21, 15), Vector2(-26, -3), Vector2(-19, -23)], haut, 2.4 * t, 0.13)
	_gesicht(ci, kopf + Vector2(blick * 4.0, 0) * s, t, sorte, 0.0, {"zeit": zeit, "blick": blick, "jubel": w.get("jubel", false)})
	_haar_vorne(ci, kopf, t, look["haar"], HAARE[sorte])
	if look.has("reif"):
		ci.draw_arc(kopf + Vector2(0, -2) * s, 13.2 * s, PI * 1.13, PI * 1.87, 14, look["reif"], 2.6 * s, true)
	if w.get("traegt", false):
		falle(ci, o + Vector2(blick * 29.0, 16.0 + sin(zeit * 9.0) * 1.2) * s, s * 0.95, "lebend", true, zeit)
	arm(ci, vorne, h2, t, aermel, haut, blick, lang, 1.05)
	if arbeitet and w.get("werkzeug", "") == "hammer":
		var r := Vector2(blick * 0.75, -0.65).rotated(-sin(zeit * 17.0) * 0.7 * blick)
		ci.draw_line(h2 - r * 4.0 * s, h2 + r * 19.0 * s, Color("5a3418"), 5.0 * s, true)
		ci.draw_line(h2 - r * 4.0 * s, h2 + r * 19.0 * s, Color("d8a060"), 3.0 * s, true)
		var q := r.orthogonal()
		ci.draw_line(h2 + r * 19.0 * s - q * 8.0 * s, h2 + r * 19.0 * s + q * 8.0 * s, Color("3a4250"), 9.5 * s, true)
		ci.draw_line(h2 + r * 19.0 * s - q * 7.0 * s, h2 + r * 19.0 * s + q * 7.0 * s, Color("9aa6b8"), 6.0 * s, true)
	elif arbeitet and w.get("werkzeug", "") == "schwamm":
		flaeche(ci, h2 + Vector2(blick * 7.0, 1.0) * s, s, [Vector2(-9, -5), Vector2(9, -5), Vector2(10, 5), Vector2(-10, 5)], Color("ffd84f"), 1.8 * s)
		for i in 3:
			scheibe(ci, h2 + Vector2(blick * 7.0 - 5.0 + i * 5.0, (i % 2) * 3.0 - 1.0) * s, 1.3 * s, Color("d8a020"))
	hand(ci, h2, Vector2(blick, -0.2), t * 1.05, haut, "faust")


static func laeuft_vor(laeuft: bool, blick: float) -> float:
	return blick * 3.0 if laeuft else 0.0   # beim Rennen beugt man sich nach vorne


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


# Fünfzackiger Stern
static func stern(ci: CanvasItem, m: Vector2, r: float, farbe: Color) -> void:
	var p := PackedVector2Array()
	for i in 10:
		p.append(m + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * (r if i % 2 == 0 else r * 0.45))
	ci.draw_colored_polygon(p, farbe)


# =================================================================
#  MÄUSE, FALLEN UND SCHMUTZ
# =================================================================

static func maus(ci: CanvasItem, fuss: Vector2, s: float, zeit: float, blick := 1.0, farbe := Color("8f8790"), rennt := true) -> void:
	var b := blick
	var takt := zeit * 22.0
	var o := fuss - Vector2(0, (absf(sin(takt)) * 2.4 if rennt else 0.0) * s)
	weich(ci, fuss + Vector2(0, 0.5) * s, Vector2(19, 4.5) * s, Color(0.1, 0.05, 0.05, 0.5))
	var schwanz := PackedVector2Array()
	for i in 9:
		schwanz.append(o + Vector2(-b * (10.0 + i * 3.0), -5.0 - i * 0.6 + sin(zeit * 9.0 + i * 0.75) * (0.6 + i * 0.42)) * s)
	ci.draw_polyline(schwanz, Color("8a4a50"), 3.6 * s, true)
	ci.draw_polyline(schwanz, Color("eba6a8"), 2.2 * s, true)
	for i in 4:   # trippelnde Füßchen
		var vor := sin(takt + i * PI * 0.5) * 4.0 if rennt else 0.0
		ovalflaeche(ci, fuss + Vector2(b * (-7.0 + i * 5.0 + vor), -1.6) * s, Vector2(3.2, 1.9) * s, Color("eba6a8"), 1.0 * s)
	# hinteres Ohr, Körper, Bauch, Kopf
	ovalflaeche(ci, o + Vector2(b * 7.5, -18.5) * s, Vector2(5.0, 5.6) * s, farbe.darkened(0.22), 1.6 * s)
	flaeche(ci, o, s, [Vector2(-b * 14, -5), Vector2(-b * 11, -13), Vector2(-b * 1, -16.5), Vector2(b * 9, -14.5), Vector2(b * 19, -8.5), Vector2(b * 18, -5), Vector2(b * 9, -2), Vector2(-b * 8, -1)], farbe, 1.9 * s, 0.2)
	weich(ci, o + Vector2(b * 1, -4) * s, Vector2(11, 3.6) * s, Color(farbe.lightened(0.55), 0.75))
	weich(ci, o + Vector2(-b * 4, -12) * s, Vector2(8, 3.4) * s, Color(1, 1, 1, 0.35))
	ovalflaeche(ci, o + Vector2(b * 3.0, -18) * s, Vector2(5.8, 6.4) * s, farbe.darkened(0.06), 1.7 * s)
	ovalflaeche(ci, o + Vector2(b * 3.2, -17.6) * s, Vector2(3.6, 4.2) * s, Color("f5b8ba"), 0.0)
	scheibe(ci, o + Vector2(b * 11.5, -11.2) * s, 2.3 * s, Color("120c14"))
	scheibe(ci, o + Vector2(b * 11.5 - 0.7, -12.0) * s, 0.9 * s, Color.WHITE)
	scheibe(ci, o + Vector2(b * 19.0, -7.8) * s, 2.3 * s, Color("ff7f8f"))
	for i in 3:   # Schnurrhaare
		ci.draw_line(o + Vector2(b * 15.0, -6.6) * s, o + Vector2(b * 22.0, -9.6 + i * 3.2 + sin(zeit * 14.0) * 0.5) * s, Color(1, 1, 1, 0.75), 0.9 * s, true)


static func falle(ci: CanvasItem, o: Vector2, s: float, art: String, voll: bool, zeit: float) -> void:
	if art == "lebend":   # Gitterkäfig mit Griff
		weich(ci, o + Vector2(0, 1) * s, Vector2(30, 6) * s, Color(0.1, 0.05, 0.05, 0.45))
		ci.draw_rect(Rect2(o + Vector2(-21, -27) * s, Vector2(42, 27) * s), Color(0.85, 0.93, 1.0, 0.3))
		if voll:
			maus(ci, o + Vector2(sin(zeit * 7.0) * 3.0 - 1.0, -2) * s, s * 0.92, zeit, 1.0 if sin(zeit * 2.0) > 0 else -1.0)
		else:
			_kaese(ci, o + Vector2(1, -3) * s, s * 0.95)
		for i in 7:
			var x := -21.0 + i * 7.0
			ci.draw_line(o + Vector2(x, -27) * s, o + Vector2(x, 0) * s, Color("3a4a60"), 2.4 * s, true)
			ci.draw_line(o + Vector2(x - 0.4, -27) * s, o + Vector2(x - 0.4, 0) * s, Color("c8d6e6"), 1.1 * s, true)
		for y in [-27.0, 0.0]:
			ci.draw_line(o + Vector2(-23, y) * s, o + Vector2(23, y) * s, Color("234a78"), 5.4 * s, true)
			ci.draw_line(o + Vector2(-22.4, y - 0.5) * s, o + Vector2(22.4, y - 0.5) * s, Color("4f8fd0"), 3.0 * s, true)
		ci.draw_arc(o + Vector2(0, -28) * s, 8.0 * s, PI, TAU, 12, Color("234a78"), 4.6 * s, true)
		ci.draw_arc(o + Vector2(0, -28) * s, 8.0 * s, PI, TAU, 12, Color("4f8fd0"), 2.4 * s, true)
		return
	# die gute alte Schnappfalle
	weich(ci, o + Vector2(0, 1) * s, Vector2(32, 5) * s, Color(0.1, 0.05, 0.05, 0.45))
	holz(ci, Rect2(o + Vector2(-24, -7) * s, Vector2(48, 7) * s), Color("d09a5a"))
	if voll:
		flaeche(ci, o + Vector2(2, -7) * s, s, [Vector2(-19, 0), Vector2(-14, -6), Vector2(-4, -4), Vector2(6, -7), Vector2(17, -6), Vector2(20, 0)], Color("8f8790"), 1.7 * s)
		oval(ci, o + Vector2(-5, -9) * s, Vector2(8, 2.6) * s, Color("b3202a"))
		ovalflaeche(ci, o + Vector2(12, -15) * s, Vector2(4.4, 4.0) * s, Color("8f8790"), 1.4 * s)
		for d in [-3.0, 3.0]:   # Augen wie im Comic: X X
			var a := o + Vector2(16 + d, -10.5) * s
			ci.draw_line(a + Vector2(-1.8, -1.8) * s, a + Vector2(1.8, 1.8) * s, DUNKEL, 1.5 * s, true)
			ci.draw_line(a + Vector2(1.8, -1.8) * s, a + Vector2(-1.8, 1.8) * s, DUNKEL, 1.5 * s, true)
		ci.draw_line(o + Vector2(22, -9) * s, o + Vector2(24, -4) * s, Color("ff7f8f"), 3.0 * s, true)   # Zunge
		ci.draw_line(o + Vector2(-1, -15) * s, o + Vector2(-1, -5) * s, Color("56617a"), 5.0 * s, true)
		ci.draw_line(o + Vector2(-1, -15) * s, o + Vector2(-1, -5) * s, Color("e2e8f0"), 2.8 * s, true)
		for i in 3:   # Sternchen
			var w := zeit * 2.5 + i * TAU / 3.0
			stern(ci, o + Vector2(14 + cos(w) * 12.0, -23 + sin(w) * 3.5) * s, 3.4 * s, Color("ffe45c"))
	else:
		_kaese(ci, o + Vector2(8, -7) * s, s * 0.85)
		ci.draw_arc(o + Vector2(-7, -7) * s, 13.0 * s, PI, PI * 1.55, 12, Color("56617a"), 4.6 * s, true)
		ci.draw_arc(o + Vector2(-7, -7) * s, 13.0 * s, PI, PI * 1.55, 12, Color("e2e8f0"), 2.6 * s, true)
		for i in 3:
			ci.draw_arc(o + Vector2(-9 + i * 3, -8) * s, 2.4 * s, 0, TAU, 8, Color("56617a"), 1.2 * s, true)


static func _kaese(ci: CanvasItem, o: Vector2, s: float) -> void:
	flaeche_eckig(ci, [o + Vector2(-10, 0) * s, o + Vector2(10, -11) * s, o + Vector2(11, 0) * s], Color("ffd23f"), 1.5 * s)
	for p in [[4, -3, 1.8], [8, -7, 1.3], [-2, -2, 1.2]]:
		scheibe(ci, o + Vector2(p[0], p[1]) * s, p[2] * s, Color("d89a10"))


static func koettel(ci: CanvasItem, o: Vector2, zeit: float) -> void:
	weich(ci, o + Vector2(0, 3), Vector2(21, 9), Color(1.0, 0.95, 0.7, 0.75))
	for p in [[-9, 1, 0.3], [-1, 4, -0.4], [8, 0, 0.9], [2, -5, 0.1], [-6, -6, -0.7]]:
		var m := o + Vector2(p[0], p[1])
		var r := Vector2.from_angle(p[2])
		ci.draw_line(m - r * 4.2, m + r * 4.2, Color("fff2cf"), 8.6, true)
		ci.draw_line(m - r * 3.4, m + r * 3.4, Color("38200e"), 6.0, true)
		scheibe(ci, m - r * 3.4, 3.0, Color("38200e"))
		scheibe(ci, m + r * 3.4, 3.0, Color("38200e"))
		ci.draw_line(m - r * 2.2 + Vector2(-0.6, -1.4), m + r * 0.8 + Vector2(-0.6, -1.4), Color("9a7048"), 1.6, true)
	for i in 3:   # es müffelt
		var p := PackedVector2Array()
		for k in 6:
			p.append(o + Vector2(-9 + i * 9 + sin(zeit * 3.0 + k * 1.1 + i) * 2.6, -12 - k * 4.2))
		ci.draw_polyline(p, Color(0.5, 0.68, 0.1, 0.4 + 0.3 * sin(zeit * 2.0 + i)), 2.4, true)
	for i in 2:   # und eine Fliege kreist
		var w := zeit * (4.0 + i) + i * 3.0
		var f := o + Vector2(cos(w) * 17.0, -14.0 + sin(w * 1.7) * 7.0)
		scheibe(ci, f, 1.7, Color("1a1420"))
		oval(ci, f + Vector2(0, -2.0), Vector2(2.4, 1.1), Color(1, 1, 1, 0.6))


static func matsch(ci: CanvasItem, o: Vector2) -> void:
	flaeche(ci, o + Vector2(0, -1), 1.0, [Vector2(-29, 0), Vector2(-20, -5), Vector2(-9, -4), Vector2(0, -8), Vector2(11, -4), Vector2(22, -6), Vector2(30, 0), Vector2(17, 3), Vector2(2, 2), Vector2(-15, 4)], Color("a81a28"), 1.8, 0.2)
	oval(ci, o + Vector2(-4, -3), Vector2(15, 2.8), Color("d83040"))
	weich(ci, o + Vector2(-10, -4.5), Vector2(6, 1.8), Color(1, 0.8, 0.8, 0.8))
	for p in [[-35, -4, 2.8], [33, -7, 2.4], [22, -14, 1.9], [-22, -13, 2.2], [6, -15, 1.6]]:
		scheibe(ci, o + Vector2(p[0], p[1]), p[2], Color("c62536"))
	ovalflaeche(ci, o + Vector2(8, -6), Vector2(6, 3), Color("8f8790"), 1.2)
	ci.draw_arc(o + Vector2(15, -6), 5.0, PI, TAU, 8, Color("eba6a8"), 2.0, true)


static func loch(ci: CanvasItem, o: Vector2, zu: int, zeit: float) -> void:
	for p in [[-24, -3], [23, -4], [-20, -17], [21, -19], [-11, -30], [12, -30]]:   # abgebröckelter Putz
		ovalflaeche(ci, o + Vector2(p[0], p[1]), Vector2(5.0, 4.0), Color("c9b090"), 1.2)
	eckig(ci, o, _bogen(21.0, 30.0), Color("8a5c34"), 2.0)
	eckig(ci, o, _bogen(16.5, 25.0), Color("1a0d06"), 0.0)
	weich(ci, o + Vector2(0, -3), Vector2(14, 7), Color(0.45, 0.25, 0.1, 0.5))
	match zu:
		0:
			if fmod(zeit + o.x, 4.0) < 2.4:   # da guckt doch wer?
				var schau := sin(zeit * 1.7 + o.x) * 1.4
				for d in [-5.0, 5.0]:
					scheibe(ci, o + Vector2(d, -12), 3.9, Color("fff36b"))
					scheibe(ci, o + Vector2(d + schau, -12), 1.8, Color.BLACK)
				scheibe(ci, o + Vector2(schau * 0.6, -6.5), 1.7, Color("ff7f8f"))
		1:
			flaeche(ci, o + Vector2(0, -13), 1.0, [Vector2(-18, 8), Vector2(-20, -3), Vector2(-9, -15), Vector2(4, -13), Vector2(17, -9), Vector2(20, 4), Vector2(11, 14), Vector2(-8, 13)], Color("d85f7a"), 2.0, 0.22)
			for p in [[-10, -4], [1, -9], [10, -2], [-3, 3], [6, 7], [-12, 6]]:
				scheibe(ci, o + Vector2(p[0], p[1] - 13), 2.5, Color.WHITE)
			ci.draw_arc(o + Vector2(2, -14), 9.0, 0.3, 2.2, 10, Color(0.45, 0.1, 0.2, 0.55), 2.0, true)
			ci.draw_arc(o + Vector2(-5, -10), 7.0, 3.4, 5.4, 10, Color(0.45, 0.1, 0.2, 0.45), 2.0, true)
		2:
			for i in 2:
				var schief := (i * 2 - 1) * 1.6
				_hin(ci, o + Vector2(0, -21 + i * 14), Vector2.ONE, deg_to_rad(schief))
				_bretterfarbe(ci, Rect2(-27, -7, 54, 13), Color("d09a5a"))
				for d in [-21.0, 21.0]:
					scheibe(ci, Vector2(d, 0), 2.6, Color("3f4654"))
					scheibe(ci, Vector2(d - 0.7, -0.8), 1.0, Color("cfd6e2"))
				ci.draw_set_transform_matrix(grund)


static var _boegen := {}

# Umriss eines Mauselochs
static func _bogen(b: float, h: float) -> Array:
	var name := Vector2(b, h)
	if not _boegen.has(name):
		var p := [Vector2(b, 0), Vector2(-b, 0)]
		for i in range(1, 12):
			p.append(Vector2(-cos(i * PI / 12.0) * b, -pow(sin(i * PI / 12.0), 0.8) * h))
		_boegen[name] = p
	return _boegen[name]


# Eckige Form, die sich der Maler merkt (wie flaeche(), nur ohne Rundungen)
static func eckig(ci: CanvasItem, o: Vector2, ecken: Array, farbe: Color, dick := 2.0, licht := 0.16) -> void:
	var name := hash(["eckig", ecken, farbe, licht])
	if not _formen.has(name):
		_merke(name, PackedVector2Array(ecken), farbe, licht)
	_male_form(ci, name, o, Vector2.ONE, farbe, dick)


# Eckige Fläche mit Licht und Schatten
static func flaeche_eckig(ci: CanvasItem, ecken: Array, farbe: Color, dick := 2.0, licht := 0.16) -> void:
	form(ci, PackedVector2Array(ecken), farbe, dick, licht)


# =================================================================
#  MÖBEL: Diese Sachen werden nur einmal gemalt (auf eine Leinwand), darum dürfen sie aufwendig sein
# =================================================================

static func kiste(ci: CanvasItem, r: Rect2, farbe: Color, dick := 2.2) -> void:
	form(ci, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), farbe, dick, 0.13)
	ci.draw_line(r.position + Vector2(2, 2.2), Vector2(r.end.x - 2, r.position.y + 2.2), Color(1, 1, 1, 0.35), 1.8, true)


# Holz mit Maserung
static func holz(ci: CanvasItem, r: Rect2, farbe: Color) -> void:
	kiste(ci, r, farbe, minf(2.2, r.size.y * 0.22))
	_maserung(ci, r, farbe)


static func _bretterfarbe(ci: CanvasItem, r: Rect2, farbe: Color) -> void:
	ci.draw_rect(r.grow(1.4), farbe.darkened(0.55))
	ci.draw_rect(r, farbe)
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 2.4)), farbe.lightened(0.3))
	_maserung(ci, r, farbe)


static func _maserung(ci: CanvasItem, r: Rect2, farbe: Color) -> void:
	var n := maxi(int(r.size.y / 6.0), 1)
	for i in n:
		var y := r.position.y + (i + 0.7) * r.size.y / n
		var p := PackedVector2Array()
		for k in 7:
			p.append(Vector2(r.position.x + 3.0 + k * (r.size.x - 6.0) / 6.0, y + sin(k * 1.4 + i * 2.3 + r.position.x) * minf(r.size.y / n * 0.2, 1.8)))
		ci.draw_polyline(p, Color(farbe.darkened(0.35), 0.45), 1.1, true)


static func _schatten(ci: CanvasItem, o: Vector2, x: float, b: float) -> void:
	weich(ci, o + Vector2(x, 0), Vector2(b * 0.62, 7), Color(0.1, 0.05, 0.05, 0.55))


# Ein Zimmer (o = linke untere Ecke, 300 breit, 190 hoch)
static func zimmer(ci: CanvasItem, nr: int, o: Vector2) -> void:
	var t: Color = TAPETEN[nr]
	ci.draw_polygon(PackedVector2Array([o + Vector2(0, -190), o + Vector2(300, -190), o + Vector2(300, 0), o]),
		PackedColorArray([t.darkened(0.1), t.darkened(0.1), t.lightened(0.12), t.lightened(0.12)]))
	_tapete(ci, nr, o, t)
	# Dielen und Fußleiste
	kiste(ci, Rect2(o + Vector2(0, -17), Vector2(300, 13)), t.darkened(0.3).lerp(Color("fff4e0"), 0.35), 1.4)
	weich(ci, o + Vector2(150, -2), Vector2(190, 26), Color(1, 0.95, 0.8, 0.35))
	# Lampe an der Decke mit Lichtschein
	var la := o + Vector2(150 if nr % 3 != 1 else 82, -190)
	weich(ci, la + Vector2(0, 62), Vector2(150, 120), Color(1, 0.94, 0.7, 0.4))
	ci.draw_line(la, la + Vector2(0, 16), DUNKEL, 2.0, true)
	flaeche(ci, la + Vector2(0, 24), 1.0, [Vector2(-6, -9), Vector2(6, -9), Vector2(17, 6), Vector2(0, 9), Vector2(-17, 6)], [Color("e8b83a"), Color("ef8fb8"), Color("7fb8e8")][nr % 3], 1.8, 0.2)
	scheibe(ci, la + Vector2(0, 33), 5.0, Color("fff8d0"))
	call_zimmer(ci, nr, o)
	# Schatten unter der Decke und in den Ecken macht es räumlich
	for i in 5:
		ci.draw_rect(Rect2(o + Vector2(0, -190 + i * 4), Vector2(300, 4)), Color(0.15, 0.05, 0.1, 0.16 - i * 0.03))
	for x in [0.0, 300.0]:
		weich(ci, o + Vector2(x, -95), Vector2(34, 130), Color(0.15, 0.05, 0.1, 0.22))


static func _tapete(ci: CanvasItem, nr: int, o: Vector2, t: Color) -> void:
	var hell := Color(t.lightened(0.4), 0.55)
	var tief := Color(t.darkened(0.16), 0.5)
	match nr:
		0:   # Speicher: Bretterwand und Dachbalken
			for i in 10:
				ci.draw_line(o + Vector2(i * 32, -190), o + Vector2(i * 32, 0), Color(t.darkened(0.35), 0.7), 2.2, true)
				for k in 3:
					ci.draw_line(o + Vector2(i * 32 + 8 + k * 7, -184 + (i * 29 + k * 41) % 90), o + Vector2(i * 32 + 8 + k * 7, -120 + (i * 17 + k * 23) % 90), Color(t.darkened(0.2), 0.45), 1.4, true)
			for d in [0.0, 1.0]:
				var x: float = 8.0 + d * 284.0
				ci.draw_line(o + Vector2(x, -110), o + Vector2(x + (1.0 - 2.0 * d) * 66.0, -188), Color("6a4022"), 12.0, true)
				ci.draw_line(o + Vector2(x, -112), o + Vector2(x + (1.0 - 2.0 * d) * 66.0, -190), Color("9a6438"), 7.0, true)
			for k in 4:   # Spinnennetz
				ci.draw_line(o + Vector2(296, -188), o + Vector2(296 - 44 * cos(k * 0.52), -188 + 44 * sin(k * 0.52)), Color(1, 1, 1, 0.55), 1.0, true)
				ci.draw_arc(o + Vector2(296, -188), 11.0 + k * 10.0, PI / 2.0, PI, 7, Color(1, 1, 1, 0.5), 1.0, true)
		3, 6:   # Kacheln
			for x in 11:
				ci.draw_line(o + Vector2(x * 30, -190), o + Vector2(x * 30, 0), hell, 1.8, true)
			for y in 7:
				ci.draw_line(o + Vector2(0, -190 + y * 30), o + Vector2(300, -190 + y * 30), hell, 1.8, true)
			for i in 9:
				var m := o + Vector2(15 + (i * 90) % 300, -175 + (i * 60) % 180)
				for k in 4:
					scheibe(ci, m + Vector2.from_angle(k * TAU / 4.0 + 0.78) * 4.4, 2.8, Color([Color("4a90b8"), Color("e8804a")][int(nr / 6.0)], 0.45))
				scheibe(ci, m, 2.0, Color(1, 1, 0.8, 0.8))
		1, 5:   # Blümchen
			for i in 48:
				var m := o + Vector2(14 + (i % 8) * 38 + (int(i / 8.0) % 2) * 19, -178 + int(i / 8.0) * 30)
				for k in 5:
					scheibe(ci, m + Vector2.from_angle(k * TAU / 5.0) * 3.0, 2.1, Color(t.lerp(Color("d85f8a"), 0.45), 0.6))
				scheibe(ci, m, 1.5, Color(1, 0.95, 0.6, 0.8))
		4:   # Kinderzimmer: Sterne und Wolken
			for i in 26:
				stern(ci, o + Vector2(10 + (i * 67) % 290, -182 + (i * 43) % 160), 4.0 + i % 3, Color(1, 1, 1, 0.6))
			for i in 3:
				for k in 3:
					scheibe(ci, o + Vector2(40 + i * 104 + k * 13, -150 + (i % 2) * 30 - (4 if k == 1 else 0)), 10.0 + (3 if k == 1 else 0), Color(1, 1, 1, 0.5))
		_:   # Streifen mit Bordüre
			for i in 10:
				ci.draw_rect(Rect2(o + Vector2(i * 30, -190), Vector2(15, 190)), Color(hell, 0.4))
			ci.draw_rect(Rect2(o + Vector2(0, -118), Vector2(300, 9)), tief)
			for i in 20:
				scheibe(ci, o + Vector2(8 + i * 15, -113.5), 2.6, hell)


static func call_zimmer(ci: CanvasItem, nr: int, o: Vector2) -> void:
	match nr:
		0: _speicher(ci, o)
		1: _omas_zimmer(ci, o)
		2: _musik(ci, o)
		3: _bad(ci, o)
		4: _kinder(ci, o)
		5: _schlafen(ci, o)
		6: _kueche(ci, o)
		7: _flur(ci, o)
		8: _wohnen(ci, o)


static func _speicher(ci: CanvasItem, o: Vector2) -> void:
	var gold := Color("e8c040")
	# rundes Fenster mit Sonnenstrahl
	ci.draw_polygon(PackedVector2Array([o + Vector2(132, -132), o + Vector2(168, -118), o + Vector2(222, 0), o + Vector2(120, 0)]), PackedColorArray([Color(1, 1, 0.8, 0.4), Color(1, 1, 0.8, 0.4), Color(1, 1, 0.8, 0), Color(1, 1, 0.8, 0)]))
	ovalflaeche(ci, o + Vector2(150, -128), Vector2(28, 28), Color("9a6438"), 2.4)
	ovalflaeche(ci, o + Vector2(150, -128), Vector2(21, 21), Color("a8dcf4"), 1.6)
	ci.draw_line(o + Vector2(150, -149), o + Vector2(150, -107), Color("9a6438"), 4.0, true)
	ci.draw_line(o + Vector2(129, -128), o + Vector2(171, -128), Color("9a6438"), 4.0, true)
	# Schatztruhe
	_schatten(ci, o, 82, 84)
	holz(ci, Rect2(o + Vector2(45, -30), Vector2(74, 30)), Color("a8683a"))
	flaeche_eckig(ci, [o + Vector2(43, -30), o + Vector2(45, -43), o + Vector2(56, -50), o + Vector2(108, -50), o + Vector2(119, -43), o + Vector2(121, -30)], Color("b87642"), 2.2)
	for x in [54.0, 106.0]:
		kiste(ci, Rect2(o + Vector2(x, -49), Vector2(8, 49)), gold, 1.4)
	kiste(ci, Rect2(o + Vector2(75, -36), Vector2(14, 14)), gold, 1.6)
	scheibe(ci, o + Vector2(82, -29), 2.6, DUNKEL)
	# alter Koffer mit Aufklebern
	_schatten(ci, o, 176, 72)
	flaeche(ci, o + Vector2(176, -16), 1.0, [Vector2(-34, -13), Vector2(-30, -17), Vector2(30, -17), Vector2(34, -13), Vector2(34, 13), Vector2(30, 16), Vector2(-30, 16), Vector2(-34, 13)], Color("5a8a68"), 2.2)
	ci.draw_arc(o + Vector2(176, -33), 9.0, PI, TAU, 12, Color("5a3a22"), 4.0, true)
	for x in [154.0, 192.0]:
		kiste(ci, Rect2(o + Vector2(x, -33), Vector2(7, 33)), Color("8a5a34"), 1.2)
	scheibe(ci, o + Vector2(176, -14), 7.0, Color("e8503a"))
	stern(ci, o + Vector2(176, -14), 5.0, Color.WHITE)
	# Weihnachtskiste
	_schatten(ci, o, 261, 74)
	kiste(ci, Rect2(o + Vector2(228, -34), Vector2(66, 34)), Color("d0a870"))
	ci.draw_string(ThemeDB.fallback_font, o + Vector2(228, -10), "XMAS", HORIZONTAL_ALIGNMENT_CENTER, 66, 13, Color("8a5a2a"))
	for i in 4:
		var m := o + Vector2(238 + i * 15, -40 - (i % 2) * 3)
		ovalflaeche(ci, m, Vector2(8, 8), [Color("d8303a"), gold, Color("3a9a4a"), Color("3a6ad8")][i], 1.4, 0.25)
		scheibe(ci, m + Vector2(-2.5, -3), 2.0, Color(1, 1, 1, 0.8))


static func _omas_zimmer(ci: CanvasItem, o: Vector2) -> void:
	var holzig := Color("9a6038")
	# Tischchen mit Spitzendecke und Gebissglas
	_schatten(ci, o, 45, 70)
	for x in [20.0, 66.0]:
		ci.draw_line(o + Vector2(x, -52), o + Vector2(x + (3 if x > 40 else -3), 0), holzig.darkened(0.45), 7.0, true)
		ci.draw_line(o + Vector2(x, -52), o + Vector2(x + (3 if x > 40 else -3), 0), holzig, 4.0, true)
	holz(ci, Rect2(o + Vector2(12, -57), Vector2(64, 7)), holzig)
	for i in 8:
		scheibe(ci, o + Vector2(16 + i * 8, -49), 4.2, Color("fffaf0"))
	kiste(ci, Rect2(o + Vector2(12, -58), Vector2(64, 5)), Color("fffaf0"), 1.0)
	ci.draw_rect(Rect2(o + Vector2(33, -82), Vector2(24, 24)), Color(0.75, 0.93, 1.0, 0.75))
	ci.draw_rect(Rect2(o + Vector2(33, -82), Vector2(24, 24)), Color("6fa0c0"), false, 1.8)
	kiste(ci, Rect2(o + Vector2(37, -72), Vector2(16, 5)), Color("ff9fb0"), 1.0)
	for i in 4:
		ci.draw_rect(Rect2(o + Vector2(38 + i * 3.8, -67), Vector2(3, 4)), Color.WHITE)
	ci.draw_line(o + Vector2(37, -78), o + Vector2(37, -62), Color(1, 1, 1, 0.85), 2.0, true)
	# Strickkorb
	_schatten(ci, o, 215, 58)
	for p in [[204, -29, Color("e8506a")], [224, -30, Color("5a8ad8")], [213, -37, Color("e8c040")]]:
		var m := o + Vector2(p[0], p[1])
		ovalflaeche(ci, m, Vector2(10, 10), p[2], 1.6, 0.2)
		for k in 3:
			ci.draw_arc(m, 3.0 + k * 2.6, k * 1.1, k * 1.1 + 2.0, 8, Color(p[2].darkened(0.3), 0.8), 1.3, true)
	ci.draw_line(o + Vector2(196, -54), o + Vector2(216, -30), Color("b87a42"), 2.6, true)
	ci.draw_line(o + Vector2(232, -56), o + Vector2(212, -32), Color("b87a42"), 2.6, true)
	flaeche(ci, o + Vector2(215, -12), 1.0, [Vector2(-28, -11), Vector2(28, -11), Vector2(22, 10), Vector2(0, 12), Vector2(-22, 10)], Color("c08a4a"), 2.0)
	for i in 6:
		ci.draw_line(o + Vector2(192 + i * 9, -22), o + Vector2(196 + i * 8, -2), Color("8a5a2a"), 1.8, true)
	# Ohrensessel
	_schatten(ci, o, 270, 66)
	flaeche(ci, o + Vector2(272, 0), 1.0, [Vector2(-18, -84), Vector2(18, -84), Vector2(26, -70), Vector2(25, -8), Vector2(-24, -8), Vector2(-26, -70)], Color("a84f78"), 2.4)
	for p in [[-8, -66], [8, -66], [0, -54]]:
		scheibe(ci, o + Vector2(272 + p[0], p[1]), 2.2, Color("6a2a48"))
	flaeche(ci, o + Vector2(270, -34), 1.0, [Vector2(-26, -8), Vector2(26, -8), Vector2(28, 6), Vector2(-28, 6)], Color("d07aa0"), 2.0)
	flaeche(ci, o + Vector2(243, -28), 1.0, [Vector2(-7, -22), Vector2(6, -22), Vector2(8, 24), Vector2(-8, 24)], Color("b85a86"), 2.2)
	# Omas Hochzeitsbild
	kiste(ci, Rect2(o + Vector2(206, -146), Vector2(44, 52)), Color("d8a040"), 2.0)
	kiste(ci, Rect2(o + Vector2(211, -141), Vector2(34, 42)), Color("f4ead2"), 1.0)
	for d in [-7.0, 7.0]:
		scheibe(ci, o + Vector2(228 + d, -122), 6.0, HAUT[0 if d < 0 else 6])
		oval(ci, o + Vector2(228 + d, -107), Vector2(7.5, 9), Color.WHITE if d < 0 else Color("3a3a4a"))


static func _musik(ci: CanvasItem, o: Vector2) -> void:
	var gold := Color("f0c040")
	# Trompete auf dem Hocker
	_schatten(ci, o, 43, 56)
	kiste(ci, Rect2(o + Vector2(18, -48), Vector2(50, 9)), Color("9a74c8"))
	for x in [24.0, 62.0]:
		ci.draw_line(o + Vector2(x, -40), o + Vector2(x, 0), Color("5a3a80"), 6.0, true)
	ci.draw_line(o + Vector2(16, -61), o + Vector2(56, -61), gold.darkened(0.45), 9.0, true)
	ci.draw_line(o + Vector2(16, -61), o + Vector2(56, -61), gold, 6.0, true)
	flaeche_eckig(ci, [o + Vector2(50, -65), o + Vector2(66, -70), o + Vector2(78, -80), o + Vector2(78, -42), o + Vector2(66, -52), o + Vector2(50, -57)], gold, 2.0, 0.24)
	for i in 3:
		kiste(ci, Rect2(o + Vector2(28 + i * 8, -72), Vector2(5, 13)), gold.lightened(0.2), 1.2)
	# Klavier
	_schatten(ci, o, 158, 120)
	kiste(ci, Rect2(o + Vector2(105, -94), Vector2(106, 94)), Color("40303e"))
	kiste(ci, Rect2(o + Vector2(113, -88), Vector2(90, 22)), Color("553f52"), 1.4)
	kiste(ci, Rect2(o + Vector2(140, -112), Vector2(36, 24)), Color("fffaf0"), 1.4)   # Notenblatt
	for i in 3:
		ci.draw_line(o + Vector2(144, -106 + i * 6), o + Vector2(172, -106 + i * 6), Color("8a8090"), 1.0, true)
		scheibe(ci, o + Vector2(148 + i * 9, -103 + (i % 2) * 6), 2.0, DUNKEL)
	kiste(ci, Rect2(o + Vector2(99, -64), Vector2(118, 15)), Color("33252f"))
	for i in 16:
		ci.draw_rect(Rect2(o + Vector2(103 + i * 6.9, -62), Vector2(6.0, 11)), Color("fffdf6"))
	for i in 15:
		if i % 7 not in [2, 6]:
			ci.draw_rect(Rect2(o + Vector2(107.8 + i * 6.9, -62), Vector2(3.6, 6.5)), Color.BLACK)
	for x in [112.0, 200.0]:
		ci.draw_line(o + Vector2(x, -49), o + Vector2(x, 0), Color("33252f"), 6.0, true)
	for x in [146.0, 158.0]:
		ovalflaeche(ci, o + Vector2(x, -5), Vector2(5, 2.6), gold, 1.0)
	# Trommel
	_schatten(ci, o, 258, 66)
	ovalflaeche(ci, o + Vector2(258, -4), Vector2(29, 6), Color("8a2430"), 1.6)
	kiste(ci, Rect2(o + Vector2(229, -42), Vector2(58, 38)), Color("dc4450"))
	for i in 5:
		ci.draw_line(o + Vector2(231 + i * 11, -40), o + Vector2(237 + i * 11, -6), Color("fff0c0"), 1.8, true)
		ci.draw_line(o + Vector2(242 + i * 11, -40), o + Vector2(236 + i * 11, -6), Color("fff0c0"), 1.8, true)
	kiste(ci, Rect2(o + Vector2(227, -46), Vector2(62, 6)), gold, 1.4)
	kiste(ci, Rect2(o + Vector2(227, -8), Vector2(62, 6)), gold, 1.4)
	ovalflaeche(ci, o + Vector2(258, -46), Vector2(30, 7), Color("fffaf0"), 1.8, 0.05)
	for p in [[60, -140], [92, -152], [226, -138], [262, -156]]:   # Noten an der Wand
		scheibe(ci, o + Vector2(p[0], p[1]), 5.0, Color("5a4a8a"))
		ci.draw_line(o + Vector2(p[0] + 4, p[1]), o + Vector2(p[0] + 4, p[1] - 20), Color("5a4a8a"), 2.4, true)
		ci.draw_line(o + Vector2(p[0] + 4, p[1] - 20), o + Vector2(p[0] + 13, p[1] - 14), Color("5a4a8a"), 3.0, true)


static func _bad(ci: CanvasItem, o: Vector2) -> void:
	var weiss := Color("fbfdff")
	# Spiegel, Waschbecken, Zahnbürste
	kiste(ci, Rect2(o + Vector2(22, -160), Vector2(56, 54)), Color("d8a868"))
	ci.draw_polygon(PackedVector2Array([o + Vector2(28, -154), o + Vector2(72, -154), o + Vector2(72, -112), o + Vector2(28, -112)]), PackedColorArray([Color("e8faff"), Color("b0dcf0"), Color("d8f4ff"), Color("9cd0ea")]))
	ci.draw_line(o + Vector2(36, -118), o + Vector2(58, -148), Color(1, 1, 1, 0.8), 5.0, true)
	_schatten(ci, o, 50, 36)
	flaeche(ci, o + Vector2(50, -30), 1.0, [Vector2(-9, -30), Vector2(9, -30), Vector2(7, 10), Vector2(12, 30), Vector2(-12, 30), Vector2(-7, 10)], weiss.darkened(0.06), 1.8)
	flaeche(ci, o + Vector2(50, -67), 1.0, [Vector2(-32, -8), Vector2(32, -8), Vector2(26, 7), Vector2(0, 11), Vector2(-26, 7)], weiss, 2.2)
	ci.draw_arc(o + Vector2(62, -80), 7.0, PI, TAU, 10, Color("8a96a8"), 4.4, true)
	kiste(ci, Rect2(o + Vector2(34, -93), Vector2(15, 18)), Color("ff9f4f"), 1.6)
	ci.draw_line(o + Vector2(43, -90), o + Vector2(53, -112), Color("3f8a3a"), 4.6, true)
	ci.draw_line(o + Vector2(51, -108), o + Vector2(57, -110), Color.WHITE, 7.0, true)
	# Wanne mit Schaum und Ente
	_schatten(ci, o, 154, 124)
	for x in [112.0, 196.0]:
		flaeche(ci, o + Vector2(x, -5), 1.0, [Vector2(-6, -7), Vector2(6, -7), Vector2(8, 5), Vector2(-8, 5)], Color("e8b83a"), 1.4)
	flaeche(ci, o + Vector2(154, -30), 1.0, [Vector2(-58, -24), Vector2(58, -24), Vector2(54, 6), Vector2(42, 19), Vector2(-42, 19), Vector2(-54, 6)], weiss, 2.4)
	kiste(ci, Rect2(o + Vector2(92, -58), Vector2(124, 8)), weiss, 2.0)
	for i in 9:
		var m := o + Vector2(104 + i * 12.4, -61 - (i % 3) * 4)
		ovalflaeche(ci, m, Vector2(10, 9), Color(1, 1, 1, 0.98), 1.2, 0.06)
		scheibe(ci, m + Vector2(-3, -3), 2.2, Color("d8f0ff"))
	flaeche(ci, o + Vector2(186, -76), 1.0, [Vector2(-12, -2), Vector2(-4, 3), Vector2(4, -3), Vector2(12, 0), Vector2(9, 9), Vector2(-9, 9)], Color("ffd83a"), 1.6)
	ovalflaeche(ci, o + Vector2(180, -84), Vector2(7, 7), Color("ffd83a"), 1.6)
	scheibe(ci, o + Vector2(178, -86), 1.5, DUNKEL)
	flaeche_eckig(ci, [o + Vector2(174, -85), o + Vector2(166, -82), o + Vector2(174, -80)], Color("ff8a2a"), 1.0)
	# Toilette
	_schatten(ci, o, 268, 54)
	kiste(ci, Rect2(o + Vector2(272, -92), Vector2(25, 46)), weiss)
	kiste(ci, Rect2(o + Vector2(279, -97), Vector2(11, 6)), Color("9aa6b8"), 1.2)
	flaeche(ci, o + Vector2(264, -22), 1.0, [Vector2(-24, -22), Vector2(26, -22), Vector2(22, 2), Vector2(14, 22), Vector2(-10, 22), Vector2(-12, 4)], weiss, 2.2)
	kiste(ci, Rect2(o + Vector2(237, -51), Vector2(56, 7)), Color("e0a868"), 1.8)
	# Klorolle
	ci.draw_rect(Rect2(o + Vector2(222, -84), Vector2(13, 22)), Color.WHITE)
	ovalflaeche(ci, o + Vector2(228, -84), Vector2(8, 7), weiss, 1.4)
	scheibe(ci, o + Vector2(228, -84), 2.6, Color("b89a70"))


static func _kinder(ci: CanvasItem, o: Vector2) -> void:
	# Puppenhaus
	_schatten(ci, o, 43, 74)
	kiste(ci, Rect2(o + Vector2(14, -64), Vector2(58, 64)), Color("f49ac2"))
	flaeche_eckig(ci, [o + Vector2(6, -62), o + Vector2(43, -100), o + Vector2(80, -62)], Color("d8404a"), 2.2)
	for r in 3:
		for i in 5 - r * 2 + 1:
			ci.draw_arc(o + Vector2(24 + r * 8 + i * 8, -68 - r * 9), 4.0, 0, PI, 6, Color("9a2430"), 1.4, true)
	for p in [[21, -57], [48, -57], [21, -28]]:
		kiste(ci, Rect2(o + Vector2(p[0], p[1]), Vector2(17, 19)), Color("fff2b8"), 1.6)
		ci.draw_line(o + Vector2(p[0] + 8.5, p[1]), o + Vector2(p[0] + 8.5, p[1] + 19), Color("c86a94"), 1.6, true)
	kiste(ci, Rect2(o + Vector2(49, -27), Vector2(15, 27)), Color("8a5ad0"), 1.6)
	scheibe(ci, o + Vector2(61, -13), 1.6, Color("ffe45c"))
	# Bauklötze
	_schatten(ci, o, 220, 62)
	for i in 5:
		var r := Rect2(o + Vector2(193 + i * 11, -42 + (i * 5) % 9), Vector2(13, 13))
		kiste(ci, r, FARBEN[(i * 3) % 10], 1.6)
		ci.draw_string(ThemeDB.fallback_font, r.position + Vector2(0, 11), "ABCDE"[i], HORIZONTAL_ALIGNMENT_CENTER, 13, 10, Color.WHITE)
	kiste(ci, Rect2(o + Vector2(190, -29), Vector2(60, 29)), Color("4f8fd0"))
	for i in 3:
		stern(ci, o + Vector2(203 + i * 17, -14), 6.0, Color("ffe45c"))
	# Gummistiefel
	_schatten(ci, o, 278, 40)
	for k in 2:
		flaeche(ci, o + Vector2(270 + k * 13, 0), 1.0, [Vector2(-7, -38 + k * 3), Vector2(6, -38 + k * 3), Vector2(7, -14), Vector2(17, -9), Vector2(18, -1), Vector2(-8, -1)], Color("f0c020").darkened(0.12 * (1 - k)), 2.0)
	# Teddy an der Wand entlang und Drachen
	var b := o + Vector2(126, 0)
	_schatten(ci, o, 126, 40)
	for d in [-1.0, 1.0]:
		ovalflaeche(ci, b + Vector2(d * 12, -6), Vector2(8, 6), Color("b87a42"), 1.6)
		ovalflaeche(ci, b + Vector2(d * 9, -46), Vector2(6, 6), Color("b87a42"), 1.6)
		ovalflaeche(ci, b + Vector2(d * 15, -22), Vector2(5, 9), Color("b87a42"), 1.6)
	ovalflaeche(ci, b + Vector2(0, -17), Vector2(14, 15), Color("c88a50"), 1.8)
	ovalflaeche(ci, b + Vector2(0, -15), Vector2(8, 9), Color("ecc890"), 0.0)
	ovalflaeche(ci, b + Vector2(0, -38), Vector2(13, 11), Color("c88a50"), 1.8)
	ovalflaeche(ci, b + Vector2(0, -34), Vector2(6, 4.6), Color("ecc890"), 0.0)
	for d in [-5.0, 5.0]:
		scheibe(ci, b + Vector2(d, -40), 1.8, DUNKEL)
	scheibe(ci, b + Vector2(0, -36), 2.0, DUNKEL)
	flaeche_eckig(ci, [o + Vector2(232, -158), o + Vector2(256, -128), o + Vector2(232, -96), o + Vector2(214, -128)], Color("8fd86a"), 2.0)
	ci.draw_line(o + Vector2(232, -158), o + Vector2(232, -96), Color("3f7a2a"), 1.6, true)
	ci.draw_line(o + Vector2(214, -128), o + Vector2(256, -128), Color("3f7a2a"), 1.6, true)


static func _schlafen(ci: CanvasItem, o: Vector2) -> void:
	var h := Color("a86a3c")
	# Bett
	_schatten(ci, o, 84, 146)
	holz(ci, Rect2(o + Vector2(14, -82), Vector2(12, 82)), h)
	holz(ci, Rect2(o + Vector2(142, -48), Vector2(11, 48)), h)
	kiste(ci, Rect2(o + Vector2(24, -18), Vector2(120, 10)), h.darkened(0.15))
	kiste(ci, Rect2(o + Vector2(24, -34), Vector2(120, 18)), Color("fbfdff"), 1.8)
	flaeche(ci, o + Vector2(54, -46), 1.0, [Vector2(-28, -9), Vector2(0, -12), Vector2(28, -9), Vector2(31, 4), Vector2(26, 11), Vector2(-26, 11), Vector2(-31, 4)], Color("fffdf8"), 2.0)
	ci.draw_arc(o + Vector2(50, -40), 14.0, PI * 1.1, PI * 1.7, 8, Color(0.6, 0.6, 0.75, 0.5), 1.8, true)
	flaeche(ci, o + Vector2(112, -34), 1.0, [Vector2(-32, -13), Vector2(28, -11), Vector2(33, 0), Vector2(33, 21), Vector2(-34, 21), Vector2(-37, 2)], Color("5a7ed0"), 2.2)
	for i in 9:   # Patchwork
		stern(ci, o + Vector2(88 + (i % 5) * 12.5, -37 + int(i / 5.0) * 15), 3.6, Color(1, 1, 0.75, 0.85))
	# Hausschuh mit Bommel
	_schatten(ci, o, 183, 36)
	flaeche(ci, o + Vector2(183, -7), 1.0, [Vector2(-17, -3), Vector2(-9, -10), Vector2(3, -6), Vector2(17, -3), Vector2(18, 5), Vector2(-16, 6)], Color("e0708c"), 2.0)
	ovalflaeche(ci, o + Vector2(174, -15), Vector2(5.4, 5.4), Color("fff0f4"), 1.4)
	# Kommode mit der berühmten Schublade
	_schatten(ci, o, 257, 80)
	holz(ci, Rect2(o + Vector2(220, -98), Vector2(74, 98)), h)
	kiste(ci, Rect2(o + Vector2(215, -103), Vector2(84, 8)), h.lightened(0.15))
	for i in 3:
		kiste(ci, Rect2(o + Vector2(226, -91 + i * 30), Vector2(62, 25)), h.lightened(0.1), 1.6)
		for d in [-14.0, 14.0]:
			ovalflaeche(ci, o + Vector2(257 + d, -78 + i * 30), Vector2(3.4, 3.4), Color("e8c050"), 1.2)
	flaeche(ci, o + Vector2(257, -60), 1.0, [Vector2(-24, -6), Vector2(24, -6), Vector2(20, 7), Vector2(7, 2), Vector2(0, 10), Vector2(-7, 2), Vector2(-20, 7)], Color("fffdf8"), 1.6)
	for i in 4:
		herz_klein(ci, o + Vector2(242 + i * 10, -61), Color("e8506a"))
	# Wecker und Mondbild
	ovalflaeche(ci, o + Vector2(238, -114), Vector2(10, 10), Color("e8503a"), 1.8)
	ovalflaeche(ci, o + Vector2(238, -114), Vector2(7, 7), Color("fffdf4"), 1.0, 0.0)
	ci.draw_line(o + Vector2(238, -114), o + Vector2(238, -119), DUNKEL, 1.5, true)
	ci.draw_line(o + Vector2(238, -114), o + Vector2(242, -112), DUNKEL, 1.5, true)


static func herz_klein(ci: CanvasItem, m: Vector2, farbe: Color) -> void:
	for d in [-1.4, 1.4]:
		scheibe(ci, m + Vector2(d, -1), 1.9, farbe)
	ci.draw_colored_polygon(PackedVector2Array([m + Vector2(-3.1, -0.4), m + Vector2(3.1, -0.4), m + Vector2(0, 3.6)]), farbe)


static func _kueche(ci: CanvasItem, o: Vector2) -> void:
	# Hängeregal mit Tassen
	holz(ci, Rect2(o + Vector2(16, -128), Vector2(146, 8)), Color("b87a42"))
	for i in 5:
		var m := o + Vector2(32 + i * 28, -137)
		kiste(ci, Rect2(m + Vector2(-8, -9), Vector2(16, 17)), FARBEN[(i * 3 + 1) % 10], 1.6)
		ci.draw_arc(m + Vector2(9, -1), 4.6, -PI / 2.0, PI / 2.0, 8, FARBEN[(i * 3 + 1) % 10].darkened(0.3), 2.4, true)
	# Unterschränke
	_schatten(ci, o, 89, 170)
	for i in 3:
		kiste(ci, Rect2(o + Vector2(14 + i * 50, -60), Vector2(50, 60)), Color("ee9450"))
		kiste(ci, Rect2(o + Vector2(20 + i * 50, -53), Vector2(38, 46)), Color("f8ae70"), 1.4)
		ovalflaeche(ci, o + Vector2(52 + i * 50, -32), Vector2(3.4, 3.4), Color("fff4d8"), 1.2)
	kiste(ci, Rect2(o + Vector2(9, -67), Vector2(160, 9)), Color("fff4e0"), 2.0)
	# Müsli
	flaeche(ci, o + Vector2(55, -76), 1.0, [Vector2(-22, -8), Vector2(22, -8), Vector2(15, 6), Vector2(8, 9), Vector2(-8, 9), Vector2(-15, 6)], Color("4a8fd0"), 2.0)
	ovalflaeche(ci, o + Vector2(55, -84), Vector2(21, 5.4), Color("fff8ec"), 1.6, 0.05)
	for i in 9:
		ovalflaeche(ci, o + Vector2(41 + (i * 13) % 29, -86 + (i * 3) % 5), Vector2(3.4, 2.4), [Color("d8a050"), Color("b8702a"), Color("d8303a")][i % 3], 0.8)
	# Butterdose
	kiste(ci, Rect2(o + Vector2(102, -72), Vector2(46, 6)), Color("dfe9f2"), 1.6)
	kiste(ci, Rect2(o + Vector2(110, -85), Vector2(30, 14)), Color("ffe45c"), 1.6)
	ci.draw_line(o + Vector2(118, -84), o + Vector2(118, -72), Color("e0b830"), 1.4, true)
	# Herd mit Toaster
	_schatten(ci, o, 254, 88)
	kiste(ci, Rect2(o + Vector2(214, -64), Vector2(80, 64)), Color("e2e8ee"))
	kiste(ci, Rect2(o + Vector2(223, -46), Vector2(62, 38)), Color("2c3444"), 2.0)
	weich(ci, o + Vector2(254, -26), Vector2(30, 17), Color(1, 0.55, 0.15, 0.6))
	for i in 4:
		ovalflaeche(ci, o + Vector2(230 + i * 16, -55), Vector2(3.8, 3.8), Color("4a5262"), 1.0)
	flaeche(ci, o + Vector2(259, -76), 1.0, [Vector2(-22, -11), Vector2(-17, -15), Vector2(17, -15), Vector2(22, -11), Vector2(23, 11), Vector2(-23, 11)], Color("dc4450"), 2.2, 0.24)
	for d in [-8.0, 6.0]:
		flaeche(ci, o + Vector2(259 + d, -94), 1.0, [Vector2(-8, -6), Vector2(8, -6), Vector2(7, 6), Vector2(-7, 6)], Color("e0a050"), 1.4)
	kiste(ci, Rect2(o + Vector2(243, -92), Vector2(32, 4)), Color("33252f"), 0.8)
	# Pfanne an der Wand
	ci.draw_line(o + Vector2(254, -164), o + Vector2(254, -140), Color("5a3a22"), 5.0, true)
	ovalflaeche(ci, o + Vector2(254, -126), Vector2(17, 17), Color("4a4454"), 2.0, 0.25)


static func _flur(ci: CanvasItem, o: Vector2) -> void:
	var h := Color("a86a3c")
	# Garderobe
	holz(ci, Rect2(o + Vector2(12, -138), Vector2(76, 11)), h)
	for i in 3:
		var x := 26.0 + i * 24.0
		var f: Color = [Color("e8503a"), Color("2f8fd8"), Color("4fae4a")][i]
		ovalflaeche(ci, o + Vector2(x, -127), Vector2(3.6, 3.6), Color("e8c050"), 1.2)
		flaeche(ci, o + Vector2(x, -96), 1.0, [Vector2(-6, -28), Vector2(6, -28), Vector2(12, -20), Vector2(11, 22), Vector2(-11, 22), Vector2(-12, -20)], f, 2.0)
		ci.draw_line(o + Vector2(x, -118), o + Vector2(x, -75), f.darkened(0.35), 1.6, true)
		for k in 3:
			scheibe(ci, o + Vector2(x + 3, -110 + k * 11), 1.5, Color("fff4d8"))
	# Turnschuh
	_schatten(ci, o, 40, 42)
	flaeche(ci, o + Vector2(40, -8), 1.0, [Vector2(-18, -9), Vector2(-7, -11), Vector2(1, -5), Vector2(16, -2), Vector2(20, 4), Vector2(-18, 4)], Color("e8503a"), 2.0)
	kiste(ci, Rect2(o + Vector2(21, -5), Vector2(40, 5)), Color.WHITE, 1.4)
	for i in 3:
		ci.draw_line(o + Vector2(33 + i * 5, -18 + i * 3), o + Vector2(38 + i * 5, -14 + i * 3), Color.WHITE, 2.0, true)
	# Kommode mit Fahrradhelm, davor die Schultasche
	_schatten(ci, o, 244, 104)
	holz(ci, Rect2(o + Vector2(196, -58), Vector2(96, 58)), h)
	kiste(ci, Rect2(o + Vector2(190, -65), Vector2(108, 8)), h.lightened(0.15))
	kiste(ci, Rect2(o + Vector2(203, -51), Vector2(48, 20)), h.lightened(0.08), 1.4)
	flaeche(ci, o + Vector2(222, -74), 1.0, [Vector2(-22, 6), Vector2(-20, -8), Vector2(-6, -18), Vector2(10, -16), Vector2(21, -5), Vector2(23, 6)], Color("3f9ae0"), 2.2, 0.24)
	for i in 3:
		ci.draw_line(o + Vector2(209 + i * 11, -70), o + Vector2(212 + i * 9, -85 - (3 if i == 1 else 0)), Color("1f4a78"), 3.4, true)
	_schatten(ci, o, 278, 46)
	flaeche(ci, o + Vector2(278, -26), 1.0, [Vector2(-20, -20), Vector2(-14, -26), Vector2(14, -26), Vector2(20, -20), Vector2(21, 25), Vector2(-21, 25)], Color("58b850"), 2.2)
	kiste(ci, Rect2(o + Vector2(262, -28), Vector2(32, 20)), Color("8fdc80"), 1.6)
	stern(ci, o + Vector2(278, -18), 6.5, Color("ffe45c"))
	# Spiegel im Flur
	ovalflaeche(ci, o + Vector2(243, -132), Vector2(21, 27), Color("d8a040"), 2.0)
	ovalflaeche(ci, o + Vector2(243, -132), Vector2(16, 22), Color("cdeefa"), 1.0, 0.1)
	ci.draw_line(o + Vector2(236, -122), o + Vector2(248, -144), Color(1, 1, 1, 0.9), 3.4, true)


static func _wohnen(ci: CanvasItem, o: Vector2) -> void:
	var h := Color("8a5a38")
	# Beistelltisch mit Chipstüte
	_schatten(ci, o, 43, 56)
	holz(ci, Rect2(o + Vector2(20, -40), Vector2(46, 8)), h.lightened(0.2))
	for x in [25.0, 61.0]:
		ci.draw_line(o + Vector2(x, -32), o + Vector2(x, 0), h, 6.0, true)
	flaeche_eckig(ci, [o + Vector2(27, -40), o + Vector2(59, -40), o + Vector2(62, -70), o + Vector2(24, -70)], Color("e8503a"), 2.0, 0.2)
	for i in 7:
		ovalflaeche(ci, o + Vector2(28 + (i * 11) % 32, -72 - (i % 3) * 3), Vector2(6, 4), Color("f6cc5a"), 1.2)
	ci.draw_string(ThemeDB.fallback_font, o + Vector2(24, -50), "CHIPS", HORIZONTAL_ALIGNMENT_CENTER, 38, 11, Color("fff0c0"))
	# Sofa
	_schatten(ci, o, 142, 134)
	flaeche(ci, o + Vector2(142, -50), 1.0, [Vector2(-54, -24), Vector2(-42, -32), Vector2(0, -34), Vector2(42, -32), Vector2(54, -24), Vector2(56, 6), Vector2(55, 33), Vector2(0, 34), Vector2(-55, 33), Vector2(-56, 6)], Color("479a94"), 2.4)
	for d in [-26.0, 26.0]:
		flaeche(ci, o + Vector2(142 + d, -28), 1.0, [Vector2(-25, -11), Vector2(25, -11), Vector2(27, 8), Vector2(-27, 8)], Color("6cc4bc"), 2.0)
		scheibe(ci, o + Vector2(142 + d, -62), 2.0, Color("26605c"))
	for d in [-1.0, 1.0]:
		flaeche(ci, o + Vector2(142 + d * 58, -26), 1.0, [Vector2(-10, -20), Vector2(-5, -27), Vector2(5, -27), Vector2(10, -20), Vector2(10, 23), Vector2(-10, 23)], Color("3a8680"), 2.2)
	flaeche(ci, o + Vector2(142, -47), 1.0, [Vector2(-20, -8), Vector2(0, -11), Vector2(20, -8), Vector2(18, 9), Vector2(0, 11), Vector2(-18, 9)], Color("f6c850"), 2.0)
	# Fernseher mit Katzenvideo
	_schatten(ci, o, 258, 78)
	holz(ci, Rect2(o + Vector2(222, -44), Vector2(74, 44)), h)
	kiste(ci, Rect2(o + Vector2(228, -36), Vector2(28, 28)), h.lightened(0.12), 1.4)
	kiste(ci, Rect2(o + Vector2(262, -36), Vector2(28, 28)), h.lightened(0.12), 1.4)
	weich(ci, o + Vector2(256, -98), Vector2(62, 52), Color(0.4, 0.75, 1.0, 0.4))
	kiste(ci, Rect2(o + Vector2(216, -130), Vector2(80, 60)), Color("20222c"))
	ci.draw_polygon(PackedVector2Array([o + Vector2(222, -124), o + Vector2(290, -124), o + Vector2(290, -76), o + Vector2(222, -76)]), PackedColorArray([Color("9ae0ff"), Color("6ab8f0"), Color("4a90d8"), Color("7ac8f8")]))
	ovalflaeche(ci, o + Vector2(256, -96), Vector2(13, 11), Color("f0a040"), 1.6)
	for d in [-1.0, 1.0]:
		flaeche_eckig(ci, [o + Vector2(256 + d * 12, -99), o + Vector2(256 + d * 11, -114), o + Vector2(256 + d * 3, -106)], Color("f0a040"), 1.4)
		scheibe(ci, o + Vector2(256 + d * 5, -98), 1.8, DUNKEL)
	kiste(ci, Rect2(o + Vector2(246, -52), Vector2(32, 7)), Color("33363f"), 1.4)   # Fernbedienung
	for i in 5:
		scheibe(ci, o + Vector2(251 + i * 5.4, -49), 1.4, [Color("ff5a5a"), Color.WHITE][mini(i, 1)])
	# Stehlampe hinterm Sofa
	ci.draw_line(o + Vector2(76, -60), o + Vector2(76, -122), Color("5a3a22"), 3.4, true)
	weich(ci, o + Vector2(76, -126), Vector2(44, 40), Color(1, 0.88, 0.5, 0.6))
	flaeche_eckig(ci, [o + Vector2(68, -146), o + Vector2(84, -146), o + Vector2(93, -120), o + Vector2(59, -120)], Color("fff0c0"), 1.8)


# ---------- Schmuck ----------

static func schmuck(ci: CanvasItem, platz: int, zustand: int, o: Vector2, zeit: float) -> void:
	var nr := int(platz / 3.0)
	var a: Color = FARBEN[(nr * 3 + 1) % 10]
	var b: Color = FARBEN[(nr * 3 + 4) % 10]
	match platz % 3:
		0:   # Bild an der Wand (o = Ecke des Zimmers unten links)
			var m := o + Vector2(225 if nr % 3 != 0 or nr == 0 else 150, -138)
			weich(ci, m + Vector2(4, 7), Vector2(46, 38), Color(0, 0, 0, 0.35))
			kiste(ci, Rect2(m - Vector2(31, 25), Vector2(62, 50)), Color("d8a030"), 2.0)
			ci.draw_rect(Rect2(m - Vector2(25, 19), Vector2(50, 38)), Color("bfe6f8"))
			match nr % 3:
				0: scheibe(ci, m + Vector2(12, -8), 7, Color("ffe45c")); ci.draw_colored_polygon(PackedVector2Array([m + Vector2(-25, 19), m + Vector2(-6, -8), m + Vector2(12, 19)]), a)
				1: 
					for i in 6: scheibe(ci, m + Vector2.from_angle(i * TAU / 6.0) * 9.0, 6.5, a)
					scheibe(ci, m, 6, Color("ffe45c"))
				2: scheibe(ci, m + Vector2(0, 2), 13, a); scheibe(ci, m + Vector2(-9, -10), 5, a); scheibe(ci, m + Vector2(9, -10), 5, a); scheibe(ci, m + Vector2(-4, 0), 2, DUNKEL); scheibe(ci, m + Vector2(4, 0), 2, DUNKEL)
		1:   # Teppich
			ovalflaeche(ci, o + Vector2(150, -2), Vector2(120, 7), a, 2.0)
			oval(ci, o + Vector2(150, -2.5), Vector2(98, 4.8), b.lightened(0.45))
			oval(ci, o + Vector2(150, -2.5), Vector2(66, 3.2), a.lightened(0.15))
			for i in 15:   # Fransen
				ci.draw_line(o + Vector2(36 + i * 16.3, 3), o + Vector2(34 + i * 16.6, 7), b.lightened(0.45), 2.0, true)
		2:   # Girlande oder Lichterkette
			var alt := o + Vector2(6, -184)
			for i in range(1, 13):
				var t := i / 12.0
				var p := o + Vector2(6 + 288 * t, -184 + sin(t * PI) * 24.0)
				ci.draw_line(alt, p, DUNKEL, 2)
				alt = p
				if i < 12:
					var f: Color = FARBEN[(i + nr) % 10]
					if nr % 2 == 0:
						eckig(ci, p, [Vector2(-10, 0), Vector2(10, 0), Vector2(roundf(sin(zeit * 2.0 + i) * 2.0), 20)], f, 1.4)
					else:
						weich(ci, p + Vector2(0, 6), Vector2(19, 19), Color(f.lightened(0.3), 0.6 + 0.35 * sin(zeit * 3.0 + i)))
						ovalflaeche(ci, p + Vector2(0, 6), Vector2(5, 6), f.lightened(0.25), 1.2)
	if zustand == 2:   # angeknabbert
		var m: Vector2 = o + [Vector2(225 if nr % 3 != 0 or nr == 0 else 150, -138), Vector2(150, -4), Vector2(150, -156)][platz % 3]
		for i in 3:
			scheibe(ci, m + Vector2(14 + i * 9, 10 - i * 7), 7, TAPETEN[nr])
