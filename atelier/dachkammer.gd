extends RefCounted
# ROMYS DACHKAMMER und die anderen Hintergründe. Wird einmal gemalt und dann leicht unscharf gezeigt, wie auf einem Foto mit offener Blende.

const Maler := preload("res://maler.gd")
const UI := preload("res://ui.gd")


static func vier(c: CanvasItem, a: Vector2, b: Vector2, d: Vector2, e: Vector2, fa: Color, fb: Color, fd: Color, fe: Color) -> void:
	c.draw_polygon(PackedVector2Array([a, b, d, e]), PackedColorArray([fa, fb, fd, fe]))


static func kasten(c: CanvasItem, r: Rect2, oben: Color, unten: Color) -> void:
	vier(c, r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y), oben, oben, unten, unten)


# m = Mitte vom Boden, s = Größe (1 = für 1280 x 720)
static func male(c: CanvasItem, g: Vector2) -> void:
	var hoch := g.y > g.x
	var m := Vector2(g.x / 2.0, g.y * (0.80 if not hoch else 0.60))
	var s := maxf(g.x / 1280.0, 0.62) if not hoch else 1.0
	# Wand und Boden
	kasten(c, Rect2(0, 0, g.x, m.y), Color("3a3038"), Color("5a4a46"))
	kasten(c, Rect2(0, m.y, g.x, g.y - m.y), Color("4a342a"), Color("2a1c18"))
	for i in 15:   # Dielen laufen auf die Mitte zu
		var x := (i - 7) * 150.0 * s
		c.draw_line(m + Vector2(x * 0.62, 0), Vector2(m.x + x * 2.4, g.y + 60), Color(0.08, 0.04, 0.03, 0.55), 3.5)
	# Das große Giebelfenster
	var f := Rect2(m + Vector2(-215, -575) * s, Vector2(430, 430) * s)
	var spitz := Vector2(m.x, f.position.y - 130 * s)
	Maler.weich(c, f.get_center(), Vector2(620, 560) * s, Color(0.42, 0.55, 0.85, 0.42))
	c.draw_colored_polygon(PackedVector2Array([f.position + Vector2(-22, 0) * s, spitz + Vector2(0, -26) * s, f.position + Vector2(f.size.x + 22 * s, 0), f.end + Vector2(22, 22) * s, f.position + Vector2(-22 * s, f.size.y + 22 * s)]), Color("241a18"))
	c.draw_polygon(PackedVector2Array([f.position, spitz, f.position + Vector2(f.size.x, 0), f.end, f.position + Vector2(0, f.size.y)]),
		PackedColorArray([Color("1c2a58"), Color("141c42"), Color("1c2a58"), Color("a08aa8"), Color("a08aa8")]))
	for i in 34:   # Sterne
		var p := f.position + Vector2(fposmod(i * 0.7549, 1.0) * f.size.x, fposmod(i * 0.5698, 1.0) * f.size.y * 0.62)
		Maler.scheibe(c, p, (1.2 + i % 3) * s, Color(1, 1, 0.9, 0.8))
	var mond := f.position + Vector2(0.77, 0.20) * f.size
	Maler.weich(c, mond, Vector2(110, 110) * s, Color(1, 0.97, 0.82, 0.55))
	Maler.scheibe(c, mond, 27 * s, Color("fff6dc"))
	# Dächer der Stadt mit erleuchteten Fenstern
	for lage in 3:
		var farbe: Color = [Color("5a5478"), Color("3c385a"), Color("211e36")][lage]
		var x := f.position.x
		var i := 0
		while x < f.end.x:
			var b := (44.0 + (i * 37 + lage * 23) % 46) * s
			var h := (58.0 - lage * 16.0 + (i * 53 + lage * 31) % 44) * s
			var y := f.end.y - h
			var x2 := minf(x + b, f.end.x)
			c.draw_rect(Rect2(x, y, x2 - x, h), farbe)
			c.draw_colored_polygon(PackedVector2Array([Vector2(x, y + 1), Vector2(lerpf(x, x2, 0.2), y - 18 * s), Vector2(lerpf(x, x2, 0.8), y - 18 * s), Vector2(x2, y + 1)]), farbe.darkened(0.12))
			if x2 - x > 26 * s:
				c.draw_rect(Rect2(x + 9 * s, y - 32 * s, 8 * s, 18 * s), farbe.darkened(0.2))
				for k in 4:
					if (i * 7 + k * 5 + lage) % 3 == 0:
						c.draw_rect(Rect2(x + (8 + k % 2 * 16) * s, y + (10 + int(k / 2.0) * 18) * s, 7 * s, 10 * s), Color("ffd98a"))
			x += b
			i += 1
	for k in [-1.0, 0.0, 1.0]:   # Sprossen
		c.draw_line(Vector2(m.x + k * 143 * s, f.position.y - (130 if k == 0.0 else 44) * s), Vector2(m.x + k * 143 * s, f.end.y), Color("241a18"), 9 * s)
	for k in 3:
		c.draw_line(Vector2(f.position.x, f.position.y + k * 143 * s), Vector2(f.end.x, f.position.y + k * 143 * s), Color("241a18"), 9 * s)
	c.draw_rect(Rect2(f.position + Vector2(-34 * s, f.size.y + 14 * s), Vector2(f.size.x + 68 * s, 20 * s)), Color("6a5040"))
	# Dachschrägen mit Balken
	for d: float in [-1.0, 1.0]:
		var a := Vector2(m.x + d * 330 * s, 0)
		var b := Vector2(m.x + d * 640 * s, m.y - 190 * s)
		var aussen := m.x + d * maxf(g.x, 1400.0 * s)
		vier(c, a, Vector2(aussen, 0), Vector2(aussen, b.y + 60 * s), b, Color("4a3d40"), Color("2a2226"), Color("2a2226"), Color("5a4a48"))
		for i in 4:
			var q := Vector2(d * (90 + i * 190) * s, 0)
			c.draw_line(a + q, b + q * 0.8 + Vector2(0, 40 * s), Color("2c1f1a"), 30 * s)
			c.draw_line(a + q + Vector2(-d * 9 * s, 0), b + q * 0.8 + Vector2(-d * 9 * s, 40 * s), Color("6a4c38"), 9 * s)
	# Lampe: warmes Licht rechts
	var lampe := m + Vector2(355, -455) * s if not hoch else Vector2(g.x - 120, m.y - 560)
	c.draw_line(Vector2(lampe.x, 0), lampe, Color("17110f"), 4 * s)
	Maler.weich(c, lampe + Vector2(0, 90) * s, Vector2(420, 400) * s, Color(1, 0.66, 0.30, 0.46))
	c.draw_colored_polygon(PackedVector2Array([lampe + Vector2(-20, -6) * s, lampe + Vector2(20, -6) * s, lampe + Vector2(66, 48) * s, lampe + Vector2(-66, 48) * s]), Color("1f4238"))
	Maler.oval(c, lampe + Vector2(0, 48) * s, Vector2(64, 12) * s, Color("ffe6ae"))
	_naehmaschine(c, m + Vector2(-395, 4) * s if not hoch else Vector2(118, m.y + 6), s)
	_regal(c, m + Vector2(430, 0) * s if not hoch else Vector2(g.x - 96, m.y), s)
	# Zeichnungen an einer Schnur
	for i in 5:
		var o := m + Vector2(-540 + i * 78, -430 + sin(i * 1.3) * 10 + absf(i - 2) * -7) * s if not hoch else Vector2(40 + i * 74, m.y - 600 + sin(i * 1.3) * 10)
		if i == 0:
			c.draw_line(o - Vector2(60, 14) * s, o + Vector2(360, -8) * s, Color("d8c8a8"), 2.0)
		c.draw_set_transform(o, sin(i * 2.7) * 0.07)
		c.draw_rect(Rect2(-27 * s, 0, 54 * s, 72 * s), Color("efe6d4"))
		c.draw_line(Vector2(0, 14) * s, Vector2(0, 30) * s, Color("5a4a44"), 2.5)
		c.draw_colored_polygon(PackedVector2Array([Vector2(-6, 28) * s, Vector2(6, 28) * s, Vector2(6 + i % 3 * 6 + 5, 62) * s, Vector2(-6 - i % 3 * 6 - 5, 62) * s]), [Color("a3121f"), Color("1f4238"), Color("20294f"), Color("b8903f"), Color("6a3a5a")][i])
		c.draw_set_transform(Vector2.ZERO)
	# Teppich
	Maler.oval(c, m + Vector2(0, 74) * s, Vector2(330, 62) * s, Color("3a1a1e"))
	Maler.oval(c, m + Vector2(0, 72) * s, Vector2(306, 54) * s, Color("6a2228"))
	Maler.oval(c, m + Vector2(0, 72) * s, Vector2(262, 44) * s, Color("80303a"))
	Maler.weich(c, m + Vector2(0, 30) * s, Vector2(520, 160) * s, Color(0.65, 0.72, 1.0, 0.12))
	# Vignette
	for d: float in [0.0, 1.0]:
		var x := g.x * d
		vier(c, Vector2(x, 0), Vector2(x + (0.34 - d * 0.68) * g.x, 0), Vector2(x + (0.34 - d * 0.68) * g.x, g.y), Vector2(x, g.y), Color(0, 0, 0, 0.42), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.5))


# Omas Tretnähmaschine
static func _naehmaschine(c: CanvasItem, o: Vector2, s: float) -> void:
	Maler.weich(c, o + Vector2(0, 4) * s, Vector2(190, 28) * s, Color(0, 0, 0, 0.6))
	var eisen := Color("16161a")
	for d: float in [-1.0, 1.0]:   # Gestell mit Schnörkeln
		c.draw_line(o + Vector2(d * 104, 0) * s, o + Vector2(d * 84, -190) * s, eisen, 12 * s)
		c.draw_line(o + Vector2(d * 128, 0) * s, o + Vector2(d * 78, 0) * s, eisen, 12 * s)
		c.draw_arc(o + Vector2(d * 62, -118) * s, 34 * s, 0, TAU, 28, eisen, 7 * s)
		c.draw_arc(o + Vector2(d * 40, -62) * s, 20 * s, 0, TAU, 24, eisen, 6 * s)
	c.draw_line(o + Vector2(-88, -34) * s, o + Vector2(88, -34) * s, eisen, 8 * s)
	c.draw_arc(o + Vector2(66, -100) * s, 60 * s, 0, TAU, 36, Color("23232a"), 9 * s)
	c.draw_colored_polygon(PackedVector2Array([o + Vector2(-60, -22) * s, o + Vector2(52, -22) * s, o + Vector2(62, -8) * s, o + Vector2(-70, -8) * s]), Color("2a2a30"))
	kasten(c, Rect2(o + Vector2(-150, -212) * s, Vector2(300, 26) * s), Color("9a6a40"), Color("5a3820"))
	# die Maschine: schwarz lackiert mit Goldornamenten
	var k := o + Vector2(4, -212) * s
	c.draw_colored_polygon(PackedVector2Array([k + Vector2(-96, 0) * s, k + Vector2(-96, -14) * s, k + Vector2(92, -14) * s, k + Vector2(92, 0) * s]), eisen)
	var arm := []
	for e in [[62, -14], [58, -70], [36, -86], [-52, -86], [-74, -78], [-80, -50], [-76, -34], [-58, -34], [-54, -54], [-40, -60], [16, -60], [24, -46], [24, -14]]:
		arm.append(k + Vector2(e[0], e[1]) * s)
	c.draw_colored_polygon(PackedVector2Array(arm), Color("1c1c22"))
	c.draw_line(k + Vector2(-60, -80) * s, k + Vector2(34, -80) * s, Color("6a6a78"), 4 * s)
	c.draw_line(k + Vector2(-67, -34) * s, k + Vector2(-67, -12) * s, Color("c8ccd8"), 4 * s)
	for i in 5:
		c.draw_arc(k + Vector2(-36 + i * 15, -71) * s, 4.6 * s, 0, TAU, 14, Color("c89a3c"), 2.2 * s)
	c.draw_circle(k + Vector2(72, -56) * s, 24 * s, Color("23232a"))
	c.draw_arc(k + Vector2(72, -56) * s, 20 * s, 0, TAU, 24, Color("8a8a98"), 4 * s)
	c.draw_line(k + Vector2(-12, -86) * s, k + Vector2(-12, -108) * s, Color("8a6a44"), 4 * s)
	kasten(c, Rect2(k + Vector2(-20, -108) * s, Vector2(16, 20) * s), Color("c8303c"), Color("8a1a24"))
	# ein Stück Samt hängt über den Tisch
	var tuch := PackedVector2Array([k + Vector2(-150, -4) * s, k + Vector2(-70, -4) * s, k + Vector2(-62, 40) * s, k + Vector2(-72, 112) * s, k + Vector2(-104, 92) * s, k + Vector2(-134, 126) * s, k + Vector2(-158, 70) * s])
	c.draw_polygon(tuch, PackedColorArray([Color("1f5a4a"), Color("2a6a58"), Color("164638"), Color("0c2a22"), Color("1a4e40"), Color("0c2a22"), Color("164638")]))


# Regal mit Stoffballen und eine Schneiderbüste
static func _regal(c: CanvasItem, o: Vector2, s: float) -> void:
	Maler.weich(c, o + Vector2(20, 4) * s, Vector2(220, 28) * s, Color(0, 0, 0, 0.55))
	kasten(c, Rect2(o + Vector2(-20, -372) * s, Vector2(240, 372) * s), Color("35241c"), Color("241814"))
	var farben := ["10382f", "a3121f", "efe6d8", "2b4470", "b08428", "4a0d20", "93a488", "141d42", "e4bfb4", "2c2a30"]
	for reihe in 4:
		var y := o.y - 372 * s + (reihe + 1) * 88 * s
		var x := o.x - 8 * s
		for i in 6:
			var h := (62.0 + (i * 17 + reihe * 29) % 18) * s
			var f := Color(farben[(i * 3 + reihe * 7) % 10])
			vier(c, Vector2(x, y - h), Vector2(x + 30 * s, y - h), Vector2(x + 30 * s, y), Vector2(x, y), f.darkened(0.25), f.lightened(0.12), f.darkened(0.1), f.darkened(0.5))
			Maler.oval(c, Vector2(x + 15 * s, y - h), Vector2(15, 5) * s, f.lightened(0.1))
			Maler.scheibe(c, Vector2(x + 15 * s, y - h), 3.4 * s, Color("8a6a4a"))
			x += 36 * s
		kasten(c, Rect2(o.x - 20 * s, y, 240 * s, 13 * s), Color("7a5538"), Color("4a3020"))
	# Büste
	var b := o + Vector2(-86, 0) * s
	c.draw_line(b, b + Vector2(0, -190) * s, Color("5a3a24"), 9 * s)
	for d: float in [-1.0, 0.0, 1.0]:
		c.draw_line(b + Vector2(0, -26) * s, b + Vector2(d * 44, 0) * s, Color("5a3a24"), 8 * s)
	var form := []
	for e in [[0, -372], [14, -368], [17, -348], [50, -330], [54, -292], [44, -250], [38, -232], [50, -196], [52, -168], [0, -160], [-52, -168], [-50, -196], [-38, -232], [-44, -250], [-54, -292], [-50, -330], [-17, -348], [-14, -368]]:
		form.append(Vector2(e[0], e[1]))
	Maler.flaeche(c, b, s, form, Color("cbb592"), 2.0, 0.36)
	c.draw_line(b + Vector2(0, -345) * s, b + Vector2(0, -164) * s, Color(0.4, 0.3, 0.2, 0.5), 2.0)
	Maler.scheibe(c, b + Vector2(0, -376) * s, 9 * s, Color("5a3a24"))


# Nächtliche Bühne für die Enthüllung
static func buehne(c: CanvasItem, g: Vector2) -> void:
	kasten(c, Rect2(Vector2.ZERO, g), Color("0a0709"), Color("17100f"))
	var m := Vector2(g.x / 2.0, g.y * 0.90)
	for i in 13:   # Samtvorhang
		var x := g.x * i / 12.0
		var b := g.x / 12.0
		vier(c, Vector2(x - b / 2.0, 0), Vector2(x, 0), Vector2(x, m.y - 20), Vector2(x - b / 2.0, m.y - 20), Color("16070b"), Color("3c1019"), Color("240a10"), Color("0e0507"))
		vier(c, Vector2(x, 0), Vector2(x + b / 2.0, 0), Vector2(x + b / 2.0, m.y - 20), Vector2(x, m.y - 20), Color("3c1019"), Color("16070b"), Color("0e0507"), Color("240a10"))
	kasten(c, Rect2(0, m.y - 22, g.x, g.y - m.y + 22), Color("1c1412"), Color("060404"))
	vier(c, Vector2(m.x - 40, -20), Vector2(m.x + 40, -20), Vector2(m.x + 330, m.y), Vector2(m.x - 330, m.y), Color(1, 0.96, 0.86, 0.30), Color(1, 0.96, 0.86, 0.30), Color(1, 0.96, 0.86, 0.02), Color(1, 0.96, 0.86, 0.02))
	Maler.weich(c, m + Vector2(0, -g.y * 0.38), Vector2(420, 620), Color(1, 0.9, 0.75, 0.20))
	Maler.oval(c, m + Vector2(0, 16), Vector2(300, 46), Color(1, 0.95, 0.85, 0.20))
	Maler.oval(c, m + Vector2(0, 16), Vector2(250, 36), Color(1, 0.95, 0.85, 0.24))
