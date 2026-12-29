extends RefCounted
# Malt die Gäste am Tisch, das Essen und alles, was mehrere Szenen brauchen.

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


static func oval(ci: CanvasItem, m: Vector2, r: Vector2, farbe: Color) -> void:
	var p := PackedVector2Array()
	for i in 24:
		p.append(m + Vector2(cos(i * TAU / 24.0) * r.x, sin(i * TAU / 24.0) * r.y))
	ci.draw_colored_polygon(p, farbe)


static func r(ci: CanvasItem, x: float, y: float, b: float, h: float, farbe: Color) -> void:
	ci.draw_rect(Rect2(x, y, b, h), farbe)


# Ein Gast von der Hüfte aufwärts (o = Tischkante vor ihm).
# w: "zeit", "handy" (Sekunden, <0 = weg), "erlaubt", "isst", "traurig", "jubel", "blick" (-1 bis 1), "dunkel"
static func gast(ci: CanvasItem, o: Vector2, s: float, sorte: int, w := {}) -> void:
	sorte = posmod(sorte, 10)
	var zeit: float = w.get("zeit", 0.0)
	var handy: float = w.get("handy", -1.0)
	var isst: bool = w.get("isst", false)
	var blick: float = w.get("blick", 0.0)
	var haar: Color = HAARE[sorte]
	var haut: Color = HAUT[sorte]
	var hemd: Color = FARBEN[sorte]
	o.y -= (absf(sin(zeit * 9.0)) * 9.0 if w.get("jubel", false) else sin(zeit * 1.7) * 1.5) * s
	# Kopf: wer heimlich aufs Handy guckt, schaut nach unten
	var runter := clampf(handy * 3.0, 0.0, 1.0) if handy >= 0.0 else 0.0
	var kopf := o + Vector2(blick * 5.0, -72 + runter * 7.0) * s
	if sorte % 3 == 0:   # lange Haare fallen hinter die Schultern
		oval(ci, kopf + Vector2(0, 12) * s, Vector2(34, 40) * s, haar)
	# Körper
	oval(ci, o + Vector2(0, -8) * s, Vector2(36, 44) * s, hemd.darkened(0.4))
	oval(ci, o + Vector2(0, -8) * s, Vector2(33, 41) * s, hemd)
	oval(ci, o + Vector2(0, -42) * s, Vector2(12, 9) * s, haut.darkened(0.12))
	oval(ci, kopf, Vector2(28, 30) * s, haut.darkened(0.3))
	oval(ci, kopf, Vector2(25.5, 27.5) * s, haut)
	match sorte % 3:
		0:
			oval(ci, kopf + Vector2(0, -20) * s, Vector2(27, 13) * s, haar)
		1:
			for i in 6:
				ci.draw_circle(kopf + Vector2(-24 + i * 9.6, -19 - (8 if i in [1, 2, 3, 4] else 0)) * s, 11.0 * s, haar)
		2:
			oval(ci, kopf + Vector2(0, -19) * s, Vector2(27, 14) * s, haar)
			ci.draw_line(kopf + Vector2(-22, -14) * s, kopf + Vector2(20, -24) * s, haar.lightened(0.15), 5.0 * s)
	# Gesicht
	var g := kopf + Vector2(blick * 7.0, runter * 6.0) * s
	for d in [-1.0, 1.0]:
		var a := g + Vector2(d * 9.5, -1) * s
		if w.get("traurig", false):
			ci.draw_line(a + Vector2(-4, -1) * s, a + Vector2(4, 1) * s, DUNKEL, 3.0 * s)
		elif runter > 0.5:   # Lider halb zu
			ci.draw_arc(a, 4.5 * s, 0.1, PI - 0.1, 8, DUNKEL, 2.6 * s)
		else:
			oval(ci, a, Vector2(5.2, 6.2) * s, Color.WHITE)
			ci.draw_circle(a + Vector2(blick * 2.0, 0.5) * s, 3.0 * s, DUNKEL)
	var mund := g + Vector2(0, 13) * s
	if isst:
		oval(ci, mund, Vector2(6, 3.0 + 4.0 * absf(sin(zeit * 16.0))) * s, Color("7a2030"))
	elif w.get("traurig", false):
		ci.draw_arc(mund + Vector2(0, 5) * s, 7.0 * s, PI + 0.3, TAU - 0.3, 10, DUNKEL, 2.6 * s)
	elif handy >= 0.0:   # verdächtiges Grinsen
		ci.draw_arc(mund + Vector2(2, -4) * s, 7.0 * s, 0.1, PI * 0.75, 10, DUNKEL, 2.6 * s)
	else:
		ci.draw_arc(mund + Vector2(0, -4) * s, 7.0 * s, 0.4, PI - 0.4, 10, DUNKEL, 2.6 * s)
	# Das verräterische blaue Leuchten: je länger, desto heller. Bei Stromausfall sofort gut zu sehen
	if handy >= 0.0:
		var hell := clampf((handy - 0.4) / 5.0, 0.0, 0.62) * (0.75 + 0.25 * sin(zeit * 7.0)) + (0.3 if w.get("dunkel", false) else 0.0)
		if w.get("erlaubt", false):
			hell = 0.35
		oval(ci, kopf + Vector2(0, 14) * s, Vector2(23, 15) * s, Color(0.45, 0.8, 1.0, hell))
		oval(ci, o + Vector2(0, -26) * s, Vector2(27, 17) * s, Color(0.45, 0.8, 1.0, hell * 0.7))
	# Hände: Löffel oder unterm Tisch
	if isst:
		var hoch := absf(sin(zeit * 8.0))
		var hand := o + Vector2(24 - 12 * hoch, -14 - 34 * hoch) * s
		ci.draw_line(o + Vector2(32, -8) * s, hand, haut, 11.0 * s)
		ci.draw_line(hand, hand + Vector2(-12, -8) * s, Color("dfe6ee"), 4.0 * s)
	elif handy >= 0.0 and w.get("erlaubt", false):   # ganz offiziell
		handybild(ci, o + Vector2(0, -20) * s, s * 0.5)
	elif handy < 0.0:
		for d in [-1.0, 1.0]:
			oval(ci, o + Vector2(d * 27, -2) * s, Vector2(9, 7) * s, haut)


static func handybild(ci: CanvasItem, m: Vector2, s: float) -> void:
	ci.draw_rect(Rect2(m + Vector2(-20, -34) * s, Vector2(40, 68) * s), DUNKEL)
	ci.draw_rect(Rect2(m + Vector2(-16, -28) * s, Vector2(32, 54) * s), Color("8fdcff"))
	herz(ci, m + Vector2(0, -4) * s, 8.0 * s, Color("ff4f79"))


static func herz(ci: CanvasItem, o: Vector2, r: float, farbe: Color) -> void:
	for d in [-0.5, 0.5]:
		ci.draw_circle(o + Vector2(d * r, -r * 0.3), r * 0.58, farbe)
	ci.draw_colored_polygon(PackedVector2Array([o + Vector2(-r * 1.0, -r * 0.05), o + Vector2(r * 1.0, -r * 0.05), o + Vector2(0, r * 1.1)]), farbe)


# Oma mit Dutt und strengem Blick. phase: 0 isst, 1 hebt den Kopf, 2 guckt
static func oma(ci: CanvasItem, o: Vector2, s: float, phase: int, richtung: Vector2, zeit: float) -> void:
	oval(ci, o + Vector2(0, -8) * s, Vector2(46, 50) * s, Color("5a3a6a"))
	oval(ci, o + Vector2(0, -8) * s, Vector2(42, 46) * s, Color("8a5aa0"))
	for i in 5:
		ci.draw_circle(o + Vector2(-20 + i * 10, -40 + absf(i - 2) * -3.0) * s, 4.5 * s, Color("fff4e0"))
	var hebt := 0.0 if phase == 0 else 1.0
	var kopf := o + Vector2(0, -72 - 12 * hebt) * s
	ci.draw_circle(kopf + Vector2(0, -38) * s, 15 * s, Color("c9c4d0"))
	oval(ci, kopf + Vector2(0, -6) * s, Vector2(35, 34) * s, Color("dcd8e2"))
	oval(ci, kopf + Vector2(0, 3) * s, Vector2(28, 27) * s, Color("f3cfae"))
	var g := kopf + (richtung * 7.0 * hebt + Vector2(0, 4 if phase == 0 else 0)) * s
	for d in [-1.0, 1.0]:
		var a := g + Vector2(d * 11, 0) * s
		ci.draw_circle(a, 10 * s, Color(1, 1, 1, 0.95))
		ci.draw_arc(a, 10 * s, 0, TAU, 20, Color("7a4a2a"), 3 * s)
		if phase == 0:
			ci.draw_arc(a + Vector2(0, 1) * s, 5 * s, 0.1, PI - 0.1, 8, DUNKEL, 2.4 * s)
		else:
			ci.draw_circle(a + richtung * 5.0 * s, 4.0 * s, DUNKEL if phase == 1 else Color("d81f2f"))
			ci.draw_line(a + Vector2(-9, -11 if d > 0 else -16) * s, a + Vector2(9, -16 if d > 0 else -11) * s, Color("a9a4b0"), 4 * s)
	ci.draw_line(g + Vector2(-2, 0) * s, g + Vector2(2, 0) * s, Color("7a4a2a"), 3 * s)
	if phase == 2:
		oval(ci, g + Vector2(0, 17) * s, Vector2(6, 5) * s, Color("7a2030"))
	else:
		ci.draw_arc(g + Vector2(0, 12) * s, 7 * s, 0.4, PI - 0.4, 10, DUNKEL, 2.6 * s)
	if phase == 0:   # löffelt gemütlich
		var hoch := absf(sin(zeit * 2.5))
		ci.draw_line(o + Vector2(38, -8) * s, o + Vector2(24, -20 - 34 * hoch) * s, Color("f3cfae"), 11 * s)


# Teller mit dem, was noch drauf ist (rest: 1 = voll, 0 = leer)
static func teller(ci: CanvasItem, o: Vector2, s: float, gang: int, rest: float) -> void:
	var platt := Vector2(1.0, 0.42)
	oval(ci, o + Vector2(0, 5) * s, Vector2(64, 28) * s, Color(0, 0, 0, 0.16))
	oval(ci, o, Vector2(64, 28) * s, Color("e4e8f2"))
	oval(ci, o, Vector2(60, 25.5) * s, Color.WHITE)
	oval(ci, o + Vector2(0, 1) * s, Vector2(44, 18) * s, Color("dfe4ee"))
	if rest <= 0.01:
		return
	var r := sqrt(rest)
	match posmod(gang, 3):
		0:
			oval(ci, o + Vector2(0, 1) * s, Vector2(42, 17) * s * r, Color("e8862a"))
			for i in 7:
				var p := Vector2.from_angle(i * 2.4) * (8.0 + i * 4.0) * r * platt
				ci.draw_circle(o + p * s, 3.6 * s, [Color("4fae4a"), Color("ffd23f"), Color("d8503a")][i % 3])
		1:
			for i in int(16 * rest) + 2:
				var a := i * 2.4
				ci.draw_arc(o + (Vector2.from_angle(a) * (4.0 + i * 1.7) * platt + Vector2(0, -8 * rest)) * s, (9.0 + i % 4 * 3.0) * s, a, a + 3.6, 10, Color("f4d27a") if i % 2 else Color("e8bc58"), 3.6 * s)
			if rest > 0.3:
				oval(ci, o + Vector2(0, -16 * rest) * s, Vector2(20, 9) * s * r, Color("c8321f"))
		2:
			for i in 3:
				if rest > i * 0.33:
					ci.draw_circle(o + Vector2([-17, 17, 0][i], [-10, -10, -24][i]) * s, 17 * s * minf(0.5 + (rest - i * 0.33) * 1.5, 1.0), [Color("ff9fc0"), Color("8a5a3a"), Color("fff0c0")][i])
			if rest > 0.66:
				ci.draw_circle(o + Vector2(0, -44) * s, 6 * s, Color("d81f2f"))
