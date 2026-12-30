extends RefCounted
# Malt Schrift und kleine Bildchen für Anzeigen und Menüs (alles in 2D).

const DUNKEL := Color("1c1a3a")


# Text mit dickem Rand (gut lesbar auf buntem Grund)
static func text(ci: CanvasItem, ort: Vector2, t: String, groesse: int, farbe := Color.WHITE, breite := 0.0, rand := DUNKEL) -> void:
	var schrift := ThemeDB.fallback_font
	var links := ort - Vector2(breite / 2.0, 0)
	var wie := HORIZONTAL_ALIGNMENT_CENTER if breite > 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	var b := breite if breite > 0.0 else -1.0
	ci.draw_string_outline(schrift, links, t, wie, b, groesse, maxi(int(groesse * 0.26), 5), Color(rand, farbe.a))
	ci.draw_string(schrift, links, t, wie, b, groesse, farbe)


# Größte Schrift, mit der ein Text in die Breite passt
static func passend(t: String, groesse: int, breite: float) -> int:
	while groesse > 12 and ThemeDB.fallback_font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse).x > breite:
		groesse -= 1
	return groesse


static func _oval(ci: CanvasItem, m: Vector2, r: Vector2, farbe: Color) -> void:
	var p := PackedVector2Array()
	for i in 24:
		p.append(m + Vector2(cos(i * TAU / 24.0) * r.x, sin(i * TAU / 24.0) * r.y))
	ci.draw_colored_polygon(p, farbe)


# Kleines Rennauto von der Seite
static func auto(ci: CanvasItem, m: Vector2, s: float, farbe: Color) -> void:
	var p := PackedVector2Array()
	for e in [[-30, 6], [-31, -5], [-26, -8], [-24, -17], [-17, -17], [-15, -8], [-2, -9], [3, -15], [6, -9], [20, -5], [31, 1], [31, 6]]:
		p.append(m + Vector2(e[0], e[1]) * s)
	var rand := p.duplicate()
	rand.append(p[0])
	ci.draw_colored_polygon(p, farbe)
	ci.draw_polyline(rand, farbe.darkened(0.6), 2.4 * s, true)
	ci.draw_line(m + Vector2(-24, 0) * s, m + Vector2(22, 1) * s, Color.WHITE, 3.0 * s, true)
	ci.draw_circle(m + Vector2(-6, -14) * s, 6.4 * s, farbe.darkened(0.6))
	ci.draw_circle(m + Vector2(-6, -14) * s, 5.2 * s, farbe.lightened(0.15))
	ci.draw_line(m + Vector2(-5, -14) * s, m + Vector2(-0.6, -14) * s, DUNKEL, 3.4 * s, true)
	for x in [-19.0, 19.0]:
		ci.draw_circle(m + Vector2(x, 7) * s, 8.4 * s, DUNKEL)
		ci.draw_circle(m + Vector2(x, 7) * s, 4.0 * s, Color("dfe4f0"))


# Überraschungen: "turbo", "oel", "ball", "schutz"
static func ding(ci: CanvasItem, m: Vector2, s: float, was: String) -> void:
	match was:
		"turbo":   # Rakete
			var p := PackedVector2Array()
			for e in [[0, -22], [8, -9], [8, 9], [-8, 9], [-8, -9]]:
				p.append(m + Vector2(e[0], e[1]) * s)
			for d in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([m + Vector2(d * 8, 0) * s, m + Vector2(d * 16, 13) * s, m + Vector2(d * 8, 10) * s]), Color("ff4f3a"))
			ci.draw_colored_polygon(PackedVector2Array([m + Vector2(-6, 9) * s, m + Vector2(6, 9) * s, m + Vector2(0, 24) * s]), Color("ffb01f"))
			ci.draw_colored_polygon(p, Color.WHITE)
			ci.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -22) * s, m + Vector2(8, -9) * s, m + Vector2(-8, -9) * s]), Color("ff4f3a"))
			ci.draw_circle(m + Vector2(0, -2) * s, 4.2 * s, Color("3f9bff"))
		"oel":   # Ölkanne mit Fleck
			_oval(ci, m + Vector2(0, 15) * s, Vector2(20, 6) * s, Color("1c1626"))
			ci.draw_rect(Rect2(m + Vector2(-11, -12) * s, Vector2(20, 25) * s), Color("ffc21f"))
			ci.draw_rect(Rect2(m + Vector2(-11, -4) * s, Vector2(20, 9) * s), Color("1c1626"))
			ci.draw_line(m + Vector2(7, -10) * s, m + Vector2(17, -19) * s, Color("ffc21f"), 5.0 * s, true)
			ci.draw_circle(m + Vector2(17, -7) * s, 3.4 * s, Color("1c1626"))
		"ball":   # Wasserball
			ci.draw_circle(m, 18 * s, Color("1f7fd0"))
			ci.draw_circle(m, 15.5 * s, Color("5fc8ff"))
			ci.draw_circle(m + Vector2(-5, -6) * s, 4.6 * s, Color(1, 1, 1, 0.85))
			for i in 3:
				ci.draw_circle(m + Vector2(-17 + i * 17, 20 - (i % 2) * 5) * s, 3.2 * s, Color("5fc8ff"))
		"schutz":   # Schild
			var p := PackedVector2Array()
			for e in [[0, -21], [17, -14], [15, 6], [0, 21], [-15, 6], [-17, -14]]:
				p.append(m + Vector2(e[0], e[1]) * s)
			var rand := p.duplicate()
			rand.append(p[0])
			ci.draw_colored_polygon(p, Color("5fe0a0"))
			ci.draw_polyline(rand, Color.WHITE, 3.4 * s, true)
			ci.draw_line(m + Vector2(-7, 0) * s, m + Vector2(-1, 7) * s, Color.WHITE, 4.6 * s, true)
			ci.draw_line(m + Vector2(-1, 7) * s, m + Vector2(9, -8) * s, Color.WHITE, 4.6 * s, true)
		_:
			ci.draw_rect(Rect2(m - Vector2(17, 17) * s, Vector2(34, 34) * s), Color("ffe45c"))
			ci.draw_rect(Rect2(m - Vector2(14, 14) * s, Vector2(28, 28) * s), Color("a35cff"))
			text(ci, m + Vector2(0, 11) * s, "?", int(30 * s), Color.WHITE, 60 * s)


static func pokal(ci: CanvasItem, m: Vector2, s: float, gold := Color("ffc92f")) -> void:
	for d in [-1.0, 1.0]:
		ci.draw_arc(m + Vector2(d * 24, -14) * s, 13 * s, 0, TAU, 20, gold.darkened(0.25), 6 * s, true)
	var p := PackedVector2Array()
	for e in [[-28, -34], [28, -34], [22, 4], [8, 18], [-8, 18], [-22, 4]]:
		p.append(m + Vector2(e[0], e[1]) * s)
	ci.draw_colored_polygon(p, gold)
	ci.draw_line(m + Vector2(-18, -28) * s, m + Vector2(-14, 2) * s, Color(1, 1, 1, 0.75), 6 * s, true)
	ci.draw_rect(Rect2(m + Vector2(-5, 16) * s, Vector2(10, 16) * s), gold.darkened(0.2))
	ci.draw_rect(Rect2(m + Vector2(-20, 32) * s, Vector2(40, 10) * s), Color("8a5a2a") if gold.a > 0.9 else gold)


static func schloss(ci: CanvasItem, m: Vector2, s: float) -> void:   # noch zu
	ci.draw_arc(m + Vector2(0, -8) * s, 13 * s, PI, TAU, 20, Color.WHITE, 6 * s, true)
	ci.draw_rect(Rect2(m + Vector2(-19, -8) * s, Vector2(38, 30) * s), Color.WHITE)
	ci.draw_circle(m + Vector2(0, 5) * s, 5 * s, Color("3a3444"))
	ci.draw_rect(Rect2(m + Vector2(-2, 5) * s, Vector2(4, 11) * s), Color("3a3444"))
