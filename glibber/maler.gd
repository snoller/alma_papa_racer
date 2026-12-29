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


# Text mit dickem Rand (gut lesbar auf buntem Grund)
static func text(ci: CanvasItem, ort: Vector2, t: String, groesse: int, farbe := Color.WHITE, breite := 0.0, rand := DUNKEL) -> void:
	var schrift := ThemeDB.fallback_font
	var links := ort - Vector2(breite / 2.0, 0)
	var wie := HORIZONTAL_ALIGNMENT_CENTER if breite > 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	var b := breite if breite > 0.0 else -1.0
	ci.draw_string_outline(schrift, links, t, wie, b, groesse, maxi(int(groesse * 0.28), 6), Color(rand, farbe.a))
	ci.draw_string(schrift, links, t, wie, b, groesse, farbe)


# w: "zeit", "stauch" (1 = normal, kleiner = platt, größer = lang), "neig" (schräg), "blick" (-1/1),
#    "gesicht" ("froh"/"autsch"/"platt"/"jubel"), "alpha"
static func glibber(ci: CanvasItem, fuss: Vector2, s: float, sorte: int, w := {}) -> void:
	var farbe: Color = FARBEN[posmod(sorte, 10)]
	var zeit: float = w.get("zeit", 0.0)
	var hoch: float = clampf(w.get("stauch", 1.0), 0.3, 1.7)
	var breit := 1.0 / sqrt(hoch)
	var neig: float = w.get("neig", 0.0)
	var blick: float = w.get("blick", 1.0)
	var a: float = w.get("alpha", 1.0)
	var gesicht: String = w.get("gesicht", "froh")
	var halb := 25.0 * s * breit
	var h := 44.0 * s * hoch

	# Körper: unten breit und gewellt wie eine Götterspeise aus der Form
	var form := PackedVector2Array()
	for i in 21:
		var t := i / 20.0
		var winkel := PI + PI * t
		var rx := halb * (1.0 + 0.05 * sin(zeit * 9.0 + t * 7.0))
		var px := cos(winkel)
		var py := maxf(-sin(winkel), 0.0)
		var hoehe := pow(py, 0.55)
		var x := signf(px) * pow(absf(px), 0.6) * rx * (1.08 - 0.2 * hoehe)
		form.append(fuss + Vector2(x + neig * hoehe * h * 0.5, -hoehe * h))
	for i in range(5, 0, -1):
		form.append(fuss + Vector2(halb * 1.08 * (i / 3.0 - 1.0), 3.0 * s * (i % 2)))
	var rand := form.duplicate()
	rand.append(form[0])
	ci.draw_colored_polygon(form, Color(farbe, 0.93 * a))
	# dunklerer Boden und heller Glanz machen ihn glibberig
	ci.draw_line(fuss + Vector2(-halb * 0.85, -5 * s), fuss + Vector2(halb * 0.85, -5 * s), Color(farbe.darkened(0.25), 0.7 * a), 7 * s)
	ci.draw_line(fuss + Vector2(-halb * 0.62 + neig * h * 0.2, -h * 0.45), fuss + Vector2(-halb * 0.5 + neig * h * 0.4, -h * 0.75), Color(1, 1, 1, 0.65 * a), 6 * s)
	ci.draw_polyline(rand, Color(farbe.darkened(0.55), a), 3.0 * s, true)

	# Gesicht
	var m := fuss + Vector2(blick * 6.0 * s * breit + neig * h * 0.3, -h * 0.55)
	for seite in [-1.0, 1.0]:
		var auge := m + Vector2(seite * 9.0 * s * breit, 0)
		if gesicht == "autsch" or gesicht == "platt":
			for d in [-1.0, 1.0]:
				ci.draw_line(auge + Vector2(-4, -4 * d) * s, auge + Vector2(4, 4 * d) * s, Color(DUNKEL, a), 2.5 * s)
		elif gesicht == "jubel":
			ci.draw_arc(auge + Vector2(0, 2) * s, 5 * s, PI, TAU, 8, Color(DUNKEL, a), 3 * s)
		else:
			var zu := fmod(zeit + sorte * 0.7, 3.4) < 0.12   # blinzeln
			if zu:
				ci.draw_line(auge + Vector2(-5, 0) * s, auge + Vector2(5, 0) * s, Color(DUNKEL, a), 3 * s)
			else:
				ci.draw_circle(auge, 6.5 * s, Color(1, 1, 1, a))
				ci.draw_circle(auge + Vector2(blick * 2.2, 0.5) * s, 3.4 * s, Color(DUNKEL, a))
	var mund := m + Vector2(blick * 1.5 * s, 9.0 * s * hoch)
	if gesicht == "jubel":
		ci.draw_circle(mund, 5.5 * s, Color(DUNKEL, a))
	elif gesicht == "froh":
		ci.draw_arc(mund + Vector2(0, -3) * s, 5 * s, 0.3, PI - 0.3, 8, Color(DUNKEL, a), 2.5 * s)
	else:
		ci.draw_arc(mund + Vector2(0, 4) * s, 5 * s, PI + 0.3, TAU - 0.3, 8, Color(DUNKEL, a), 2.5 * s)

	if hoch > 0.5:
		_deko(ci, fuss + Vector2(neig * h * 0.5, -h), s, posmod(sorte, 10), zeit, a)


# Jede Sorte hat etwas anderes auf dem Kopf, damit man sich auch bei zehn Leuten wiederfindet
static func _deko(ci: CanvasItem, o: Vector2, s: float, sorte: int, zeit: float, a: float) -> void:
	var w := sin(zeit * 6.0) * 2.0
	var d := Color(DUNKEL, a)
	match sorte:
		0:   # Kirsche mit Stiel
			ci.draw_arc(o + Vector2(9, -14) * s, 11 * s, PI, PI * 1.6, 8, Color(0.3, 0.55, 0.2, a), 3 * s)
			ci.draw_circle(o + Vector2(0, -6) * s, 9 * s, Color(0.8, 0.05, 0.15, a))
			ci.draw_circle(o + Vector2(-3, -9) * s, 2.5 * s, Color(1, 1, 1, 0.8 * a))
		1:   # Cocktail-Schirmchen
			ci.draw_line(o, o + Vector2(6 + w, -24) * s, Color(0.6, 0.4, 0.2, a), 2.5 * s)
			ci.draw_colored_polygon(PackedVector2Array([o + Vector2(-13 + w, -17) * s, o + Vector2(7 + w, -32) * s, o + Vector2(25 + w, -15) * s]), Color(0.2, 0.75, 0.9, a))
			ci.draw_line(o + Vector2(7 + w, -32) * s, o + Vector2(6 + w, -17) * s, Color(1, 1, 1, a), 3 * s)
		2:   # Blätter
			for r in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([o, o + Vector2(r * 7, -13) * s, o + Vector2(r * 20 + w, -13) * s, o + Vector2(r * 10, -3) * s]), Color(0.15, 0.5, 0.15, a))
		3:   # Propellermütze
			ci.draw_colored_polygon(PackedVector2Array([o + Vector2(-13, 2) * s, o + Vector2(-9, -8) * s, o + Vector2(9, -8) * s, o + Vector2(13, 2) * s]), Color(1, 0.25, 0.25, a))
			var p := cos(zeit * 14.0) * 17.0
			ci.draw_line(o + Vector2(0, -8) * s, o + Vector2(0, -14) * s, d, 3 * s)
			ci.draw_line(o + Vector2(-p, -15) * s, o + Vector2(p, -15) * s, Color(1, 0.85, 0.2, a), 5 * s)
		4:   # Krone
			ci.draw_colored_polygon(PackedVector2Array([o + Vector2(-13, 2) * s, o + Vector2(-15, -14) * s, o + Vector2(-6, -7) * s, o + Vector2(0, -18) * s, o + Vector2(6, -7) * s, o + Vector2(15, -14) * s, o + Vector2(13, 2) * s]), Color(1, 0.82, 0.2, a))
		5:   # Kerze
			ci.draw_rect(Rect2(o + Vector2(-4, -18) * s, Vector2(8, 19) * s), Color(1, 1, 1, a))
			ci.draw_circle(o + Vector2(w * 0.4, -24) * s, 5.5 * s, Color(1, 0.75, 0.15, a))
			ci.draw_circle(o + Vector2(0, -22) * s, 3 * s, Color(1, 1, 0.7, a))
		6:   # Sahnehaube
			for k in 3:
				ci.draw_circle(o + Vector2(w * 0.2 * k, 0 - k * 7) * s, (11 - k * 3) * s, Color(1, 1, 0.95, a))
		7:   # Schleife
			for r in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -5) * s, o + Vector2(r * 17, -15) * s, o + Vector2(r * 17, 4) * s]), Color(1, 0.3, 0.55, a))
			ci.draw_circle(o + Vector2(0, -5) * s, 5 * s, Color(0.8, 0.15, 0.4, a))
		8:   # Fühler
			for r in [-1.0, 1.0]:
				ci.draw_line(o + Vector2(r * 5, 2) * s, o + Vector2(r * 11 + w, -18) * s, d, 3 * s)
				ci.draw_circle(o + Vector2(r * 11 + w, -20) * s, 5 * s, Color(1, 0.9, 0.3, a))
		9:   # Zylinder
			ci.draw_rect(Rect2(o + Vector2(-16, -3) * s, Vector2(32, 5) * s), d)
			ci.draw_rect(Rect2(o + Vector2(-10, -22) * s, Vector2(20, 20) * s), d)
			ci.draw_rect(Rect2(o + Vector2(-10, -9) * s, Vector2(20, 5) * s), Color(1, 0.3, 0.4, a))


static func stern(ci: CanvasItem, m: Vector2, r: float, farbe := Color("ffe45c"), dreh := 0.0) -> void:
	if r < 1.0:
		return
	var p := PackedVector2Array()
	for i in 10:
		p.append(m + Vector2.from_angle(dreh - PI / 2.0 + i * PI / 5.0) * (r if i % 2 == 0 else r * 0.5))
	ci.draw_colored_polygon(p, farbe)


# Bildchen für die Überraschungen
static func ding(ci: CanvasItem, m: Vector2, s: float, was: String) -> void:
	match was:
		"chili":
			ci.draw_colored_polygon(PackedVector2Array([m + Vector2(-12, -10) * s, m + Vector2(4, -14) * s, m + Vector2(12, 0) * s, m + Vector2(10, 18) * s, m + Vector2(0, 6) * s]), Color("ff3b30"))
			ci.draw_line(m + Vector2(-5, -12) * s, m + Vector2(-10, -20) * s, Color("3da536"), 5 * s)
		"sahne":
			for k in 3:
				ci.draw_circle(m + Vector2(0, 8 - k * 9) * s, (15 - k * 4) * s, Color("fffbe8"))
			ci.draw_circle(m + Vector2(0, -16) * s, 4 * s, Color("ff3b60"))
		"riese":
			ci.draw_rect(Rect2(m + Vector2(-5, 0) * s, Vector2(10, 16) * s), Color("fff0d0"))
			ci.draw_circle(m + Vector2(0, -2) * s, 15 * s, Color("ff5a5a"))
			ci.draw_rect(Rect2(m + Vector2(-16, 0) * s, Vector2(32, 6) * s), Color("fff0d0"))
			for p in [Vector2(-7, -7), Vector2(5, -10), Vector2(9, -3)]:
				ci.draw_circle(m + p * s, 3 * s, Color.WHITE)
		"gummi":
			ci.draw_circle(m, 14 * s, Color("ff8fd6"))
			ci.draw_circle(m + Vector2(-5, -5) * s, 4 * s, Color(1, 1, 1, 0.8))
		"?":
			ci.draw_rect(Rect2(m - Vector2(20, 20) * s, Vector2(40, 40) * s), Color("a35cff"))
			ci.draw_rect(Rect2(m - Vector2(20, 20) * s, Vector2(40, 40) * s), Color.WHITE, false, 4 * s)
			text(ci, m + Vector2(0, 12) * s, "?", int(34 * s), Color("ffe45c"), 40 * s)


# Der gierige Riesenlöffel (m = Mitte der Löffelschale)
static func loeffel(c: CanvasItem, m: Vector2, s: float, zeit: float, boese: bool) -> void:
	c.draw_line(m + Vector2(-40, -200) * s, m + Vector2(-330, -1100) * s, Color("8f9bb5"), 74 * s)
	c.draw_line(m + Vector2(-50, -200) * s, m + Vector2(-340, -1100) * s, Color("dfe7f5"), 34 * s)
	oval(c, m, Vector2(163, 262) * s, Color("6f7b96"))
	oval(c, m, Vector2(153, 246) * s, Color("c7d1e4"))
	oval(c, m + Vector2(14, 18) * s, Vector2(124, 200) * s, Color("9aa6bf"))
	# Sein hungriges Gesicht
	for d in [-1.0, 1.0]:
		var auge := m + Vector2(38 + d * 46, -70) * s
		c.draw_circle(auge, 38 * s, DUNKEL)
		c.draw_circle(auge, 32 * s, Color.WHITE if not boese else Color("ffd0c0"))
		c.draw_circle(auge + Vector2(13, 6) * s, (14 if not boese else 10) * s, DUNKEL if not boese else Color("ff1f2f"))
		c.draw_line(auge + Vector2(-34, -44 if d > 0 else -58) * s, auge + Vector2(34, -58 if d > 0 else -26) * s, DUNKEL, 13 * s)
	var maul := m + Vector2(42, 62) * s
	var auf := 26.0 + 14.0 * absf(sin(zeit * 7.0)) + (34.0 if boese else 0.0)
	oval(c, maul, Vector2(74, 74 * auf / 70.0) * s, DUNKEL)
	oval(c, maul + Vector2(0, 18 * auf / 70.0) * s, Vector2(48, 48 * auf / 70.0) * s, Color("ff4f79"))
	for d in [-34.0, 10.0]:
		c.draw_colored_polygon(PackedVector2Array([maul + Vector2(d, -auf * 0.9) * s, maul + Vector2(d + 26, -auf * 0.9) * s, maul + Vector2(d + 13, -auf * 0.9 + 26) * s]), Color.WHITE)


static func oval(ci: CanvasItem, m: Vector2, r: Vector2, farbe: Color) -> void:
	var p := PackedVector2Array()
	for i in 32:
		p.append(m + Vector2(cos(i * TAU / 32.0) * r.x, sin(i * TAU / 32.0) * r.y))
	ci.draw_colored_polygon(p, farbe)
