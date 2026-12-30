extends RefCounted
# ROMYS NEUE WERKSTÄTTEN: der Laden an der Ecke, der Salon am Park und das Modehaus. Werden wie die Dachkammer einmal gemalt.

const Maler := preload("res://maler.gd")
const UI := preload("res://ui.gd")
const Raum := preload("res://dachkammer.gd")
const Maschinen := preload("res://maschinen.gd")


static var schild := true         # auf der Startseite steht der Name schon groß da, dann bleibt das Schild weg


static func _mitte(g: Vector2) -> Array:   # [Mitte vom Boden, Größe, hochkant?]
	var hoch := g.y > g.x
	return [Vector2(g.x / 2.0, g.y * (0.80 if not hoch else 0.60)), maxf(g.x / 1280.0, 0.62) if not hoch else 1.0, hoch]


# Arbeitstisch mit der Maschine, die Romy gerade hat
static func _tisch(c: CanvasItem, o: Vector2, s: float, maschine: int, platte: Color, bein: Color, tuch: Color) -> void:
	if maschine == 0:
		Raum._naehmaschine(c, o, s)
		return
	Maler.weich(c, o + Vector2(0, 4) * s, Vector2(200, 28) * s, Color(0, 0, 0, 0.4))
	for d: float in [-1.0, 1.0]:
		c.draw_line(o + Vector2(d * 128, 0) * s, o + Vector2(d * 112, -190) * s, bein, 10 * s, true)
	Raum.kasten(c, Rect2(o + Vector2(-158, -208) * s, Vector2(316, 20) * s), platte.lightened(0.12), platte.darkened(0.3))
	Maschinen.seite(c, o + Vector2(16, -208) * s, s, maschine)
	var k := o + Vector2(0, -208) * s
	c.draw_polygon(PackedVector2Array([k + Vector2(-156, -3) * s, k + Vector2(-84, -3) * s, k + Vector2(-78, 44) * s, k + Vector2(-90, 118) * s, k + Vector2(-116, 96) * s, k + Vector2(-146, 130) * s, k + Vector2(-164, 66) * s]),
		PackedColorArray([tuch, tuch.lightened(0.12), tuch.darkened(0.2), tuch.darkened(0.45), tuch, tuch.darkened(0.45), tuch.darkened(0.15)]))


static func _ballen(c: CanvasItem, o: Vector2, breit: float, hoch: float, reihen: int, s: float, holz: Color, hinten: Color) -> void:   # Regal voller Stoffe, o = unten links
	Raum.kasten(c, Rect2(o - Vector2(0, hoch), Vector2(breit, hoch)), hinten, hinten.darkened(0.35))
	var farben := ["10382f", "a3121f", "efe6d8", "2b4470", "b08428", "c21a66", "93a488", "141d42", "e4bfb4", "2a9a9c", "b4a2d2", "2c2a30"]
	for r in reihen:
		var y := o.y - hoch + (r + 1) * hoch / reihen
		var x := o.x + 8 * s
		var i := 0
		while x + 28 * s < o.x + breit:
			var h := (hoch / reihen) * (0.62 + 0.16 * fposmod(i * 0.37 + r * 0.23, 1.0))
			var f := Color(farben[(i * 5 + r * 7) % 12])
			Raum.vier(c, Vector2(x, y - h), Vector2(x + 27 * s, y - h), Vector2(x + 27 * s, y), Vector2(x, y), f.darkened(0.2), f.lightened(0.18), f.darkened(0.05), f.darkened(0.45))
			Maler.oval(c, Vector2(x + 13.5 * s, y - h), Vector2(13.5, 4.5) * s, f.lightened(0.15))
			x += 32 * s
			i += 1
		Raum.kasten(c, Rect2(o.x, y - 4 * s, breit, 10 * s), holz.lightened(0.1), holz.darkened(0.3))


static func _bueste(c: CanvasItem, b: Vector2, s: float, farbe: Color, fuss: Color) -> void:
	Maler.weich(c, b, Vector2(70, 14) * s, Color(0, 0, 0, 0.4))
	c.draw_line(b, b + Vector2(0, -190) * s, fuss, 8 * s, true)
	for d: float in [-1.0, 0.0, 1.0]:
		c.draw_line(b + Vector2(0, -26) * s, b + Vector2(d * 44, 0) * s, fuss, 7 * s, true)
	var form := []
	for e in [[0, -372], [14, -368], [17, -348], [50, -330], [54, -292], [44, -250], [38, -232], [50, -196], [52, -168], [0, -160], [-52, -168], [-50, -196], [-38, -232], [-44, -250], [-54, -292], [-50, -330], [-17, -348], [-14, -368]]:
		form.append(Vector2(e[0], e[1]))
	Maler.flaeche(c, b, s, form, farbe, 2.0, 0.30)
	Maler.scheibe(c, b + Vector2(0, -376) * s, 9 * s, fuss)


static func _vignette(c: CanvasItem, g: Vector2, stark: float) -> void:
	for d: float in [0.0, 1.0]:
		var x := g.x * d
		var i := x + (0.34 - d * 0.68) * g.x
		Raum.vier(c, Vector2(x, 0), Vector2(i, 0), Vector2(i, g.y), Vector2(x, g.y), Color(0, 0, 0, stark), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, stark * 1.2))


# =================================================================
#  DER LADEN AN DER ECKE: heller Vormittag, großes Schaufenster zur Straße
# =================================================================

static func laden(c: CanvasItem, g: Vector2, maschine: int) -> void:
	var w := _mitte(g)
	var m: Vector2 = w[0]
	var s: float = w[1]
	var hoch: bool = w[2]
	Raum.kasten(c, Rect2(0, 0, g.x, m.y), Color("8a9a88"), Color("a9b39c"))
	Raum.kasten(c, Rect2(0, m.y, g.x, g.y - m.y), Color("b08a5e"), Color("6e4e32"))
	for i in 17:   # Dielen
		var x := (i - 8) * 130.0 * s
		c.draw_line(m + Vector2(x * 0.7, 0), Vector2(m.x + x * 2.3, g.y + 60), Color(0.30, 0.18, 0.09, 0.5), 3.0, true)
	# Täfelung
	Raum.kasten(c, Rect2(0, m.y - 150 * s, g.x, 150 * s), Color("ece6d6"), Color("cfc6b0"))
	c.draw_rect(Rect2(0, m.y - 158 * s, g.x, 9 * s), Color("f7f2e4"))
	for i in int(g.x / (92 * s)) + 1:
		var r := Rect2(i * 92 * s + 12 * s, m.y - 132 * s, 68 * s, 108 * s)
		c.draw_rect(r, Color(0.55, 0.50, 0.40, 0.35), false, 2.0)
		c.draw_rect(r.grow(-3 * s), Color(1, 1, 1, 0.35), false, 1.5)
	c.draw_rect(Rect2(0, m.y - 12 * s, g.x, 12 * s), Color("b8ad96"))
	# Schaufenster
	var f := Rect2(m + Vector2(-300, -560) * s, Vector2(600, 420) * s) if not hoch else Rect2(m + Vector2(-270, -610), Vector2(540, 460))
	Maler.weich(c, f.get_center(), f.size * 0.95, Color(1.0, 0.95, 0.80, 0.55))
	c.draw_rect(f.grow(20 * s), Color("4a2c22"))
	c.draw_rect(f.grow(13 * s), Color("6e4434"), false, 3.0)
	Raum.kasten(c, f, Color("a8d2ea"), Color("f6ead0"))
	for i in 3:   # Wolken
		Maler.weich(c, f.position + Vector2(0.2 + i * 0.32, 0.16 + (i % 2) * 0.09) * f.size, Vector2(90, 26) * s, Color(1, 1, 1, 0.8))
	# Häuser gegenüber
	var hx := f.position.x
	var i := 0
	while hx < f.end.x - 4:
		var b := (92.0 + (i * 37) % 36) * s
		var x2 := minf(hx + b, f.end.x)
		var h := (188.0 + (i * 71) % 66) * s
		var y := f.end.y - 54 * s - h
		var fa := Color(["e9b7a2", "f0dba6", "a9c3b6", "d8a9b4", "b9c6dd", "e8caa0"][i % 6])
		Raum.kasten(c, Rect2(hx, y, x2 - hx, h), fa.lightened(0.08), fa.darkened(0.06))
		c.draw_colored_polygon(PackedVector2Array([Vector2(hx, y + 1), Vector2(lerpf(hx, x2, 0.16), y - 34 * s), Vector2(lerpf(hx, x2, 0.84), y - 34 * s), Vector2(x2, y + 1)]), Color("8a5a50") if i % 2 == 0 else Color("5f6478"))
		for r in 3:
			for k in 2:
				var q := Rect2(Vector2(hx + (16 + k * 38) * s, y + (18 + r * 52) * s), Vector2(20, 32) * s)
				if q.end.x < x2 - 4 and q.end.y < f.end.y - 60 * s:
					c.draw_rect(q.grow(3 * s), Color(1, 1, 1, 0.75))
					c.draw_rect(q, Color("6f8aa0"))
					c.draw_rect(Rect2(q.position, Vector2(q.size.x, q.size.y * 0.4)), Color("a9c4d4"))
		hx = x2
		i += 1
	Raum.kasten(c, Rect2(f.position.x, f.end.y - 54 * s, f.size.x, 54 * s), Color("cbbfae"), Color("a89c8c"))
	for k in 2:   # Bäume auf der Straße
		var b := Vector2(f.position.x + f.size.x * (0.16 + k * 0.70), f.end.y - 30 * s)
		c.draw_line(b, b + Vector2(0, -90) * s, Color("5e4430"), 8 * s, true)
		for e in [[0, -128, 44], [-28, -104, 32], [28, -106, 33], [0, -98, 34]]:
			Maler.scheibe(c, b + Vector2(e[0], e[1]) * s, e[2] * s, Color("5d8a50").lightened(0.06 * (e[2] % 4)))
	# Schriftzug auf der Scheibe und Markise
	if schild:
		UI.text(c, f.position + Vector2(f.size.x / 2.0, f.size.y * 0.40), Spiel.haus(), int(96 * s), Color(1, 0.98, 0.92, 0.88), f.size.x - 60 * s, UI.kursiv)
	if schild:
		UI.text(c, f.position + Vector2(f.size.x / 2.0, f.size.y * 0.40 + 34 * s), "MODE NACH MASS", int(19 * s), Color(1, 0.98, 0.92, 0.85), f.size.x, UI.gesperrt(6))
	var n := 12
	for k in n:
		var x := f.position.x - 14 * s + k * (f.size.x + 28 * s) / n
		var b := (f.size.x + 28 * s) / n
		var fa := UI.ROT if k % 2 == 0 else Color("f7f2e9")
		Raum.vier(c, Vector2(x, f.position.y - 8 * s), Vector2(x + b, f.position.y - 8 * s), Vector2(x + b, f.position.y + 52 * s), Vector2(x, f.position.y + 52 * s), fa.darkened(0.25), fa.darkened(0.25), fa, fa)
		Maler.scheibe(c, Vector2(x + b / 2.0, f.position.y + 52 * s), b / 2.0, fa)
	for k: float in [-1.0, 1.0]:
		c.draw_line(Vector2(m.x + k * f.size.x / 6.0, f.position.y), Vector2(m.x + k * f.size.x / 6.0, f.end.y), Color("4a2c22"), 7 * s)
	c.draw_colored_polygon(PackedVector2Array([f.position + f.size * Vector2(0.06, 0.2), f.position + f.size * Vector2(0.16, 0.2), f.position + f.size * Vector2(0.02, 1.0), f.position + f.size * Vector2(0.0, 1.0), f.position + f.size * Vector2(0.0, 0.5)]), Color(1, 1, 1, 0.16))
	Raum.kasten(c, Rect2(f.position + Vector2(-30 * s, f.size.y + 12 * s), Vector2(f.size.x + 60 * s, 18 * s)), Color("f4eedd"), Color("bfb49c"))
	# Lichtbahn auf dem Boden
	Raum.vier(c, Vector2(m.x - 240 * s, m.y), Vector2(m.x + 240 * s, m.y), Vector2(m.x + 420 * s, g.y), Vector2(m.x - 120 * s, g.y), Color(1, 0.95, 0.75, 0.30), Color(1, 0.95, 0.75, 0.30), Color(1, 0.95, 0.75, 0.02), Color(1, 0.95, 0.75, 0.02))
	# Einrichtung
	_tisch(c, m + Vector2(-440, 14) * s if not hoch else Vector2(116, m.y + 10), s, maschine, Color("c89a66"), Color("8a6440"), Color("c21a66"))
	_ballen(c, m + Vector2(388, 6) * s if not hoch else Vector2(g.x - 130, m.y + 6), 262 * s, 400 * s, 4, s, Color("b98a58"), Color("7a5a3e"))
	_bueste(c, m + Vector2(330, 22) * s if not hoch else Vector2(g.x - 180, m.y + 26), s, Color("e6d5b4"), Color("8a6440"))
	for k in 2:   # Messinglampen
		var l := Vector2(m.x + (k * 2 - 1) * 400 * s, 118 * s) if not hoch else Vector2(110 + k * 500, 116)
		c.draw_line(Vector2(l.x, 0), l, Color("5a4a34"), 3 * s)
		Maler.weich(c, l + Vector2(0, 30) * s, Vector2(170, 150) * s, Color(1, 0.86, 0.55, 0.5))
		c.draw_colored_polygon(PackedVector2Array([l + Vector2(-9, -8) * s, l + Vector2(9, -8) * s, l + Vector2(46, 30) * s, l + Vector2(-46, 30) * s]), Color("c49a44"))
		Maler.oval(c, l + Vector2(0, 30) * s, Vector2(45, 8) * s, Color("fff1c4"))
	Maler.oval(c, m + Vector2(0, 78) * s, Vector2(300, 52) * s, Color("5f7f74"))
	Maler.oval(c, m + Vector2(0, 76) * s, Vector2(278, 45) * s, Color("7d9d90"))
	Maler.oval(c, m + Vector2(0, 76) * s, Vector2(232, 36) * s, Color("f0e4cc"))
	Maler.oval(c, m + Vector2(0, 76) * s, Vector2(218, 33) * s, Color("7d9d90"))
	_vignette(c, g, 0.26)


# =================================================================
#  DER SALON AM PARK: Abendsonne, Spiegel, Marmor
# =================================================================

static func salon(c: CanvasItem, g: Vector2, maschine: int) -> void:
	var w := _mitte(g)
	var m: Vector2 = w[0]
	var s: float = w[1]
	var hoch: bool = w[2]
	Raum.kasten(c, Rect2(0, 0, g.x, m.y), Color("cdb9b0"), Color("efe0d4"))
	# Marmorboden im Schachbrett, läuft nach hinten zusammen
	Raum.kasten(c, Rect2(0, m.y, g.x, g.y - m.y), Color("e9dfd6"), Color("cbbab0"))
	var tief := g.y - m.y + 10
	for z in 6:
		var y0 := m.y + tief * pow(z / 6.0, 1.7)
		var y1 := m.y + tief * pow((z + 1) / 6.0, 1.7)
		for k in range(-12, 12):
			if posmod(k + z, 2) == 0:
				var a := lerpf(0.72, 2.4, (y0 - m.y) / tief) * 110.0 * s
				var b := lerpf(0.72, 2.4, (y1 - m.y) / tief) * 110.0 * s
				c.draw_colored_polygon(PackedVector2Array([Vector2(m.x + k * a, y0), Vector2(m.x + (k + 1) * a, y0), Vector2(m.x + (k + 1) * b, y1), Vector2(m.x + k * b, y1)]), Color(0.36, 0.24, 0.26, 0.55))
	# Stuckleiste und Felder
	c.draw_rect(Rect2(0, 0, g.x, 34 * s), Color("f8efe6"))
	c.draw_rect(Rect2(0, 34 * s, g.x, 5 * s), Color("c9a45a"))
	c.draw_rect(Rect2(0, m.y - 26 * s, g.x, 26 * s), Color("f8efe6"))
	c.draw_rect(Rect2(0, m.y - 30 * s, g.x, 4 * s), Color("c9a45a"))
	# Drei hohe Bogenfenster
	for k in ([-1, 0, 1] if not hoch else [-1, 0, 1]):
		var b := 164.0 * s if not hoch else 156.0
		var h := 430.0 * s if not hoch else 520.0
		var o := Vector2(m.x + k * (228.0 * s if not hoch else 214.0), m.y - 44 * s)
		var p := PackedVector2Array([o + Vector2(-b / 2.0, 0), o + Vector2(-b / 2.0, -h + b / 2.0)])
		for i in 13:
			p.append(o + Vector2(0, -h + b / 2.0) + Vector2.from_angle(PI + PI * i / 12.0) * b / 2.0)
		p.append(o + Vector2(b / 2.0, 0))
		var gross := PackedVector2Array()
		for q in p:
			gross.append(o + Vector2(0, -h * 0.5) + (q - o - Vector2(0, -h * 0.5)) * Vector2(1.20, 1.07))
		c.draw_colored_polygon(gross, Color("fbf4ec"))
		c.draw_polyline(gross, Color("c9a45a"), 3.0 * s, true)
		var farben := PackedColorArray()
		for q in p:
			var t := clampf((o.y - q.y) / h, 0.0, 1.0)
			farben.append(Color("ffcf8f").lerp(Color("e58f7a"), clampf(t * 2.0, 0.0, 1.0)).lerp(Color("7a6aa0"), clampf(t * 2.0 - 1.0, 0.0, 1.0)))
		c.draw_polygon(p, farben)
		if k == 0:
			Maler.weich(c, o + Vector2(20, -h * 0.34), Vector2(120, 120) * s, Color(1, 0.93, 0.68, 0.9))
			Maler.scheibe(c, o + Vector2(20, -h * 0.34), 24 * s, Color("fff4cc"))
		# Park: Baumkronen
		for i in 7:
			var q := o + Vector2(lerpf(-b * 0.5, b * 0.5, i / 6.0), -h * 0.10 - (i * 53 + k * 31) % 34 * s)
			var r := minf(30.0 * s, b / 2.0 - absf(q.x - o.x) + 8.0 * s)
			if r > 6.0:
				Maler.scheibe(c, q, r, Color("6a4a58").lightened(0.05 * (i % 3)))
		c.draw_colored_polygon(PackedVector2Array([o + Vector2(-b / 2.0, 0), o + Vector2(-b / 2.0, -h * 0.12), o + Vector2(b / 2.0, -h * 0.12), o + Vector2(b / 2.0, 0)]), Color("5a3e4c"))
		c.draw_line(o + Vector2(0, 0), o + Vector2(0, -h), Color("fbf4ec"), 6 * s)
		for i in 4:
			c.draw_line(o + Vector2(-b / 2.0, -h * 0.2 * (i + 1) + 20 * s), o + Vector2(b / 2.0, -h * 0.2 * (i + 1) + 20 * s), Color("fbf4ec"), 5 * s)
		Raum.vier(c, o + Vector2(-b / 2.0, 44 * s), o + Vector2(b / 2.0, 44 * s), o + Vector2(b * 1.0 + k * 60, g.y - o.y), o + Vector2(-b * 0.6 + k * 60, g.y - o.y), Color(1, 0.78, 0.5, 0.42), Color(1, 0.78, 0.5, 0.42), Color(1, 0.78, 0.5, 0.0), Color(1, 0.78, 0.5, 0.0))
	# Vorhänge
	for d: float in [-1.0, 1.0]:
		var x := m.x + d * (352.0 * s if not hoch else 332.0)
		for i in 5:
			var a := x + d * i * 15 * s
			Raum.vier(c, Vector2(a, 44 * s if not hoch else m.y - 640), Vector2(a + d * 15 * s, 44 * s if not hoch else m.y - 640), Vector2(a + d * 19 * s, m.y - 8 * s), Vector2(a + d * 2 * s, m.y - 8 * s), UI.ROT.lerp(Color("7a4a58"), 0.35), UI.ROT.lerp(Color("e0a0a8"), 0.38), UI.ROT.lerp(Color("7a4a58"), 0.35), UI.ROT.darkened(0.5))
	# Kronleuchter
	var l := Vector2(m.x, 104 * s) if not hoch else Vector2(m.x, m.y - 640)
	c.draw_line(Vector2(l.x, 0), l, Color("a8843c"), 4 * s)
	Maler.weich(c, l + Vector2(0, 20) * s, Vector2(330, 210) * s, Color(1, 0.88, 0.6, 0.62))
	for ring in 2:
		var r := Vector2(120 - ring * 52, 20 - ring * 8) * s
		var y := (26 - ring * 34) * s
		for i in 14:
			var q := l + Vector2(cos(i * TAU / 14.0) * r.x, sin(i * TAU / 14.0) * r.y + y)
			c.draw_line(q, q + Vector2(0, 20) * s, Color(1, 1, 1, 0.75), 2.5 * s, true)
			Maler.scheibe(c, q + Vector2(0, 23) * s, 4 * s, Color("fff6dc"))
			if i % 2 == 0:
				Maler.scheibe(c, q + Vector2(0, -12) * s, 5.5 * s, Color("fff1b8"))
		Maler.bogen(c, l + Vector2(0, y), r, 0.0, TAU, Color("c9a45a"), 4 * s)
	# Einrichtung
	_tisch(c, m + Vector2(-470, 14) * s if not hoch else Vector2(108, m.y + 12), s, maschine, Color("f2ebe4"), Color("c9a45a"), Color("2a9a9c"))
	_ballen(c, m + Vector2(430, 6) * s if not hoch else Vector2(g.x - 118, m.y + 6), 250 * s, 390 * s, 4, s, Color("f2e6d8"), Color("b99a8a"))
	_bueste(c, m + Vector2(378, 24) * s if not hoch else Vector2(g.x - 166, m.y + 28), s, Color("f4e8dc"), Color("c9a45a"))
	# Teppich in Rosé
	Maler.oval(c, m + Vector2(0, 80) * s, Vector2(330, 56) * s, Color("c9a45a"))
	Maler.oval(c, m + Vector2(0, 79) * s, Vector2(320, 52) * s, Color("b86a76"))
	Maler.oval(c, m + Vector2(0, 79) * s, Vector2(270, 42) * s, Color("cf8890"))
	_vignette(c, g, 0.30)


# =================================================================
#  DAS MODEHAUS: ganz oben über der Stadt, bei Nacht
# =================================================================

static func modehaus(c: CanvasItem, g: Vector2, maschine: int) -> void:
	var w := _mitte(g)
	var m: Vector2 = w[0]
	var s: float = w[1]
	var hoch: bool = w[2]
	Raum.kasten(c, Rect2(0, 0, g.x, m.y), Color("0b0d24"), Color("4a3566"))
	Maler.weich(c, m + Vector2(0, -120) * s, Vector2(g.x * 0.8, 330 * s), Color(0.95, 0.5, 0.55, 0.30))
	for i in 70:
		var p := Vector2(fposmod(i * 0.7549, 1.0) * g.x, fposmod(i * 0.5698, 1.0) * m.y * 0.6)
		Maler.scheibe(c, p, (1.0 + i % 3) * s, Color(1, 1, 0.94, 0.75))
	# Die Stadt liegt weit unten und leuchtet
	for lage in 3:
		var farbe: Color = [Color("39305c"), Color("251f44"), Color("131028")][lage]
		var x := -20.0
		var i := 0
		while x < g.x:
			var b := (46.0 + (i * 41 + lage * 23) % 58) * s
			var h := (300.0 - lage * 84.0 + (i * 67 + lage * 41) % 120) * s
			var y := m.y - h
			c.draw_rect(Rect2(x, y, b + 1, h), farbe)
			if (i + lage) % 4 == 1:
				c.draw_line(Vector2(x + b / 2.0, y), Vector2(x + b / 2.0, y - 44 * s), farbe, 4 * s)
				Maler.scheibe(c, Vector2(x + b / 2.0, y - 44 * s), 3 * s, Color("ff6a6a"))
			for r in int(h / (17 * s)):
				for k in int(b / (13 * s)):
					if (i * 7 + r * 11 + k * 5 + lage * 3 + r * k) % 5 < 2:
						c.draw_rect(Rect2(x + (4 + k * 13) * s, y + (7 + r * 17) * s, 6 * s, 9 * s), [Color("ffd98a"), Color("ffeec0"), Color("8ad0ff")][(i + r) % 3] * Color(1, 1, 1, 0.45 + 0.2 * lage))
			x += b + 3 * s
			i += 1
	# Schwarzer Marmorboden mit Spiegelung
	Raum.kasten(c, Rect2(0, m.y, g.x, g.y - m.y), Color("2a2238"), Color("0c0a10"))
	for i in 26:
		var x := fposmod(i * 0.618, 1.0) * g.x
		Raum.vier(c, Vector2(x, m.y), Vector2(x + 12 * s, m.y), Vector2(x + 16 * s, m.y + 120 * s), Vector2(x - 4 * s, m.y + 120 * s), Color(1, 0.84, 0.55, 0.20), Color(1, 0.84, 0.55, 0.20), Color(1, 0.84, 0.55, 0.0), Color(1, 0.84, 0.55, 0.0))
	for i in 7:
		var x := (i - 3) * 230.0 * s
		c.draw_line(m + Vector2(x * 0.7, 0), Vector2(m.x + x * 2.2, g.y + 40), Color(0.9, 0.72, 0.38, 0.22), 2.0, true)
	# Goldene Fensterrahmen
	for i in 7:
		var x := m.x + (i - 3) * (240.0 * s if not hoch else 180.0)
		c.draw_rect(Rect2(x - 4 * s, 0, 8 * s, m.y), Color("b8903f"))
		c.draw_rect(Rect2(x - 4 * s, 0, 2.5 * s, m.y), Color("f0d28a"))
	c.draw_rect(Rect2(0, m.y - 10 * s, g.x, 12 * s), Color("b8903f"))
	c.draw_rect(Rect2(0, m.y - 10 * s, g.x, 3 * s), Color("f0d28a"))
	Raum.kasten(c, Rect2(0, 0, g.x, 40 * s), Color("171018"), Color("2a1e2c"))
	c.draw_rect(Rect2(0, 40 * s, g.x, 4 * s), Color("d8b05a"))
	# Schriftzug aus Licht
	var l := Vector2(m.x, 190 * s) if not hoch else Vector2(m.x, m.y - 520)
	if schild:
		Maler.weich(c, l + Vector2(0, -30) * s, Vector2(330, 140) * s, Color(1, 0.45, 0.6, 0.42))
		var gross := UI.passend(UI.kursiv, Spiel.haus(), 590 * s, int(130 * s))
		var neon := Color.from_hsv(UI.ROT.h, clampf(UI.ROT.s, 0.0, 0.7), 1.0)
		for d in [[14, Color(neon, 0.14)], [7, Color(neon, 0.30)]]:
			c.draw_string_outline(UI.kursiv, l - Vector2(300 * s, 0), Spiel.haus(), HORIZONTAL_ALIGNMENT_CENTER, 600 * s, gross, int(d[0] * s), d[1])
		UI.text(c, l, Spiel.haus(), gross, Color("fff0f2"), 600 * s, UI.kursiv)
	# Einrichtung
	_tisch(c, m + Vector2(-460, 16) * s if not hoch else Vector2(110, m.y + 14), s, maschine, Color("2a2430"), Color("d8b05a"), UI.ROT)
	_ballen(c, m + Vector2(420, 6) * s if not hoch else Vector2(g.x - 122, m.y + 6), 262 * s, 410 * s, 4, s, Color("d8b05a"), Color("4a3a4c"))
	_bueste(c, m + Vector2(366, 26) * s if not hoch else Vector2(g.x - 172, m.y + 30), s, Color("3a323e"), Color("d8b05a"))
	for d: float in [-1.0, 1.0]:   # Strahler
		var o := Vector2(m.x + d * 150 * s, 44 * s)
		Raum.vier(c, o + Vector2(-8, 0), o + Vector2(8, 0), m + Vector2(d * -30 + 190, 40) * s, m + Vector2(d * -30 - 190, 40) * s, Color(1, 0.92, 0.78, 0.17), Color(1, 0.92, 0.78, 0.17), Color(1, 0.92, 0.78, 0.0), Color(1, 0.92, 0.78, 0.0))
	Maler.oval(c, m + Vector2(0, 78) * s, Vector2(280, 46) * s, Color("d8b05a"))
	Maler.oval(c, m + Vector2(0, 76) * s, Vector2(272, 42) * s, Color("1a1420"))
	Maler.weich(c, m + Vector2(0, 72) * s, Vector2(250, 40) * s, Color(1, 0.9, 0.7, 0.35))
	_vignette(c, g, 0.36)
