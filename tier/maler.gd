extends RefCounted
# Malt das Familien-Tier in allen Formen, seine Sachen und das Essen.

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
const FARBEN := [Color("ff8fa8"), Color("ffb347"), Color("ffe066"), Color("8fdc72"), Color("5fd6c4"),
	Color("6fb4ff"), Color("a98bff"), Color("e58ae0"), Color("c99a6b"), Color("b9c4d6")]
# Die 16 Malfarben (a bis p)
const MALFARBEN := [Color("ffffff"), Color("2a2140"), Color("ff4f5f"), Color("ff8a2a"), Color("ffd21f"), Color("5fc83f"), Color("1f8a4a"), Color("3fd0e0"),
	Color("2f7fe8"), Color("7a4fd8"), Color("ff6fc0"), Color("f6c9a0"), Color("9a5a2a"), Color("5a3a24"), Color("9aa4b8"), Color("c8f04a")]
# ================================================================
const DUNKEL := Color("2a2140")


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


# =================================================================
#  DAS SELBST GEMALTE FELL: aus 16 x 16 Kästchen werden weiche Flecken
# =================================================================

static var _felle := {}

static func fell(bild: String) -> Texture2D:
	if bild.length() != 256:
		return null
	if not _felle.has(bild):
		if _felle.size() > 60:
			_felle.clear()
		var g := 112
		var b := Image.create(g, g, true, Image.FORMAT_RGBA8)
		for y in g:
			for x in g:
				var m := Vector2(x + 0.5, y + 0.5) / g
				var rund := (m * 2.0 - Vector2.ONE).length()
				if rund > 1.0:
					continue
				var q := m * 16.0 - Vector2(0.5, 0.5)
				var ecke := q.floor()
				var f := q - ecke
				var stimmen := {}   # welche Farbe ist hier am stärksten?
				for k in 4:
					var p := Vector2i(ecke) + Vector2i(k % 2, int(k / 2.0))
					if p.x < 0 or p.y < 0 or p.x > 15 or p.y > 15:
						continue
					var z := bild[p.y * 16 + p.x]
					stimmen[z] = stimmen.get(z, 0.0) + (f.x if k % 2 else 1.0 - f.x) * (f.y if k > 1 else 1.0 - f.y)
				var sieger := "."
				for z in stimmen:
					if stimmen[z] > stimmen.get(sieger, 0.0):
						sieger = z
				if sieger == ".":
					continue
				var schatten := (m.x - 0.5) * 0.25 + (m.y - 0.5) * 0.42
				var c: Color = MALFARBEN[clampi(sieger.unicode_at(0) - 97, 0, 15)]
				c = c.darkened(schatten) if schatten > 0.0 else c.lightened(-schatten * 0.5)
				c.a = clampf((1.0 - rund) * 22.0, 0.0, 1.0) * clampf((stimmen[sieger] - stimmen.get(".", 0.0)) * 6.0, 0.0, 1.0)
				b.set_pixel(x, y, c)
		b.generate_mipmaps()
		_felle[bild] = ImageTexture.create_from_image(b)
	return _felle[bild]


# Ein gemaltes Bild mit scharfen Kästchen (für den Bilderrahmen)
static var _pixelbilder := {}

static func pixelbild(bild: String, papier := Color("fffaf0")) -> Texture2D:
	var name := bild + papier.to_html()
	if not _pixelbilder.has(name):
		var b := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		b.fill(papier)
		for i in mini(bild.length(), 256):
			if bild[i] != ".":
				b.set_pixel(i % 16, int(i / 16.0), MALFARBEN[clampi(bild.unicode_at(i) - 97, 0, 15)])
		b.resize(192, 192, Image.INTERPOLATE_NEAREST)
		_pixelbilder[name] = ImageTexture.create_from_image(b)
	return _pixelbilder[name]


# =================================================================
#  DAS WESEN
# =================================================================

# Körpermaße: r = halbe Breite und Höhe, auge = Höhe der Augen (über der Körpermitte), ohr = Art der Ohren
const KOERPER := {
	"baby": {"r": Vector2(64, 58), "auge": 4.0, "ohr": "knopf", "gross": 1.18},
	"kind": {"r": Vector2(68, 72), "auge": 18.0, "ohr": "rund", "gross": 1.05},
	"teenie": {"r": Vector2(66, 86), "auge": 30.0, "ohr": "spitz", "gross": 1.0},
	"moppel": {"r": Vector2(100, 90), "auge": 26.0, "ohr": "rund", "gross": 1.0},
	"flitzer": {"r": Vector2(64, 94), "auge": 36.0, "ohr": "lang", "gross": 1.0},
	"glanz": {"r": Vector2(76, 92), "auge": 32.0, "ohr": "spitz", "gross": 1.0},
	"knuddel": {"r": Vector2(84, 88), "auge": 28.0, "ohr": "schlapp", "gross": 1.0},
	"stern": {"r": Vector2(78, 92), "auge": 30.0, "ohr": "fuehler", "gross": 1.0},
	"zottel": {"r": Vector2(86, 86), "auge": 24.0, "ohr": "zottel", "gross": 1.0},
}
const FORM_NAMEN := {"moppel": "ein Moppel", "flitzer": "ein Flitzer", "glanz": "ein Glanzling", "knuddel": "ein Knuddel", "stern": "ein seltener Sternling", "zottel": "ein Zottel"}
const FORM_TEXTE := {"moppel": "Ihr habt es sehr gut gefüttert!", "flitzer": "Ihr habt ganz viel mit ihm gespielt!", "glanz": "So sauber war noch nie ein Tier!",
	"knuddel": "So viel wurde noch nie gekuschelt!", "stern": "Von allem genau richtig. Den gibt es fast nie!", "zottel": "Wild und etwas vernachlässigt, aber es hat Charakter."}


# o = wo die Füße stehen. t: "stufe", "form", "farbe", "muster", "an" (Kleidung), dazu
#   "gesicht" ("froh", "jubel", "traurig", "sauer", "krank", "schlaeft", "isst", "staunt", "muede"), "zeit", "blick" (Vector2), "stauch", "neig", "arme" (0 bis 1), "schaum"
static func wesen(ci: CanvasItem, o: Vector2, s: float, t: Dictionary) -> void:
	var stufe: String = t.get("stufe", "kind")
	if stufe == "ei":
		ei(ci, o, s, t)
		return
	var wer: String = t.get("form", "") if stufe == "gross" else stufe
	var k: Dictionary = KOERPER.get(wer, KOERPER["kind"])
	var zeit: float = t.get("zeit", 0.0)
	var gesicht: String = t.get("gesicht", "froh")
	var farbe: Color = FARBEN[posmod(int(t.get("farbe", 0)), 10)]
	if gesicht == "krank":
		farbe = farbe.lerp(Color("a8c890"), 0.45)
	var r: Vector2 = k["r"]
	var atmen := sin(zeit * (1.4 if gesicht == "schlaeft" else 2.6)) * 0.018
	var stauch: float = t.get("stauch", 1.0) + atmen
	var alt := grund
	var gr: float = s * k["gross"]
	grund = alt * Transform2D(t.get("neig", 0.0), Vector2(gr * (2.0 - stauch), gr * stauch), 0.0, o)
	ci.draw_set_transform_matrix(grund)
	var m := Vector2(0, -r.y - 10.0)      # Körpermitte
	var an: Dictionary = t.get("an", {})
	weich(ci, Vector2(0, -2), Vector2(r.x * 1.25, 17), Color(0.1, 0.05, 0.2, 0.38))
	if an.get("hals", "") == "superumhang":
		_umhang(ci, m, r, zeit)
	_hinten(ci, wer, m, r, farbe, zeit)
	_ohren(ci, k["ohr"], m, r, farbe, zeit, gesicht)
	# Füße
	for d: float in [-1.0, 1.0]:
		var hebt := maxf(sin(zeit * 9.0 + d * PI / 2.0), 0.0) * 9.0 if gesicht == "jubel" else 0.0
		ovalflaeche(ci, Vector2(d * r.x * 0.45, -9 - hebt), Vector2(24, 13), farbe.darkened(0.14) if wer != "flitzer" else Color("ff4f5f"), 2.6)
		if wer == "flitzer":
			ci.draw_rect(Rect2(d * r.x * 0.45 - 20, -3 - hebt, 40, 5), Color.WHITE)
	# Körper
	if wer in ["zottel", "knuddel"]:
		_zotteln(ci, m, r, farbe, wer == "zottel", zeit)
	ovalflaeche(ci, m, r, farbe, 3.2, 0.2)
	var bauch := Vector2(r.x * 0.62, r.y * 0.5)
	ovalflaeche(ci, m + Vector2(0, r.y * 0.42), bauch, farbe.lerp(Color("fff6e0"), 0.62), 0.0, 0.09)
	var muster := fell(t.get("muster", ""))
	if muster != null:
		ci.draw_texture_rect(muster, Rect2(m - r, r * 2.0), false)
	elif wer == "knuddel":
		herz(ci, m + Vector2(0, r.y * 0.45), 24, Color("ff6f9a"))
	elif wer == "stern":
		stern(ci, m + Vector2(0, r.y * 0.45), 24, Color("ffd21f"), sin(zeit) * 0.15)
	weich(ci, m + Vector2(-r.x * 0.36, -r.y * 0.52), Vector2(r.x * 0.5, r.y * 0.34), Color(1, 1, 1, 0.42))
	if wer == "glanz":
		for i in 4:
			var f := maxf(sin(zeit * 2.2 + i * 1.7), 0.0)
			stern(ci, m + Vector2([-0.7, 0.75, -0.95, 0.5][i] * r.x, [-0.5, -0.2, 0.4, 0.75][i] * r.y), 11.0 * f, Color(1, 1, 1, 0.95), zeit)
	_kleid_hals(ci, an.get("hals", ""), m, r, k["auge"], zeit)
	_gesicht(ci, m + Vector2(0, -k["auge"]), r, gesicht, farbe, zeit, t.get("blick", Vector2.ZERO), wer)
	_kleid_gesicht(ci, an.get("gesicht", ""), m + Vector2(0, -k["auge"]), r, wer)
	# Arme
	var hoch: float = t.get("arme", 1.0 if gesicht == "jubel" else 0.0)
	if wer != "baby" or hoch > 0.0:
		for d: float in [-1.0, 1.0]:
			var schulter := m + Vector2(d * r.x * 0.86, r.y * 0.12)
			var hand := schulter + Vector2(d * 20, 24).lerp(Vector2(d * 30, -44 + sin(zeit * 11.0 + d) * 7.0), hoch)
			if gesicht == "isst":
				hand = m + Vector2(d * 22, -k["auge"] + 42 + sin(zeit * 14.0) * 4.0)
			ci.draw_line(schulter, hand, farbe.darkened(0.52), 23, true)
			scheibe(ci, hand, 14, farbe.darkened(0.52))
			ci.draw_line(schulter, hand, farbe.darkened(0.03), 18, true)
			scheibe(ci, hand, 11.5, farbe.lightened(0.12))
	var oben := m + Vector2(0, -r.y)
	if wer in ["baby", "teenie", "zottel"] and an.get("kopf", "") in ["", "schleife", "blumenkranz"]:
		_haare(ci, wer, oben, farbe, zeit)
	_kleid_kopf(ci, an.get("kopf", ""), oben, r, zeit)
	var schaum: float = t.get("schaum", 0.0)
	for i in int(schaum * 34.0):
		var w := i * 2.4
		scheibe(ci, m + Vector2(cos(w) * r.x, sin(w * 1.3) * r.y) * (0.55 + 0.5 * fposmod(i * 0.37, 1.0)), 13.0 + 8.0 * fposmod(i * 0.61, 1.0), Color(1, 1, 1, 0.92))
	grund = alt
	ci.draw_set_transform_matrix(grund)


static func _hinten(ci: CanvasItem, wer: String, m: Vector2, r: Vector2, farbe: Color, zeit: float) -> void:
	var w := sin(zeit * 3.0) * 9.0
	match wer:
		"flitzer":   # Blitz-Schwanz
			var p := PackedVector2Array()
			for e in [[44, 44], [88, 26], [80, 10], [132, -40], [66, -4], [74, 12], [44, 24]]:
				p.append(m + Vector2(e[0], e[1] + w * (e[0] - 48.0) / 80.0))
			form(ci, p, Color("ffd21f"), 3.0)
		"stern":   # kleine Flügel
			for d: float in [-1.0, 1.0]:
				for i in 3:
					ovalflaeche(ci, m + Vector2(d * (r.x + 14 + i * 13), -8 + i * 12 - absf(w) * (1.0 + i * 0.3)), Vector2(24 - i * 4, 15 - i * 2), Color("fdf6ff"), 2.4)
		"moppel", "kind", "baby":
			ovalflaeche(ci, m + Vector2(r.x * 0.95, r.y * 0.45 + w * 0.4), Vector2(18, 16), farbe.lightened(0.18), 2.6)
		"glanz":
			for i in 3:
				ovalflaeche(ci, m + Vector2(r.x + 6 + i * 13, r.y * (0.5 - i * 0.2) + w * i * 0.4), Vector2(18 - i * 2, 13 - i), farbe.lightened(0.1 * i), 2.4)
		_:
			for i in 4:
				scheibe(ci, m + Vector2(r.x * 0.85 + i * 13, r.y * 0.5 - i * i * 4.0 + w * i * 0.35), 15.5 - i * 1.5, farbe.darkened(0.52))
			for i in 4:
				scheibe(ci, m + Vector2(r.x * 0.85 + i * 13, r.y * 0.5 - i * i * 4.0 + w * i * 0.35), 12.5 - i * 1.5, farbe.darkened(0.05))


static func _ohren(ci: CanvasItem, art: String, m: Vector2, r: Vector2, farbe: Color, zeit: float, gesicht: String) -> void:
	var haengt := 0.45 if gesicht in ["traurig", "sauer", "krank", "schlaeft"] else 0.0
	var zuckt := maxf(sin(zeit * 0.9), 0.96) * 2.0 - 1.92
	var innen := farbe.lerp(Color("ff9ab0"), 0.6)
	for d: float in [-1.0, 1.0]:
		var o := m + Vector2(d * r.x * 0.62, -r.y * 0.74)
		match art:
			"knopf":
				ovalflaeche(ci, o + Vector2(d * 4, -2), Vector2(15, 15), farbe, 3.0)
			"rund":
				ovalflaeche(ci, o + Vector2(d * 5, -10 + haengt * 16), Vector2(25, 25), farbe, 3.0)
				oval(ci, o + Vector2(d * 5, -7 + haengt * 16), Vector2(14, 14), innen)
			"spitz", "zottel":
				var spitze := Vector2(d * (18 + haengt * 36), -52 + haengt * 40 + zuckt * 60.0)
				form(ci, PackedVector2Array([o + Vector2(-d * 24, 0), o + spitze, o + Vector2(d * 17, 22)]), farbe, 3.2)
				ci.draw_colored_polygon(PackedVector2Array([o + Vector2(-d * 10, 0), o + spitze * 0.68, o + Vector2(d * 9, 14)]), innen)
			"lang":
				var w := d * (0.5 + haengt) + sin(zeit * 2.0) * 0.05
				var q := grund
				grund = q * Transform2D(w, o + Vector2(-d * 6, 8))
				ci.draw_set_transform_matrix(grund)
				ovalflaeche(ci, Vector2(0, -46), Vector2(17, 52), farbe, 3.0)
				oval(ci, Vector2(0, -44), Vector2(8, 38), innen)
				grund = q
				ci.draw_set_transform_matrix(grund)
			"schlapp":
				ovalflaeche(ci, o + Vector2(d * 24, 34 + sin(zeit * 2.0 + d) * 2.0), Vector2(20, 46), farbe.darkened(0.1), 3.0)
			"fuehler":
				var ende := o + Vector2(d * 16 + sin(zeit * 2.4 + d) * 6.0, -54 + haengt * 34)
				linie(ci, [o + Vector2(-d * 10, 6), o + Vector2(d * 2, -26), ende], farbe.darkened(0.4), 6)
				stern(ci, ende, 17, Color("8a5a00"), sin(zeit * 2.0) * 0.3)
				stern(ci, ende, 13, Color("ffd21f"), sin(zeit * 2.0) * 0.3)


static func _zotteln(ci: CanvasItem, m: Vector2, r: Vector2, farbe: Color, wild: bool, zeit: float) -> void:
	var n := 26 if wild else 20
	for pass_nr in 2:
		for i in n:
			var w := i * TAU / n
			var laenge := 1.0 + (0.17 if wild else 0.1) + 0.05 * sin(i * 5.3 + zeit * 1.5)
			var p := m + Vector2(cos(w) * r.x, sin(w) * r.y) * laenge * 0.96
			if wild:
				var q := Vector2(cos(w), sin(w)).orthogonal() * (15.0 if pass_nr == 0 else 11.5)
				var innen := m + Vector2(cos(w) * r.x, sin(w) * r.y) * 0.8
				ci.draw_colored_polygon(PackedVector2Array([innen + q, p + Vector2(cos(w), sin(w)) * (13.0 if pass_nr == 0 else 8.0), innen - q]), farbe.darkened(0.52) if pass_nr == 0 else farbe.darkened(0.06))
			else:
				scheibe(ci, p, 19.0 if pass_nr == 0 else 16.0, farbe.darkened(0.52) if pass_nr == 0 else farbe.lightened(0.05))


static func _haare(ci: CanvasItem, wer: String, oben: Vector2, farbe: Color, zeit: float) -> void:
	var f := farbe.darkened(0.35)
	var w := sin(zeit * 2.2) * 3.0
	match wer:
		"baby":
			bogen(ci, oben + Vector2(8 + w, -8), Vector2(11, 13), PI, PI * 2.4, f, 6)
		"teenie":   # cooler Pony
			for i in 5:
				ci.draw_colored_polygon(PackedVector2Array([oben + Vector2(-34 + i * 12, 10), oben + Vector2(-44 + i * 20 + w, -34 + absf(i - 2) * 6), oben + Vector2(-14 + i * 12, 12)]), f)
			ci.draw_colored_polygon(PackedVector2Array([oben + Vector2(-40, 16), oben + Vector2(8, 2), oben + Vector2(36, 12), oben + Vector2(-6, 34), oben + Vector2(-46, 44)]), f)
		"zottel":
			for i in 7:
				ci.draw_colored_polygon(PackedVector2Array([oben + Vector2(-38 + i * 11, 14), oben + Vector2(-54 + i * 18 + w * (i % 3), -26 - (i * 13) % 17), oben + Vector2(-24 + i * 11, 14)]), f)


static func _gesicht(ci: CanvasItem, m: Vector2, r: Vector2, was: String, farbe: Color, zeit: float, blick: Vector2, wer: String) -> void:
	var weit := r.x * 0.4
	var g := 19.0 if wer == "baby" else 17.0
	var zu := fposmod(zeit, 3.7) < 0.13 or was == "schlaeft"
	for d: float in [-1.0, 1.0]:
		weich(ci, m + Vector2(d * weit * 1.55, 21), Vector2(21, 15), Color(0.5, 0.75, 0.3, 0.5) if was == "krank" else Color(1, 0.3, 0.42, 0.55))
		var a := m + Vector2(d * weit, 0)
		if was == "jubel" or was == "isst":   # lachende Augen
			bogen(ci, a + Vector2(0, 5), Vector2(g * 0.75, g * 0.85), PI * 1.05, PI * 1.95, DUNKEL, 6.5)
		elif zu:
			bogen(ci, a + Vector2(0, -3), Vector2(g * 0.78, g * 0.6), PI * 0.1, PI * 0.9, DUNKEL, 6)
		else:
			var gr := g * (1.22 if was == "staunt" else 1.0)
			oval(ci, a, Vector2(gr + 2.4, gr * 1.14 + 2.4), farbe.darkened(0.55))
			oval(ci, a, Vector2(gr, gr * 1.14), Color.WHITE)
			var p := a + blick.limit_length(1.0) * gr * 0.32
			oval(ci, p, Vector2(gr * 0.66, gr * 0.76), DUNKEL)
			scheibe(ci, p + Vector2(-gr * 0.22, -gr * 0.3), gr * 0.27, Color.WHITE)
			scheibe(ci, p + Vector2(gr * 0.2, gr * 0.26), gr * 0.13, Color(1, 1, 1, 0.85))
			if was in ["muede", "krank", "sauer"]:   # schweres Lid
				var lid := PackedVector2Array()
				var schraeg := -7.0 * d if was == "sauer" else 0.0
				for i in 17:   # der Teil vom Augenkreis, der über der (schrägen) Lidkante liegt
					var q := Vector2(cos(PI + i * PI / 16.0), sin(PI + i * PI / 16.0))
					if q.y * (gr * 1.14 + 2.5) < -4.0 + schraeg * q.x - 1.0:
						lid.append(a + q * Vector2(gr + 2.5, gr * 1.14 + 2.5))
				if lid.size() > 2:
					ci.draw_colored_polygon(lid, farbe.darkened(0.08))
					ci.draw_line(lid[0], lid[-1], farbe.darkened(0.55), 4, true)
		if was == "traurig":
			linie(ci, [a + Vector2(-d * 13, -g * 1.75), a + Vector2(d * 13, -g * 1.3)], DUNKEL, 5)
			if d > 0:
				var tr := fposmod(zeit * 0.6, 1.0)
				oval(ci, a + Vector2(9, 15 + tr * 30), Vector2(5, 7), Color(0.45, 0.8, 1, 1.0 - tr))
		if wer == "glanz" and not zu and was != "jubel":
			for i in 3:
				ci.draw_line(a + Vector2(d * (g - 1), -7 + i * 5), a + Vector2(d * (g + 9), -14 + i * 6), DUNKEL, 3.2, true)
	var mund := m + Vector2(0, 26)
	match was:
		"jubel", "staunt":
			var h := 15.0 if was == "jubel" else 11.0
			oval(ci, mund + Vector2(0, 3), Vector2(17 if was == "jubel" else 9, h), Color("5a1a3a"))
			oval(ci, mund + Vector2(0, 11), Vector2(10 if was == "jubel" else 5, 6), Color("ff7f96"))
		"isst":
			var auf := absf(sin(zeit * 14.0))
			oval(ci, mund, Vector2(13, 3 + auf * 9), Color("5a1a3a"))
		"traurig":
			bogen(ci, mund + Vector2(0, 11), Vector2(12, 9), PI * 1.12, PI * 1.88, DUNKEL, 5)
		"sauer":
			linie(ci, [mund + Vector2(-13, 5), mund + Vector2(0, 0), mund + Vector2(13, 5)], DUNKEL, 5.5)
		"krank":
			linie(ci, [mund + Vector2(-15, 2), mund + Vector2(-7, -3), mund + Vector2(1, 3), mund + Vector2(9, -2), mund + Vector2(16, 3)], DUNKEL, 4.5)
		"schlaeft":
			oval(ci, mund + Vector2(0, 2), Vector2(5.0 + sin(zeit * 1.4) * 1.5, 5.0 + sin(zeit * 1.4) * 2.0), Color("5a1a3a"))
		_:
			bogen(ci, mund - Vector2(0, 5), Vector2(14, 11), PI * 0.12, PI * 0.88, DUNKEL, 5)
	if wer == "zottel" and was in ["froh", "sauer", "muede"]:   # ein frecher Zahn
		ci.draw_colored_polygon(PackedVector2Array([mund + Vector2(5, 4), mund + Vector2(14, 1), mund + Vector2(11, 14)]), Color.WHITE)
	if was == "krank":   # Fieberthermometer
		linie(ci, [mund + Vector2(10, 2), mund + Vector2(44, -14)], Color("8a94a8"), 10)
		linie(ci, [mund + Vector2(10, 2), mund + Vector2(44, -14)], Color.WHITE, 7)
		linie(ci, [mund + Vector2(12, 1), mund + Vector2(34, -9)], Color("ff3a4f"), 3)


# ---------- Kleidung ----------

static func _kleid_kopf(ci: CanvasItem, was: String, o: Vector2, r: Vector2, zeit: float) -> void:
	match was:
		"schleife":
			var p := o + Vector2(r.x * 0.36, 10)
			for d: float in [-1.0, 1.0]:
				form(ci, PackedVector2Array([p, p + Vector2(d * 34, -20), p + Vector2(d * 38, 2), p + Vector2(d * 32, 20)]), Color("ff4f8a"), 3)
			ovalflaeche(ci, p, Vector2(9, 10), Color("ff7fae"), 2.5)
		"partyhut":
			form(ci, PackedVector2Array([o + Vector2(-34, 14), o + Vector2(4, -70), o + Vector2(36, 12), o + Vector2(0, 21)]), Color("3fd0e0"), 3)
			for i in 5:
				scheibe(ci, o + Vector2([-14, 12, -2, 20, 4][i], [4, 2, -16, 10, -38][i]), 5.5, [Color("ffd21f"), Color("ff4f8a"), Color.WHITE][i % 3])
			for i in 7:
				ci.draw_line(o + Vector2(4, -70), o + Vector2(4, -70) + Vector2.from_angle(i * TAU / 7.0 + sin(zeit * 3.0) * 0.2) * 16.0, Color("ffd21f"), 5, true)
		"wollmuetze":
			form(ci, PackedVector2Array([o + Vector2(-52, 20), o + Vector2(-48, -8), o + Vector2(-28, -32), o + Vector2(0, -40), o + Vector2(28, -32), o + Vector2(48, -8), o + Vector2(52, 20)]), Color("e8503a"), 3)
			for i in 5:
				ci.draw_line(o + Vector2(-30 + i * 15, -28 + absf(i - 2) * 6), o + Vector2(-36 + i * 18, 6), Color("ffb0a0"), 5, true)
			ci.draw_line(o + Vector2(-52, 15), o + Vector2(52, 15), Color("fff0e0"), 18, true)
			scheibe(ci, o + Vector2(0, -46), 17, Color("fff0e0"))
		"blumenkranz":
			for i in 7:
				var p := o + Vector2(-51 + i * 17, 17 - sin(i * PI / 6.0) * 20.0)
				ovalflaeche(ci, p + Vector2(8, 5), Vector2(9, 5), Color("5fc83f"), 1.5)
				for k in 5:
					scheibe(ci, p + Vector2.from_angle(k * TAU / 5.0 + i) * 7.0, 6.5, [Color("ff8fc0"), Color.WHITE, Color("ffd21f"), Color("a98bff")][i % 4])
				scheibe(ci, p, 4.5, Color("ff8a2a"))
		"piratenhut":
			form(ci, PackedVector2Array([o + Vector2(-74, 14), o + Vector2(-58, -16), o + Vector2(-26, -28), o + Vector2(0, -50), o + Vector2(26, -28), o + Vector2(58, -16), o + Vector2(74, 14), o + Vector2(0, 0)]), Color("2a2438"), 3, 0.3)
			ci.draw_polyline(PackedVector2Array([o + Vector2(-72, 12), o + Vector2(0, -1), o + Vector2(72, 12)]), Color("ffd21f"), 6, true)
			scheibe(ci, o + Vector2(0, -24), 11, Color.WHITE)
			for d: float in [-1.0, 1.0]:
				scheibe(ci, o + Vector2(d * 4, -25), 3, Color("2a2438"))
				ci.draw_line(o + Vector2(-d * 15, -14), o + Vector2(d * 15, -6), Color.WHITE, 4, true)
		"zauberhut":
			form(ci, PackedVector2Array([o + Vector2(-44, 10), o + Vector2(-12, -58), o + Vector2(26, -92 + sin(zeit * 2.0) * 4.0), o + Vector2(20, -52), o + Vector2(44, 10)]), Color("5a3fc8"), 3)
			ovalflaeche(ci, o + Vector2(0, 11), Vector2(68, 13), Color("5a3fc8"), 3)
			for i in 4:
				stern(ci, o + Vector2([-12, 14, 6, 16][i], [-8, -14, -36, -62][i]), 8 + 2 * sin(zeit * 3.0 + i), Color("ffd21f"))
		"krone":
			form(ci, PackedVector2Array([o + Vector2(-46, 16), o + Vector2(-54, -36), o + Vector2(-25, -12), o + Vector2(0, -50), o + Vector2(25, -12), o + Vector2(54, -36), o + Vector2(46, 16)]), Color("ffc92f"), 3, 0.22)
			for i in 3:
				scheibe(ci, o + Vector2(-27 + i * 27, 3), 7, [Color("ff4f5f"), Color("3fd0e0"), Color("5fc83f")][i])
			for i in 3:
				scheibe(ci, o + Vector2(-54 + i * 54, -36 - (14 if i == 1 else 0)), 7, Color("fff3b0"))
			stern(ci, o + Vector2(20, -20), 9.0 * maxf(sin(zeit * 2.5), 0.0), Color.WHITE, zeit)


static func _kleid_gesicht(ci: CanvasItem, was: String, m: Vector2, r: Vector2, wer: String) -> void:
	var weit := r.x * 0.4
	match was:
		"brille":
			for d: float in [-1.0, 1.0]:
				ci.draw_arc(m + Vector2(d * weit, 0), 25, 0, TAU, 32, Color("8a4a1a"), 6, true)
				ci.draw_line(m + Vector2(d * (weit + 25), -4), m + Vector2(d * r.x * 0.96, -9), Color("8a4a1a"), 6, true)
			ci.draw_line(m + Vector2(-weit + 25, -3), m + Vector2(weit - 25, -3), Color("8a4a1a"), 6, true)
		"sonnenbrille", "herzbrille":
			for d: float in [-1.0, 1.0]:
				ci.draw_line(m + Vector2(d * weit, -8), m + Vector2(d * r.x * 0.97, -10), Color("1a1626"), 7, true)
				if was == "herzbrille":
					herz(ci, m + Vector2(d * weit, 0), 30, Color("a01848"))
					herz(ci, m + Vector2(d * weit, 0), 25, Color("ff4f8a"))
				else:
					form(ci, PackedVector2Array([m + Vector2(d * weit - 27, -15), m + Vector2(d * weit + 27, -15), m + Vector2(d * weit + 21, 14), m + Vector2(d * weit, 21), m + Vector2(d * weit - 21, 14)]), Color("1f1a30"), 3, 0.5)
				ci.draw_line(m + Vector2(d * weit - 15, -8), m + Vector2(d * weit - 7, 7), Color(1, 1, 1, 0.55), 6, true)
			ci.draw_line(m + Vector2(-weit + 18, -10), m + Vector2(weit - 18, -10), Color("1a1626"), 7, true)
		"schnurrbart":
			for d: float in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([m + Vector2(0, 16), m + Vector2(d * 20, 13), m + Vector2(d * 42, 20), m + Vector2(d * 50, 8), m + Vector2(d * 44, 28), m + Vector2(d * 20, 29), m + Vector2(0, 22)]), Color("4a2a18"))
		"augenklappe":
			ci.draw_line(m + Vector2(-r.x * 0.93, -22), m + Vector2(r.x * 0.9, -10), Color("1a1626"), 6, true)
			ovalflaeche(ci, m + Vector2(weit, 0), Vector2(26, 26), Color("241f36"), 2)
			scheibe(ci, m + Vector2(weit - 7, -7), 5, Color(1, 1, 1, 0.25))


static func _kleid_hals(ci: CanvasItem, was: String, m: Vector2, r: Vector2, auge: float, zeit: float) -> void:
	var y := -auge + 47.0
	var b := r.x * sqrt(maxf(1.0 - pow(y / r.y, 2.0), 0.1))
	var mitte := m + Vector2(0, y)
	match was:
		"schal":
			for pass_nr in 2:
				bogen(ci, mitte - Vector2(0, 7), Vector2(b * 0.98, 17), 0.05, PI - 0.05, Color("7a1f2a") if pass_nr == 0 else Color("e8404f"), 27 - pass_nr * 6)
			form(ci, PackedVector2Array([mitte + Vector2(20, 4), mitte + Vector2(46, 2), mitte + Vector2(52 + sin(zeit * 2.0) * 4.0, 54), mitte + Vector2(26, 56)]), Color("e8404f"), 3)
			for i in 2:
				ci.draw_line(mitte + Vector2(24 + i * 1.5, 22 + i * 17), mitte + Vector2(48 + i * 1.5, 20 + i * 17), Color("ffe0d0"), 6, true)
		"fliege":
			for d: float in [-1.0, 1.0]:
				form(ci, PackedVector2Array([mitte + Vector2(0, 8), mitte + Vector2(d * 30, -8), mitte + Vector2(d * 30, 24)]), Color("3f6fe8"), 3)
			ovalflaeche(ci, mitte + Vector2(0, 8), Vector2(8, 9), Color("ffd21f"), 2)
		"perlenkette":
			for i in 11:
				var w := PI * (0.06 + i * 0.088)
				ovalflaeche(ci, mitte + Vector2(cos(w) * b * 0.94, sin(w) * 20 - 6), Vector2(9, 9), MALFARBEN[[2, 4, 5, 7, 10, 3, 9, 2, 4, 5, 7][i]], 1.6)
		"medaille":
			for d: float in [-1.0, 1.0]:
				ci.draw_line(mitte + Vector2(d * b * 0.7, 0), mitte + Vector2(0, 30), Color("e8404f"), 11, true)
			scheibe(ci, mitte + Vector2(0, 38), 21, Color("a06a00"))
			scheibe(ci, mitte + Vector2(0, 38), 18, Color("ffd21f"))
			stern(ci, mitte + Vector2(0, 38), 11, Color("fff6c8"))
		"superumhang":
			bogen(ci, mitte - Vector2(0, 7), Vector2(b * 0.97, 15), 0.05, PI - 0.05, Color("c01f3a"), 13)
			stern(ci, mitte + Vector2(0, 9), 15, Color("ffd21f"))


static func _umhang(ci: CanvasItem, m: Vector2, r: Vector2, zeit: float) -> void:
	var p := PackedVector2Array([m + Vector2(-r.x * 0.8, -20), m + Vector2(r.x * 0.8, -20)])
	for i in 9:
		var x := lerpf(r.x * 1.55, -r.x * 1.55, i / 8.0)
		p.append(m + Vector2(x + sin(zeit * 2.5 + i) * 6.0, r.y * 0.86 + sin(zeit * 3.0 + i * 1.4) * 8.0))
	form(ci, p, Color("e02a48"), 3, 0.28)


# =================================================================
#  EI, HAUFEN, ESSEN
# =================================================================

static func ei(ci: CanvasItem, o: Vector2, s: float, t: Dictionary) -> void:
	var farbe: Color = FARBEN[posmod(int(t.get("farbe", 0)), 10)]
	var warm: float = t.get("waerme", 0.0)
	var alt := grund
	grund = alt * Transform2D(t.get("neig", 0.0), Vector2(s, s), 0.0, o)
	ci.draw_set_transform_matrix(grund)
	weich(ci, Vector2(0, -3), Vector2(95, 20), Color(0.1, 0.05, 0.2, 0.4))
	ovalflaeche(ci, Vector2(0, -16), Vector2(104, 24), Color("8a5a2a"), 3)
	var p := []
	for i in 14:
		var w := i * TAU / 14.0
		p.append(Vector2(cos(w) * 74.0, sin(w) * (94.0 if sin(w) > 0 else 118.0)))
	flaeche(ci, Vector2(0, -98), 1.0, p, farbe.lerp(Color("fff8ea"), 0.55), 3.4, 0.18)
	var muster := fell(t.get("muster", ""))
	if muster != null:
		ci.draw_texture_rect(muster, Rect2(-68, -198, 136, 180), false)
	else:
		for e in [[-34, -130, 15], [22, -164, 11], [36, -98, 17], [-14, -72, 12], [-44, -82, 8], [8, -118, 8], [28, -48, 10]]:
			oval(ci, Vector2(e[0], e[1]), Vector2(e[2], e[2] * 1.1), farbe)
	weich(ci, Vector2(-26, -156), Vector2(30, 38), Color(1, 1, 1, 0.75))
	if warm > 35.0:   # es bekommt Risse
		var riss := [Vector2(-70, -104), Vector2(-48, -120), Vector2(-30, -98), Vector2(-8, -122), Vector2(14, -98), Vector2(36, -120), Vector2(54, -100), Vector2(72, -112)]
		var teil := []
		for i in clampi(int((warm - 35.0) / 65.0 * 8.0) + 1, 2, 8):
			teil.append(riss[i])
		linie(ci, teil, Color("6a4a3a"), 5)
	for i in 26:   # Nest aus Halmen
		var x := -98.0 + i * 7.6
		var y := -17.0 + sqrt(maxf(1.0 - pow(x / 104.0, 2.0), 0.0)) * 14.0
		ci.draw_line(Vector2(x - 13, y - 13 - (i * 7) % 11), Vector2(x + 15, y + 5 - (i * 5) % 9), [Color("d8a85a"), Color("b8843c"), Color("eac47a")][i % 3], 6, true)
	if warm > 75.0:   # und jemand guckt heraus
		for d: float in [-1.0, 1.0]:
			scheibe(ci, Vector2(d * 13, -106), 10, Color("2a2140"))
			scheibe(ci, Vector2(d * 13 - 3, -110), 3.5, Color.WHITE)
	grund = alt
	ci.draw_set_transform_matrix(grund)


static func haufen(ci: CanvasItem, o: Vector2, s: float, zeit: float) -> void:
	weich(ci, o, Vector2(40, 10) * s, Color(0.1, 0.05, 0.1, 0.4))
	for i in 4:
		ovalflaeche(ci, o + Vector2(sin(i * 2.0) * 3.0, -9 - i * 14) * s, Vector2(33 - i * 8, 13 - i * 1.5) * s, Color("8a5a2e").lightened(i * 0.05), 2.4 * s)
	for d: float in [-1.0, 1.0]:
		scheibe(ci, o + Vector2(d * 8, -22) * s, 5.5 * s, Color.WHITE)
		scheibe(ci, o + Vector2(d * 8, -21) * s, 2.8 * s, DUNKEL)
	for k in 3:   # es müffelt
		var x := (k - 1) * 22.0
		var p := []
		for i in 7:
			p.append(o + Vector2(x + sin(i * 1.1 + zeit * 4.0 + k) * 5.0, -58 - i * 6 - sin(zeit * 2.0 + k) * 4.0) * s)
		linie(ci, p, Color(0.6, 0.8, 0.25, 0.6), 4.0 * s)


const ESSEN_NAMEN := {"apfel": "Apfel", "moehre": "Möhre", "brokkoli": "Brokkoli", "nudeln": "Nudeln", "pizza": "Pizza", "fisch": "Fisch", "eis": "Eis", "keks": "Keks"}

static func essen(ci: CanvasItem, was: String, m: Vector2, s: float) -> void:
	match was:
		"apfel":
			for d: float in [-1.0, 1.0]:
				ovalflaeche(ci, m + Vector2(d * 11, 4) * s, Vector2(21, 25) * s, Color("e8353f"), 2.4 * s)
			ovalflaeche(ci, m + Vector2(0, 5) * s, Vector2(17, 23) * s, Color("e8353f"), 0.0)
			ci.draw_line(m + Vector2(0, -16) * s, m + Vector2(4, -32) * s, Color("6a3a1a"), 5 * s, true)
			ovalflaeche(ci, m + Vector2(15, -27) * s, Vector2(12, 6) * s, Color("5fc83f"), 2 * s)
			weich(ci, m + Vector2(-13, -6) * s, Vector2(9, 11) * s, Color(1, 1, 1, 0.8))
		"moehre":
			for i in 3:
				ci.draw_line(m + Vector2(17, -17) * s, m + Vector2(22 + i * 9, -39 + i * 9) * s, Color("4fb83a"), 7 * s, true)
			flaeche(ci, m, s, [Vector2(10, -24), Vector2(25, -9), Vector2(-4, 16), Vector2(-30, 32), Vector2(-15, 4)], Color("ff8a2a"), 2.6 * s)
			for i in 3:
				ci.draw_line(m + Vector2(4 - i * 10, -8 + i * 11) * s, m + Vector2(11 - i * 10, -2 + i * 11) * s, Color("c85a10"), 2.6 * s, true)
		"brokkoli":
			flaeche(ci, m, s, [Vector2(-9, 0), Vector2(9, 0), Vector2(11, 32), Vector2(-11, 32)], Color("a8d86a"), 2.6 * s)
			for e in [[-20, -4, 15], [20, -4, 15], [-11, -20, 16], [12, -20, 16], [0, -7, 17]]:
				ovalflaeche(ci, m + Vector2(e[0], e[1]) * s, Vector2(e[2], e[2]) * s, Color("2f9a3f"), 2.2 * s)
		"nudeln":
			for i in 5:
				ci.draw_arc(m + Vector2(-20 + i * 10, -4 - (i % 2) * 5) * s, 13 * s, 0, TAU, 20, Color("ffdc7a") if i % 2 else Color("f4c44a"), 5 * s, true)
			ovalflaeche(ci, m + Vector2(0, -14) * s, Vector2(16, 9) * s, Color("e8353f"), 1.6 * s)
			flaeche(ci, m, s, [Vector2(-38, 2), Vector2(38, 2), Vector2(24, 30), Vector2(-24, 30)], Color("3f8fe0"), 2.6 * s)
		"pizza":
			form(ci, PackedVector2Array([m + Vector2(-34, -20) * s, m + Vector2(34, -20) * s, m + Vector2(0, 38) * s]), Color("ffd04a"), 3 * s)
			ci.draw_line(m + Vector2(-34, -22) * s, m + Vector2(34, -22) * s, Color("7a4210"), 17 * s, true)
			ci.draw_line(m + Vector2(-34, -22) * s, m + Vector2(34, -22) * s, Color("d8954a"), 12 * s, true)
			for e in [[-13, -5], [13, -4], [0, 14]]:
				ovalflaeche(ci, m + Vector2(e[0], e[1]) * s, Vector2(8, 8) * s, Color("d8303a"), 1.5 * s)
		"fisch":
			form(ci, PackedVector2Array([m + Vector2(20, 0) * s, m + Vector2(42, -18) * s, m + Vector2(42, 18) * s]), Color("3f9fd8"), 2.6 * s)
			ovalflaeche(ci, m + Vector2(-5, 0) * s, Vector2(32, 19) * s, Color("5fb8f0"), 2.6 * s)
			scheibe(ci, m + Vector2(-21, -4) * s, 6 * s, Color.WHITE)
			scheibe(ci, m + Vector2(-22, -4) * s, 3 * s, DUNKEL)
			for i in 3:
				ci.draw_arc(m + Vector2(-6 + i * 10, 0) * s, 8 * s, -1.2, 1.2, 10, Color("2a6fa8"), 2.4 * s, true)
		"eis":
			form(ci, PackedVector2Array([m + Vector2(-18, 2) * s, m + Vector2(18, 2) * s, m + Vector2(0, 40) * s]), Color("e0a050"), 2.6 * s)
			for e in [[-12, -8, Color("ff9ac0")], [12, -8, Color("fff0c0")], [0, -24, Color("9a6a4a")]]:
				ovalflaeche(ci, m + Vector2(e[0], e[1]) * s, Vector2(16, 16) * s, e[2], 2.2 * s)
			ovalflaeche(ci, m + Vector2(2, -42) * s, Vector2(6, 6) * s, Color("e8353f"), 1.6 * s)
		"keks":
			ovalflaeche(ci, m, Vector2(32, 31) * s, Color("d89a50"), 2.8 * s)
			for e in [[-14, -10], [9, -16], [15, 5], [-5, 6], [-17, 13], [6, 19]]:
				scheibe(ci, m + Vector2(e[0], e[1]) * s, 5.5 * s, Color("5a3018"))


static func taler(ci: CanvasItem, m: Vector2, r: float) -> void:
	scheibe(ci, m, r, Color("a86a00"))
	scheibe(ci, m, r * 0.86, Color("ffd21f"))
	herz(ci, m + Vector2(0, r * 0.05), r * 0.5, Color("c88a00"))


# Eine Hand, die mit dem Zeigefinger auf h zeigt (für Hinweise)
static func zeigehand(c: CanvasItem, h: Vector2, s: float, a := 1.0) -> void:
	for w: Array in [[DUNKEL, 7.0], [Color("ffd8b0"), 0.0]]:   # erst der Umriss, dann die Haut
		var f := Color(w[0], a)
		c.draw_line(h, h + Vector2(8, 58) * s, f, (25.0 + w[1]) * s, true)
		scheibe(c, h, (25.0 + w[1]) / 2.0 * s, f)
		scheibe(c, h + Vector2(22, 78) * s, (35.0 + w[1] / 2.0) * s, f)
		for i in 3:
			scheibe(c, h + Vector2(26 + i * 15, 48 + i * 7) * s, (12.5 + w[1] / 2.0) * s, f)
