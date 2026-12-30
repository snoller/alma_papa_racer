extends RefCounted
# Malwerkzeuge für die Dachkammer: weiche Flecken, runde Formen mit Licht und Schatten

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



