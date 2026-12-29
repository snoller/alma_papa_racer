extends RefCounted
# Malt Leute, Mäuse, Möbel und alles, was mehrere Szenen brauchen.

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


static func oval(ci: CanvasItem, m: Vector2, r: Vector2, farbe: Color) -> void:
	var p := PackedVector2Array()
	for i in 24:
		p.append(m + Vector2(cos(i * TAU / 24.0) * r.x, sin(i * TAU / 24.0) * r.y))
	ci.draw_colored_polygon(p, farbe)


static func r(ci: CanvasItem, x: float, y: float, b: float, h: float, farbe: Color) -> void:
	ci.draw_rect(Rect2(x, y, b, h), farbe)


# w: "zeit", "blick", "laeuft", "arbeitet", "traegt", "hemd"
static func mensch(ci: CanvasItem, fuss: Vector2, s: float, sorte: int, w := {}) -> void:
	sorte = posmod(sorte, 10)
	var zeit: float = w.get("zeit", 0.0)
	var blick: float = w.get("blick", 1.0)
	var hemd: Color = w.get("hemd", FARBEN[sorte])
	var schwung := sin(zeit * 14.0) * 9.0 if w.get("laeuft", false) else 0.0
	var hopp := absf(schwung) * 0.25
	var o := fuss - Vector2(0, hopp * s)
	# Beine und Schuhe
	for d in [-1.0, 1.0]:
		var f := fuss + Vector2(d * 6.0 + schwung * d, -3.0) * s
		ci.draw_line(o + Vector2(d * 5.0, -24.0) * s, f, Color("3f4a78"), 9.0 * s)
		oval(ci, f + Vector2(blick * 3.0, 0) * s, Vector2(8, 4.5) * s, DUNKEL)
	# Körper
	oval(ci, o + Vector2(0, -36) * s, Vector2(14.5, 18) * s, hemd.darkened(0.35))
	oval(ci, o + Vector2(0, -36) * s, Vector2(12.5, 16) * s, hemd)
	# Kopf und Haare
	var kopf := o + Vector2(0, -63) * s
	var haar: Color = HAARE[sorte]
	if sorte % 3 == 0:   # lange Haare
		oval(ci, kopf + Vector2(-blick * 5.0, 5) * s, Vector2(15, 20) * s, haar)
	oval(ci, kopf, Vector2(14.5, 15) * s, HAUT[sorte].darkened(0.3))
	oval(ci, kopf, Vector2(13, 13.5) * s, HAUT[sorte])
	match sorte % 3:
		0:
			oval(ci, kopf + Vector2(0, -9) * s, Vector2(14, 7) * s, haar)
		1:   # Locken
			for i in 5:
				ci.draw_circle(kopf + Vector2(-12 + i * 6, -10 - (4 if i in [1, 2, 3] else 0)) * s, 6.5 * s, haar)
		2:   # Mütze
			oval(ci, kopf + Vector2(0, -8) * s, Vector2(14, 8) * s, hemd.darkened(0.2))
			r(ci, kopf.x + (0.0 if blick > 0 else -20.0) * s, kopf.y - 8.0 * s, 20.0 * s, 4.0 * s, hemd.darkened(0.45))
	for d in [-1.0, 1.0]:
		ci.draw_circle(kopf + Vector2(blick * 4.0 + d * 4.5, 0) * s, 2.2 * s, DUNKEL)
	ci.draw_arc(kopf + Vector2(blick * 4.0, 4) * s, 4.0 * s, 0.2, PI - 0.2, 8, DUNKEL, 1.8 * s)
	# Arme
	var arm := sin(zeit * 18.0) * 10.0 if w.get("arbeitet", false) else schwung * 0.6
	if w.get("traegt", false):
		for d in [-1.0, 1.0]:
			ci.draw_line(o + Vector2(d * 10.0, -44) * s, o + Vector2(blick * 20.0 + d * 4.0, -36) * s, HAUT[sorte], 6.0 * s)
		falle(ci, o + Vector2(blick * 26.0, -26) * s, s * 0.9, "lebend", true, zeit)
	else:
		for d in [-1.0, 1.0]:
			var hand := Vector2(d * 15.0 + arm * 0.5, -26.0 + arm * d * 0.4)
			if w.get("arbeitet", false):
				hand = Vector2(blick * 21.0, -34.0 + arm * d)
			ci.draw_line(o + Vector2(d * 10.0, -44) * s, o + hand * s, HAUT[sorte], 6.0 * s)


static func maus(ci: CanvasItem, fuss: Vector2, s: float, zeit: float, blick := 1.0, farbe := Color("8f8790"), rennt := true) -> void:
	var o := fuss - Vector2(0, (absf(sin(zeit * 20.0)) * 2.5 if rennt else 0.0) * s)
	var schwanz := PackedVector2Array()
	for i in 8:
		schwanz.append(o + Vector2(-blick * (11.0 + i * 3.0), -5.0 + sin(zeit * 9.0 + i * 0.8) * 3.0) * s)
	ci.draw_polyline(schwanz, Color("e09a9a"), 2.4 * s, true)
	oval(ci, o + Vector2(0, -8) * s, Vector2(14, 9) * s, DUNKEL)
	oval(ci, o + Vector2(0, -8) * s, Vector2(12.6, 7.6) * s, farbe)
	oval(ci, o + Vector2(blick * 11.0, -10) * s, Vector2(7, 6) * s, farbe)
	for d in [0.0, 5.0]:
		ci.draw_circle(o + Vector2(blick * (6.0 + d), -17) * s, 5.0 * s, farbe.darkened(0.2))
		ci.draw_circle(o + Vector2(blick * (6.0 + d), -17) * s, 3.0 * s, Color("f3b6b6"))
	ci.draw_circle(o + Vector2(blick * 13.0, -11.5) * s, 1.8 * s, Color.BLACK)
	ci.draw_circle(o + Vector2(blick * 18.0, -9) * s, 2.2 * s, Color("ff7f8f"))


static func falle(ci: CanvasItem, o: Vector2, s: float, art: String, voll: bool, zeit: float) -> void:
	if art == "lebend":   # Gitterkäfig mit Griff
		ci.draw_rect(Rect2(o + Vector2(-21, -26) * s, Vector2(42, 26) * s), Color(1, 1, 1, 0.25))
		if voll:
			maus(ci, o + Vector2(sin(zeit * 7.0) * 3.0, -1) * s, s * 0.95, zeit, 1.0 if sin(zeit * 2.0) > 0 else -1.0)
		else:
			ci.draw_colored_polygon(PackedVector2Array([o + Vector2(-8, -2) * s, o + Vector2(10, -2) * s, o + Vector2(10, -12) * s]), Color("ffd23f"))
		for i in 6:
			ci.draw_line(o + Vector2(-21 + i * 8.4, -26) * s, o + Vector2(-21 + i * 8.4, 0) * s, Color("5d6f86"), 2.2 * s)
		ci.draw_rect(Rect2(o + Vector2(-22, -27) * s, Vector2(44, 28) * s), Color("3f7fbf"), false, 3.4 * s)
		ci.draw_arc(o + Vector2(0, -27) * s, 8.0 * s, PI, TAU, 10, Color("3f7fbf"), 3.4 * s)
	else:   # die gute alte Schnappfalle
		r(ci, o.x - 23 * s, o.y - 6 * s, 46 * s, 6 * s, Color("c98c4a"))
		r(ci, o.x - 23 * s, o.y - 2 * s, 46 * s, 2 * s, Color("8a5a2a"))
		if voll:
			oval(ci, o + Vector2(2, -8) * s, Vector2(18, 4.5) * s, Color("8f8790"))
			oval(ci, o + Vector2(-6, -8) * s, Vector2(10, 3) * s, Color("b3202a"))
			for d in [-3.0, 3.0]:   # Augen wie im Comic: X X
				var a := o + Vector2(15 + d, -13) * s
				ci.draw_line(a + Vector2(-2, -2) * s, a + Vector2(2, 2) * s, DUNKEL, 1.6 * s)
				ci.draw_line(a + Vector2(2, -2) * s, a + Vector2(-2, 2) * s, DUNKEL, 1.6 * s)
			ci.draw_line(o + Vector2(0, -14) * s, o + Vector2(0, -4) * s, Color("d9dfe8"), 4.0 * s)
		else:
			ci.draw_colored_polygon(PackedVector2Array([o + Vector2(-2, -6) * s, o + Vector2(14, -6) * s, o + Vector2(14, -15) * s]), Color("ffd23f"))
			ci.draw_arc(o + Vector2(-8, -6) * s, 13.0 * s, PI, PI * 1.5, 10, Color("d9dfe8"), 3.4 * s)


static func koettel(ci: CanvasItem, o: Vector2, zeit: float) -> void:
	for p in [[-9, 0, 0.3], [-1, 3, -0.4], [8, -1, 0.9], [2, -6, 0.1], [-6, -7, -0.7]]:
		var m := o + Vector2(p[0], p[1])
		ci.draw_line(m - Vector2.from_angle(p[2]) * 4.0, m + Vector2.from_angle(p[2]) * 4.0, Color("fff2cf"), 9.0)
		ci.draw_line(m - Vector2.from_angle(p[2]) * 3.2, m + Vector2.from_angle(p[2]) * 3.2, Color("3b2310"), 6.0)
	for i in 3:   # es müffelt
		var y := fposmod(zeit * 14.0 + i * 8.0, 26.0)
		ci.draw_arc(o + Vector2(-9 + i * 9, -14 - y), 4.0, 0.0 if i % 2 else PI, PI if i % 2 else TAU, 6, Color(0.45, 0.6, 0.1, 0.9 - y / 30.0), 2.4)


static func matsch(ci: CanvasItem, o: Vector2) -> void:
	oval(ci, o + Vector2(0, -2), Vector2(24, 5.5), Color("8f1420"))
	oval(ci, o + Vector2(-3, -3), Vector2(17, 3.6), Color("c62536"))
	for p in [[-29, -4, 3.2], [27, -6, 2.6], [20, -13, 2.0], [-20, -12, 2.4]]:
		ci.draw_circle(o + Vector2(p[0], p[1]), p[2], Color("c62536"))
	oval(ci, o + Vector2(7, -5), Vector2(6, 3), Color("8f8790"))


static func loch(ci: CanvasItem, o: Vector2, zu: int, zeit: float) -> void:
	var form := PackedVector2Array([o + Vector2(-19, 0)])
	for i in 13:
		form.append(o + Vector2(-cos(i * PI / 12.0) * 19.0, -sin(i * PI / 12.0) * 28.0))
	ci.draw_colored_polygon(form, Color("241309"))
	ci.draw_polyline(form, Color("a87b4c"), 4.0)
	match zu:
		0:
			if fmod(zeit + o.x, 4.0) < 2.2:   # da guckt doch wer?
				for d in [-5.0, 5.0]:
					ci.draw_circle(o + Vector2(d, -12), 3.0, Color("fff36b"))
					ci.draw_circle(o + Vector2(d, -12), 1.3, Color.BLACK)
		1:
			oval(ci, o + Vector2(0, -12), Vector2(18, 14), Color("d85f7a"))
			for i in 4:
				ci.draw_circle(o + Vector2(-10 + i * 7, -16 + (i % 2) * 8), 2.6, Color.WHITE)
		2:
			for i in 2:
				r(ci, o.x - 25, o.y - 28 + i * 14, 50, 12, Color("c98c4a"))
				r(ci, o.x - 25, o.y - 19 + i * 14, 50, 3, Color("8a5a2a"))
				for d in [-20.0, 20.0]:
					ci.draw_circle(o + Vector2(d, -22 + i * 14), 2.0, Color("4a4a55"))


# ---------- Möbel: ein Zimmer malen (o = linke untere Ecke, 300 breit, 190 hoch) ----------

static func zimmer(ci: CanvasItem, nr: int, o: Vector2) -> void:
	var t: Color = TAPETEN[nr]
	r(ci, o.x, o.y - 190, 300, 190, t)
	for i in 10:   # Tapetenmuster
		if nr in [0, 7]:
			r(ci, o.x + i * 30, o.y - 190, 2, 190, t.darkened(0.12))
		elif nr in [3, 6]:
			r(ci, o.x, o.y - 190 + i * 19, 300, 1.5, t.lightened(0.45))
			r(ci, o.x + i * 30, o.y - 190, 1.5, 190, t.lightened(0.45))
		else:
			r(ci, o.x + i * 30, o.y - 190, 15, 190, t.lightened(0.16))
	r(ci, o.x, o.y - 14, 300, 14, t.darkened(0.28))   # Fußleiste
	var holz := Color("a86a3a")
	var dunkel := holz.darkened(0.35)
	match nr:
		0:   # Speicher: Truhe, Koffer, Weihnachtskiste
			r(ci, o.x + 45, o.y - 44, 74, 44, dunkel); r(ci, o.x + 48, o.y - 41, 68, 38, holz); r(ci, o.x + 45, o.y - 30, 74, 6, Color("e8c040"))
			r(ci, o.x + 143, o.y - 32, 66, 32, Color("4a7a5a")); r(ci, o.x + 166, o.y - 38, 20, 6, DUNKEL)
			r(ci, o.x + 228, o.y - 36, 66, 36, Color("c9a26a")); r(ci, o.x + 228, o.y - 36, 66, 5, Color("e8c890"))
			for i in 4: ci.draw_circle(o + Vector2(238 + i * 15, -41), 8, [Color("d8303a"), Color("e8c040"), Color("3a8a4a"), Color("3a6ad8")][i])
			ci.draw_arc(o + Vector2(150, -125), 26, 0, TAU, 20, Color("7a5a3a"), 6); r(ci, o.x + 126, o.y - 127, 48, 4, Color("7a5a3a")); r(ci, o.x + 148, o.y - 150, 4, 50, Color("7a5a3a"))
		1:   # Omas Zimmer
			r(ci, o.x + 14, o.y - 56, 62, 5, dunkel); r(ci, o.x + 20, o.y - 51, 5, 51, dunkel); r(ci, o.x + 64, o.y - 51, 5, 51, dunkel)
			r(ci, o.x + 34, o.y - 78, 22, 22, Color(0.75, 0.93, 1.0, 0.85)); r(ci, o.x + 38, o.y - 68, 14, 5, Color.WHITE); r(ci, o.x + 38, o.y - 62, 14, 4, Color("ff9fb0"))
			oval(ci, o + Vector2(215, -14), Vector2(26, 15), Color("b8793a"))
			for p in [[205, -27, Color("e8506a")], [222, -28, Color("5a8ad8")], [214, -33, Color("e8c040")]]: ci.draw_circle(o + Vector2(p[0], p[1]), 9, p[2])
			r(ci, o.x + 250, o.y - 78, 48, 78, Color("9a4a6a")); r(ci, o.x + 244, o.y - 42, 58, 24, Color("c46a8a")); r(ci, o.x + 240, o.y - 52, 10, 52, Color("9a4a6a"))
		2:   # Musikzimmer
			r(ci, o.x + 18, o.y - 50, 50, 50, Color("7a5aa0")); ci.draw_line(o + Vector2(20, -62), o + Vector2(58, -62), Color("e8c040"), 6)
			ci.draw_colored_polygon(PackedVector2Array([o + Vector2(52, -65), o + Vector2(76, -78), o + Vector2(76, -46), o + Vector2(52, -59)]), Color("e8c040"))
			r(ci, o.x + 105, o.y - 92, 106, 92, Color("2e2230")); r(ci, o.x + 100, o.y - 62, 116, 12, Color.WHITE)
			for i in 9: r(ci, o.x + 108 + i * 12, o.y - 62, 6, 7, Color.BLACK)
			r(ci, o.x + 230, o.y - 42, 56, 42, Color("d8404a")); oval(ci, o + Vector2(258, -42), Vector2(28, 8), Color("fff4e0")); oval(ci, o + Vector2(258, 0), Vector2(28, 5), Color("a02a34"))
		3:   # Bad
			r(ci, o.x + 24, o.y - 74, 52, 14, Color.WHITE); r(ci, o.x + 42, o.y - 60, 16, 60, Color("dfe9ee")); r(ci, o.x + 26, o.y - 150, 48, 44, Color("8fc4d8")); r(ci, o.x + 30, o.y - 146, 40, 36, Color("d8f2fa"))
			r(ci, o.x + 36, o.y - 92, 14, 18, Color("ff9f4f")); ci.draw_line(o + Vector2(44, -90), o + Vector2(52, -108), Color("4fae4a"), 4)
			r(ci, o.x + 100, o.y - 52, 108, 42, Color.WHITE); r(ci, o.x + 94, o.y - 56, 120, 8, Color("e8f2f6")); r(ci, o.x + 108, o.y - 10, 10, 10, Color("e8c040")); r(ci, o.x + 190, o.y - 10, 10, 10, Color("e8c040"))
			for i in 7: ci.draw_circle(o + Vector2(108 + i * 15, -58), 9, Color(1, 1, 1, 0.95))
			r(ci, o.x + 244, o.y - 42, 44, 42, Color.WHITE); r(ci, o.x + 240, o.y - 46, 52, 7, Color("d8a060")); r(ci, o.x + 272, o.y - 88, 24, 44, Color("f4fafc"))
		4:   # Kinderzimmer
			r(ci, o.x + 14, o.y - 64, 58, 64, Color("ef8fb8")); ci.draw_colored_polygon(PackedVector2Array([o + Vector2(8, -64), o + Vector2(43, -98), o + Vector2(78, -64)]), Color("d8404a"))
			for p in [[22, -56], [48, -56], [22, -28], [48, -28]]: r(ci, o.x + p[0], o.y + p[1], 16, 18, Color("fff6d0"))
			r(ci, o.x + 192, o.y - 28, 56, 28, Color("3f7fbf"))
			for i in 4: r(ci, o.x + 194 + i * 13, o.y - 40 + (i % 2) * 4, 12, 12, FARBEN[i])
			ci.draw_line(o + Vector2(275, -4), o + Vector2(275, -36), Color("e8b820"), 20); oval(ci, o + Vector2(282, -6), Vector2(17, 7), Color("e8b820"))
		5:   # Schlafzimmer
			r(ci, o.x + 16, o.y - 76, 10, 76, dunkel); r(ci, o.x + 20, o.y - 36, 130, 28, Color("5a78c0")); r(ci, o.x + 20, o.y - 10, 130, 10, dunkel); r(ci, o.x + 26, o.y - 52, 56, 18, Color.WHITE)
			oval(ci, o + Vector2(183, -6), Vector2(18, 7), Color("d85f7a")); oval(ci, o + Vector2(176, -9), Vector2(9, 6), Color("ffd0dc"))
			r(ci, o.x + 220, o.y - 96, 74, 96, holz)
			for i in 3: r(ci, o.x + 225, o.y - 91 + i * 31, 64, 26, holz.lightened(0.15)); ci.draw_circle(o + Vector2(257, -78 + i * 31), 3.5, DUNKEL)
			r(ci, o.x + 236, o.y - 64, 40, 9, Color.WHITE)
			for i in 3: ci.draw_circle(o + Vector2(244 + i * 12, -60), 3, Color("e8506a"))
		6:   # Küche
			r(ci, o.x + 14, o.y - 62, 150, 62, Color("e88a4a")); r(ci, o.x + 10, o.y - 66, 158, 8, Color("fff0d8"))
			for i in 3: r(ci, o.x + 20 + i * 48, o.y - 50, 42, 44, Color("f4a468")); ci.draw_circle(o + Vector2(56 + i * 48, -30), 3, DUNKEL)
			ci.draw_colored_polygon(PackedVector2Array([o + Vector2(36, -80), o + Vector2(76, -80), o + Vector2(66, -66), o + Vector2(46, -66)]), Color("3f7fbf")); oval(ci, o + Vector2(56, -80), Vector2(20, 5), Color("f2d8a0"))
			r(ci, o.x + 104, o.y - 72, 42, 7, Color("dfe9ee")); r(ci, o.x + 110, o.y - 82, 30, 11, Color("ffe45c"))
			r(ci, o.x + 214, o.y - 62, 80, 62, Color("d8dfe6")); r(ci, o.x + 222, o.y - 48, 64, 40, Color("3a4452")); r(ci, o.x + 238, o.y - 86, 42, 24, Color("d8404a")); r(ci, o.x + 246, o.y - 90, 26, 5, DUNKEL)
		7:   # Flur mit Haustür-Garderobe
			r(ci, o.x + 14, o.y - 130, 70, 8, holz)
			for i in 3: ci.draw_line(o + Vector2(26 + i * 22, -122), o + Vector2(26 + i * 22, -80), FARBEN[i * 3], 16)
			oval(ci, o + Vector2(40, -7), Vector2(17, 7), Color("e8503a")); r(ci, o.x + 25, o.y - 4, 32, 4, Color.WHITE)
			r(ci, o.x + 196, o.y - 60, 96, 60, holz); r(ci, o.x + 192, o.y - 64, 104, 6, dunkel); oval(ci, o + Vector2(222, -72), Vector2(20, 11), Color("2f8fd8")); r(ci, o.x + 204, o.y - 72, 36, 5, Color("bfe0f8"))
			r(ci, o.x + 258, o.y - 50, 40, 46, Color("4fae4a")); r(ci, o.x + 262, o.y - 32, 32, 16, Color("8fd88a"))
		8:   # Wohnzimmer
			r(ci, o.x + 20, o.y - 40, 46, 40, holz); ci.draw_colored_polygon(PackedVector2Array([o + Vector2(28, -40), o + Vector2(58, -40), o + Vector2(62, -68), o + Vector2(24, -68)]), Color("e8503a")); oval(ci, o + Vector2(43, -68), Vector2(18, 5), Color("f2c14f"))
			r(ci, o.x + 88, o.y - 78, 108, 60, Color("3f8f8a")); r(ci, o.x + 80, o.y - 50, 18, 50, Color("2f6f6a")); r(ci, o.x + 186, o.y - 50, 18, 50, Color("2f6f6a")); r(ci, o.x + 98, o.y - 40, 88, 26, Color("5fb8b0"))
			oval(ci, o + Vector2(142, -46), Vector2(20, 11), Color("f2c14f"))
			r(ci, o.x + 222, o.y - 44, 74, 44, dunkel); r(ci, o.x + 218, o.y - 126, 78, 56, Color("23262e")); r(ci, o.x + 223, o.y - 121, 68, 46, Color("5aa0d8")); r(ci, o.x + 246, o.y - 52, 30, 7, DUNKEL)


# ---------- Schmuck ----------

static func schmuck(ci: CanvasItem, platz: int, zustand: int, o: Vector2, zeit: float) -> void:
	var nr := int(platz / 3.0)
	var a: Color = FARBEN[(nr * 3 + 1) % 10]
	var b: Color = FARBEN[(nr * 3 + 4) % 10]
	match platz % 3:
		0:   # Bild an der Wand (o = Ecke des Zimmers unten links)
			var m := o + Vector2(225 if nr % 3 != 0 or nr == 0 else 150, -138)
			r(ci, m.x - 30, m.y - 24, 60, 48, Color("e8c040")); r(ci, m.x - 25, m.y - 19, 50, 38, Color("bfe6f8"))
			match nr % 3:
				0: ci.draw_circle(m + Vector2(12, -8), 7, Color("ffe45c")); ci.draw_colored_polygon(PackedVector2Array([m + Vector2(-25, 19), m + Vector2(-6, -8), m + Vector2(12, 19)]), a)
				1: 
					for i in 6: ci.draw_circle(m + Vector2.from_angle(i * TAU / 6.0) * 9.0, 6.5, a)
					ci.draw_circle(m, 6, Color("ffe45c"))
				2: ci.draw_circle(m + Vector2(0, 2), 13, a); ci.draw_circle(m + Vector2(-9, -10), 5, a); ci.draw_circle(m + Vector2(9, -10), 5, a); ci.draw_circle(m + Vector2(-4, 0), 2, DUNKEL); ci.draw_circle(m + Vector2(4, 0), 2, DUNKEL)
		1:   # Teppich
			oval(ci, o + Vector2(150, -2), Vector2(118, 7), a.darkened(0.3))
			oval(ci, o + Vector2(150, -3), Vector2(112, 5.5), a)
			oval(ci, o + Vector2(150, -3), Vector2(76, 3.6), b.lightened(0.4))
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
						ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-9, 0), p + Vector2(9, 0), p + Vector2(0, 18)]), f)
					else:
						ci.draw_circle(p + Vector2(0, 5), 9, Color(f.lightened(0.3), 0.35 + 0.2 * sin(zeit * 3.0 + i)))
						ci.draw_circle(p + Vector2(0, 5), 5, f.lightened(0.3))
	if zustand == 2:   # angeknabbert
		var m: Vector2 = o + [Vector2(225 if nr % 3 != 0 or nr == 0 else 150, -138), Vector2(150, -4), Vector2(150, -156)][platz % 3]
		for i in 3:
			ci.draw_circle(m + Vector2(14 + i * 9, 10 - i * 7), 7, TAPETEN[nr])
