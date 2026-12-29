extends RefCounted
# Malt, wo das Tier gerade ist: Zimmer (mit euren Tapeten und Bildern), Garten mit Zelt, Sternenhimmel.
# Wird nur selten gemalt (auf eine Leinwand), deshalb darf es hier viele Einzelheiten geben.

const Maler := preload("res://maler.gd")


static func verlauf(c: CanvasItem, r: Rect2, oben: Color, unten: Color) -> void:
	c.draw_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]), PackedColorArray([oben, oben, unten, unten]))


# Liegt p in r, und zwar mindestens so weit vom Rand weg?
static func _drin(r: Rect2, rand: float, p: Vector2) -> bool:
	return p.x > r.position.x + rand and p.y > r.position.y + rand and p.x < r.end.x - rand and p.y < r.end.y - rand


# Himmelsfarben zur echten Uhrzeit
static func himmel_farben(stunde: float) -> Array:
	var tafel := [[0.0, "141a48", "2a3070"], [5.5, "1f2a60", "5a4a90"], [7.0, "7a9ad8", "ffc09a"], [9.0, "5fb4f0", "c8ecff"], [16.0, "58aef0", "cdeeff"],
		[18.0, "6a80c8", "ffb080"], [20.0, "2f3a80", "c0709a"], [21.5, "161d50", "343a80"], [24.0, "141a48", "2a3070"]]
	for i in tafel.size() - 1:
		if stunde <= tafel[i + 1][0]:
			var t: float = (stunde - tafel[i][0]) / (tafel[i + 1][0] - tafel[i][0])
			return [Color(tafel[i][1]).lerp(Color(tafel[i + 1][1]), t), Color(tafel[i][2]).lerp(Color(tafel[i + 1][2]), t)]
	return [Color("141a48"), Color("2a3070")]


static func _himmel(c: CanvasItem, r: Rect2, stunde: float, sterne := 14) -> void:
	var f := himmel_farben(stunde)
	verlauf(c, r, f[0], f[1])
	var nacht := stunde > 20.5 or stunde < 6.5
	if nacht:
		for i in sterne:
			Maler.stern(c, r.position + Vector2(fposmod(i * 0.7549 + 0.13, 1.0) * r.size.x, fposmod(i * 0.5698, 0.8) * r.size.y + 12), 3.0 + i % 4, Color(1, 1, 0.85, 0.9), i)
		var m := r.position + r.size * Vector2(0.72, 0.28)
		var gr := minf(r.size.x, r.size.y) * 0.13
		Maler.weich(c, m, Vector2(gr, gr) * 2.6, Color(1, 1, 0.8, 0.35))
		Maler.scheibe(c, m, gr, Color("fff6d0"))
		Maler.scheibe(c, m + Vector2(-gr * 0.3, -gr * 0.1), gr * 0.2, Color("e8dcae"))
		Maler.scheibe(c, m + Vector2(gr * 0.3, gr * 0.35), gr * 0.14, Color("e8dcae"))
	else:
		var t := clampf((stunde - 6.5) / 14.0, 0.0, 1.0)
		var m := r.position + Vector2(lerpf(0.12, 0.88, t) * r.size.x, (0.75 - 0.52 * sin(t * PI)) * r.size.y)
		var gr := minf(r.size.x, r.size.y) * 0.11
		Maler.weich(c, m, Vector2(gr, gr) * 3.0, Color(1, 0.95, 0.6, 0.6))
		Maler.scheibe(c, m, gr, Color("ffe45c"))
		for i in 3:
			var w := r.position + r.size * Vector2([0.22, 0.6, 0.86][i], [0.3, 0.2, 0.42][i])
			for k in 4:
				Maler.oval(c, w + Vector2((k - 1.5) * 0.055, [0.0, -0.03, -0.02, 0.0][k]) * r.size.x, Vector2(0.055, 0.035) * r.size.x, Color(1, 1, 1, 0.85))


# =================================================================
#  ZIMMER
# =================================================================

# boden = wo die Wand aufhört. bilder: {"0": {"von", "bild"}, ...}
static func zimmer(c: CanvasItem, g: Vector2, boden: float, stunde: float, tapete: String, belag: String, bilder: Dictionary) -> void:
	male_tapete(c, Rect2(0, 0, g.x, boden), tapete)
	male_boden(c, Rect2(0, boden, g.x, g.y - boden), belag)
	verlauf(c, Rect2(0, 0, g.x, boden * 0.5), Color(0, 0, 0, 0.13), Color(0, 0, 0, 0))
	verlauf(c, Rect2(0, boden, g.x, 46), Color(0, 0, 0, 0.25), Color(0, 0, 0, 0))
	c.draw_rect(Rect2(0, boden - 20, g.x, 22), Color("fff6e6"))   # Fußleiste
	c.draw_rect(Rect2(0, boden - 4, g.x, 6), Color("c8b49a"))
	var hoch := g.y > g.x
	# Fenster mit dem echten Himmel
	var f := Rect2(56, boden - 420, 270, 290) if hoch else Rect2(150, 196, 230, 190)
	c.draw_rect(f.grow(17), Color("6a4326"))
	c.draw_rect(f.grow(13), Color("fff6e6"))
	_himmel(c, f, stunde)
	var huegel := PackedVector2Array([f.position + Vector2(0, f.size.y)])
	for i in 13:
		huegel.append(f.position + Vector2(f.size.x * i / 12.0, f.size.y * (0.82 - 0.08 * sin(i * 0.9))))
	huegel.append(f.end)
	c.draw_colored_polygon(huegel, Color("5fae58").darkened(0.6 if stunde > 20.5 or stunde < 6.5 else 0.0))
	c.draw_rect(Rect2(f.get_center().x - 5, f.position.y, 10, f.size.y), Color("fff6e6"))
	c.draw_rect(Rect2(f.position.x, f.get_center().y - 5, f.size.x, 10), Color("fff6e6"))
	c.draw_rect(Rect2(f.position.x - 30, f.end.y + 12, f.size.x + 60, 16), Color("e8d4b4"))
	for d: float in [-1.0, 1.0]:   # Vorhänge
		var x := f.get_center().x + d * (f.size.x / 2.0 + 14)
		var p := PackedVector2Array([Vector2(x - d * 48, f.position.y - 26), Vector2(x + d * 30, f.position.y - 26)])
		for i in 7:
			p.append(Vector2(x + d * (30 + sin(i * 1.3) * 4), f.position.y + f.size.y * i / 6.0 + 4))
		p.append(Vector2(x - d * 10, f.end.y + 6))
		p.append(Vector2(x - d * 8, f.get_center().y + 20))
		Maler.form(c, p, Color("ff8fa0"), 3.0, 0.22)
	c.draw_line(Vector2(f.position.x - 56, f.position.y - 27), Vector2(f.end.x + 56, f.position.y - 27), Color("8a5a2a"), 9, true)
	# Eure Bilder an der Wand
	for i in 3:
		var gr := 118.0 if hoch else 112.0
		var o := Vector2([420, 556, 488][i], boden - [440, 412, 268][i]) if hoch else Vector2(g.x - [600, 450, 300][i] + 20, [204, 246, 196][i])
		_rahmen(c, Rect2(o, Vector2(gr, gr)), bilder.get(str(i), {}), i)
	# Körbchen hinten rechts, Pflanze links
	var k := Vector2(g.x - (150 if hoch else 165), boden + (60 if hoch else 58))
	Maler.weich(c, k + Vector2(0, 34), Vector2(160, 26), Color(0, 0, 0, 0.35))
	Maler.ovalflaeche(c, k, Vector2(132, 44), Color("a86a34"), 3.5)
	Maler.ovalflaeche(c, k + Vector2(0, -10), Vector2(112, 31), Color("ffe6c8"), 2.5)
	for i in 9:
		c.draw_line(k + Vector2(-112 + i * 28, 15 + 13 * sin((i + 0.6) / 9.6 * PI)), k + Vector2(-98 + i * 28, 32 + 6 * sin((i + 0.6) / 9.6 * PI) - absf(i - 4) * 4), Color("7a4a1e"), 5, true)
	var t := Vector2(62, boden + (44 if hoch else 40))
	Maler.weich(c, t + Vector2(0, 6), Vector2(70, 14), Color(0, 0, 0, 0.35))
	for i in 7:
		var w := -PI / 2.0 + (i - 3) * 0.33
		var p := t + Vector2(0, -62)
		var e := p + Vector2.from_angle(w) * (104.0 - absf(i - 3) * 9)
		var q := (e - p).orthogonal().normalized() * 14.0
		Maler.form(c, PackedVector2Array([p, p.lerp(e, 0.5) + q, e, p.lerp(e, 0.5) - q]), Color("4fae4a") if i % 2 else Color("3f9a48"), 2.4)
	Maler.form(c, PackedVector2Array([t + Vector2(-38, -72), t + Vector2(38, -72), t + Vector2(28, 2), t + Vector2(-28, 2)]), Color("e8764a"), 3.0)
	# Teppich
	var mitte := Vector2(g.x / 2.0, boden + (g.y - boden) * (0.30 if hoch else 0.48))
	var breit := minf(g.x * 0.42, 330.0)
	Maler.ovalflaeche(c, mitte, Vector2(breit, 64), Color("7a5fd0"), 3.5, 0.1)
	Maler.ovalflaeche(c, mitte, Vector2(breit * 0.86, 52), Color("fff0d8"), 0.0, 0.05)
	Maler.ovalflaeche(c, mitte, Vector2(breit * 0.74, 42), Color("ff8fa0"), 0.0, 0.08)


static func _rahmen(c: CanvasItem, r: Rect2, b: Dictionary, nr: int) -> void:
	var farbe: Color = [Color("e8a83a"), Color("5fb4e8"), Color("8fdc72")][nr]
	c.draw_line(r.position + Vector2(r.size.x / 2.0, -26), r.position + Vector2(16, -8), Color(0, 0, 0, 0.45), 2.5, true)
	c.draw_line(r.position + Vector2(r.size.x / 2.0, -26), r.position + Vector2(r.size.x - 16, -8), Color(0, 0, 0, 0.45), 2.5, true)
	c.draw_rect(Rect2(r.grow(10).position + Vector2(4, 7), r.grow(10).size), Color(0, 0, 0, 0.22))
	c.draw_rect(r.grow(11), farbe.darkened(0.45))
	c.draw_rect(r.grow(8), farbe)
	c.draw_rect(r.grow(1), farbe.darkened(0.3))
	if b.has("bild"):
		c.draw_texture_rect(Maler.pixelbild(b["bild"]), r, false)
	else:
		c.draw_rect(r, Color("fffaf0"))
		c.draw_string(ThemeDB.fallback_font, r.position + Vector2(0, r.size.y * 0.68), "?", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 56, Color(0, 0, 0, 0.13))


static func male_tapete(c: CanvasItem, r: Rect2, was: String) -> void:
	var o := r.position
	match was:
		"punkte":
			c.draw_rect(r, Color("9fdccb"))
			for y in int(r.size.y / 44.0) + 1:
				for x in int(r.size.x / 60.0) + 1:
					var p := o + Vector2(x * 60 + (30 if y % 2 else 0) + 14, y * 44 + 20)
					if r.has_point(p):
						Maler.scheibe(c, p, 10, [Color("fff6e6"), Color("ffd86a"), Color("ff9fb0")][(x + y) % 3])
		"wolken":
			verlauf(c, r, Color("8fc8f8"), Color("d8f0ff"))
			for i in int(r.size.x * r.size.y / 42000.0) + 2:
				var m := o + Vector2(fposmod(i * 0.7549 + 0.2, 1.0) * r.size.x, fposmod(i * 0.29 + 0.1, 0.9) * r.size.y)
				for k in 4:
					var p := m + Vector2((k - 1.5) * 27, [0, -13, -9, 0][k])
					if _drin(r, 24, p):
						Maler.oval(c, p, Vector2(25, 19), Color(1, 1, 1, 0.9))
		"dschungel":
			verlauf(c, r, Color("1f6a58"), Color("4fa868"))
			for i in int(r.size.x * r.size.y / 9000.0) + 4:
				var p := o + Vector2(fposmod(i * 0.7549, 1.0) * r.size.x, fposmod(i * 0.5698 + 0.05, 1.0) * r.size.y)
				var w := i * 1.9
				var l := 46.0 + i % 3 * 12
				var e := p + Vector2.from_angle(w) * l
				var q := Vector2.from_angle(w + PI / 2.0) * l * 0.26
				if r.has_point(e) and r.has_point(p.lerp(e, 0.45) + q) and r.has_point(p.lerp(e, 0.45) - q):
					Maler.form(c, PackedVector2Array([p, p.lerp(e, 0.45) + q, e, p.lerp(e, 0.45) - q]), [Color("2f8a54"), Color("6fc060"), Color("1f7a5a"), Color("9ad858")][i % 4], 0.0, 0.25)
					c.draw_line(p, e, Color(0, 0.2, 0.1, 0.35), 2.5, true)
				if i % 9 == 4 and _drin(r, 16, p):
					for k in 5:
						Maler.scheibe(c, p + Vector2.from_angle(k * TAU / 5.0) * 9, 8, Color("ff7fb0"))
					Maler.scheibe(c, p, 6, Color("ffd21f"))
		"weltraum":
			verlauf(c, r, Color("1a1446"), Color("4a2a80"))
			for i in int(r.size.x * r.size.y / 5200.0) + 6:
				var p := o + Vector2(fposmod(i * 0.7549, 1.0) * r.size.x, fposmod(i * 0.5698, 1.0) * r.size.y)
				if _drin(r, 8, p):
					Maler.stern(c, p, 3.0 + i % 5, Color("fff0b0") if i % 3 else Color("a8e0ff"), i)
			for i in int(r.size.x * r.size.y / 130000.0) + 1:
				var p := o + Vector2(fposmod(i * 0.41 + 0.36, 0.86) + 0.07, fposmod(i * 0.53 + 0.24, 0.7) + 0.1) * r.size
				var gr := minf(24.0 + i % 3 * 12, r.size.y * 0.2)
				Maler.ovalflaeche(c, p, Vector2(gr, gr), [Color("ff9a5a"), Color("5fd6c4"), Color("e58ae0")][i % 3], 2.0, 0.25)
				if i % 2 == 0:
					Maler.bogen(c, p, Vector2(gr * 1.6, gr * 0.4), 0.0, PI, Color("ffe0a0"), 5)
		"unterwasser":
			verlauf(c, r, Color("4fc4e0"), Color("1f6ab0"))
			for i in int(r.size.x / 70.0) + 1:
				var p := []
				for k in 9:
					p.append(Vector2(o.x + i * 70 + 24 + sin(k * 0.9 + i) * 9, r.end.y - k * r.size.y * (0.03 + i % 3 * 0.012)))
				Maler.linie(c, p, Color("3fae78") if i % 2 else Color("2f8a6a"), 11)
			for i in int(r.size.x * r.size.y / 26000.0) + 3:
				var p := o + Vector2(fposmod(i * 0.7549 + 0.1, 1.0) * r.size.x, fposmod(i * 0.5698, 0.8) * r.size.y)
				if not _drin(r, 36, p):
					continue
				if i % 3 == 0:
					var f: Color = [Color("ffb02a"), Color("ff6f8a"), Color("ffe45c")][i % 9 / 3]
					var d := -1.0 if i % 2 else 1.0
					Maler.form(c, PackedVector2Array([p + Vector2(-d * 16, 0), p + Vector2(-d * 32, -12), p + Vector2(-d * 32, 12)]), f, 2.0)
					Maler.ovalflaeche(c, p, Vector2(21, 13), f, 2.0)
					Maler.scheibe(c, p + Vector2(d * 11, -3), 3, Maler.DUNKEL)
				else:
					Maler.ring(c, p, Vector2.ONE * (6 + i % 4 * 3), Color(1, 1, 1, 0.6), 2.5)
		_:
			c.draw_rect(r, Color("ffe2b8"))
			for x in int(r.size.x / 64.0) + 1:
				c.draw_rect(Rect2(o.x + x * 64, o.y, minf(32, maxf(r.size.x - x * 64, 0)), r.size.y), Color("ffd49a"))


static func male_boden(c: CanvasItem, r: Rect2, was: String) -> void:
	var o := r.position
	match was:
		"karo":
			for y in int(r.size.y / 52.0) + 1:
				for x in int(r.size.x / 80.0) + 1:
					c.draw_rect(Rect2(o + Vector2(x * 80, y * 52), Vector2(80, 52)).intersection(r), Color("fff4e0") if (x + y) % 2 else Color("f08a8a"))
		"wiese":
			verlauf(c, r, Color("8fd860"), Color("4fae4a"))
			for i in int(r.size.x * r.size.y / 1700.0):
				var p := o + Vector2(fposmod(i * 0.7549, 1.0) * r.size.x, 18 + fposmod(i * 0.5698, 1.0) * (r.size.y - 20))
				c.draw_line(p, p + Vector2(-5 + i % 3 * 5, -14), Color("3f9a3f") if i % 2 else Color("b0ec7a"), 3.5, true)
				if i % 17 == 3:
					for k in 5:
						Maler.scheibe(c, p + Vector2.from_angle(k * TAU / 5.0) * 5, 4.5, Color.WHITE if i % 2 else Color("ffb0d0"))
					Maler.scheibe(c, p, 3.5, Color("ffd21f"))
		"wolke":
			c.draw_rect(r, Color("d8e8ff"))
			for i in int(r.size.x * r.size.y / 6500.0) + 5:
				var p := o + Vector2(fposmod(i * 0.7549, 1.0) * r.size.x, fposmod(i * 0.5698, 1.0) * r.size.y)
				if r.size.y > 60.0 and p.y > r.position.y + 28:
					Maler.oval(c, p, Vector2(48, 27), Color(1, 1, 1, 0.75))
		"regenbogen":
			var f := [Color("ff6f7a"), Color("ffa04a"), Color("ffe05a"), Color("7ad86a"), Color("5fb4f8"), Color("a57fe8")]
			for i in 6:
				c.draw_rect(Rect2(o + Vector2(0, r.size.y * i / 6.0), Vector2(r.size.x, r.size.y / 6.0 + 1)), f[i])
				c.draw_rect(Rect2(o + Vector2(0, r.size.y * i / 6.0), Vector2(r.size.x, 4)), Color(1, 1, 1, 0.35))
		_:
			c.draw_rect(r, Color("c98a4e"))
			for y in int(r.size.y / 34.0) + 1:
				c.draw_rect(Rect2(o + Vector2(0, y * 34), Vector2(r.size.x, 34)).intersection(r), Color("d49a5c") if y % 2 else Color("c98a4e"))
				c.draw_rect(Rect2(o + Vector2(0, y * 34), Vector2(r.size.x, 2.5)).intersection(r), Color(0.35, 0.18, 0.05, 0.45))
				for x in int(r.size.x / 230.0) + 1:
					c.draw_rect(Rect2(o + Vector2(x * 230 + (y * 97) % 200, y * 34), Vector2(3, 34)).intersection(r), Color(0.35, 0.18, 0.05, 0.4))


# =================================================================
#  GARTEN (hier steht das Zelt, wenn es beleidigt ist) UND HIMMEL
# =================================================================

static func garten(c: CanvasItem, g: Vector2, boden: float, stunde: float, mit_zelt: bool) -> void:
	var nacht := stunde > 20.5 or stunde < 6.5
	_himmel(c, Rect2(0, 0, g.x, boden + 20), stunde, 60)
	var dunkel := 0.55 if nacht else 0.0
	for s in 2:
		var p := PackedVector2Array([Vector2(0, g.y)])
		for i in 25:
			p.append(Vector2(g.x * i / 24.0, boden - 60 + s * 50 - sin(i * 0.45 + s * 2.2) * 34))
		p.append(g)
		c.draw_colored_polygon(p, Color("7ac86a").darkened(dunkel + s * 0.1))
	for i in int(g.x / 58.0) + 1:   # Zaun
		c.draw_rect(Rect2(i * 58 + 8, boden - 62, 26, 78), Color("fff2dc").darkened(dunkel * 0.8))
		c.draw_colored_polygon(PackedVector2Array([Vector2(i * 58 + 8, boden - 61), Vector2(i * 58 + 21, boden - 80), Vector2(i * 58 + 34, boden - 61)]), Color("fff2dc").darkened(dunkel * 0.8))
	c.draw_rect(Rect2(0, boden - 40, g.x, 12), Color("e8d8bc").darkened(dunkel * 0.8))
	c.draw_rect(Rect2(0, boden + 10, g.x, g.y - boden), Color("6abf58").darkened(dunkel))
	for i in int(g.x * (g.y - boden) / 2300.0):
		var p := Vector2(fposmod(i * 0.7549, 1.0) * g.x, boden + 26 + fposmod(i * 0.5698, 1.0) * (g.y - boden))
		c.draw_line(p, p + Vector2(-5 + i % 3 * 5, -15), (Color("4a9a42") if i % 2 else Color("9ae070")).darkened(dunkel), 3.5, true)
		if i % 19 == 5:
			for k in 5:
				Maler.scheibe(c, p + Vector2.from_angle(k * TAU / 5.0) * 6, 5, (Color.WHITE if i % 2 else Color("ff9ac8")).darkened(dunkel * 0.7))
			Maler.scheibe(c, p, 4, Color("ffd21f").darkened(dunkel * 0.7))
	if not mit_zelt:
		return
	var z := Vector2(g.x / 2.0, boden + (g.y - boden) * (0.32 if g.y > g.x else 0.5))
	Maler.weich(c, z + Vector2(0, 4), Vector2(330, 40), Color(0, 0, 0, 0.4))
	Maler.form(c, PackedVector2Array([z + Vector2(-250, 0), z + Vector2(-34, -330), z + Vector2(34, -330), z + Vector2(250, 0)]), Color("e8763a").darkened(dunkel * 0.5), 5.0, 0.24)
	for i in 3:
		var a := z + Vector2(-250 + i * 62 - 6, 0)
		c.draw_colored_polygon(PackedVector2Array([a + Vector2(20, 0), a + Vector2(48, 0), z + Vector2(-22 + i * 6, -326), z + Vector2(-26 + i * 6, -326)]), Color(1, 1, 1, 0.22))
		var b := z + Vector2(250 - i * 62 + 6, 0)
		c.draw_colored_polygon(PackedVector2Array([b - Vector2(20, 0), b - Vector2(48, 0), z + Vector2(22 - i * 6, -326), z + Vector2(26 - i * 6, -326)]), Color(1, 1, 1, 0.22))
	c.draw_colored_polygon(PackedVector2Array([z + Vector2(-118, 0), z + Vector2(-88, -120), z + Vector2(-46, -215), z + Vector2(0, -262), z + Vector2(46, -215), z + Vector2(88, -120), z + Vector2(118, 0)]), Color("4a2030"))
	Maler.weich(c, z + Vector2(0, -90), Vector2(120, 120), Color(1, 0.75, 0.35, 0.6))
	for d: float in [-1.0, 1.0]:
		c.draw_line(z + Vector2(d * 236, -20), z + Vector2(d * 292, 24), Color("f4e6c8"), 4, true)
		c.draw_line(z + Vector2(d * 292, 26), z + Vector2(d * 284, 6), Color("6a4326"), 7, true)
	# Koffer und Schild
	var k := z + Vector2(-206, 34)
	Maler.form(c, PackedVector2Array([k + Vector2(-46, -58), k + Vector2(46, -58), k + Vector2(46, 4), k + Vector2(-46, 4)]), Color("8a5cd0"), 3.5)
	c.draw_arc(k + Vector2(0, -60), 17, PI, TAU, 14, Color("4a2a80"), 7, true)
	Maler.herz(c, k + Vector2(-20, -32), 10, Color("ffd21f"))
	Maler.stern(c, k + Vector2(20, -20), 11, Color("ff8fa0"))
	var s := z + Vector2(208, 40)
	c.draw_rect(Rect2(s.x - 6, s.y - 96, 12, 100), Color("7a4a24"))
	Maler.form(c, PackedVector2Array([s + Vector2(-62, -134), s + Vector2(60, -140), s + Vector2(62, -80), s + Vector2(-60, -76)]), Color("e8c08a"), 3.5)
	c.draw_string(ThemeDB.fallback_font, s + Vector2(-60, -98), "Bin weg!", HORIZONTAL_ALIGNMENT_CENTER, 120, 27, Color("6a2a1a"))


static func sternenhimmel(c: CanvasItem, g: Vector2) -> void:
	verlauf(c, Rect2(Vector2.ZERO, g), Color("120f3a"), Color("6a4a9a"))
	for i in 130:
		Maler.stern(c, Vector2(fposmod(i * 0.7549, 1.0) * g.x, fposmod(i * 0.5698, 1.0) * g.y * 0.9), 2.0 + i % 5, Color(1, 1, 0.85, 0.35 + 0.12 * (i % 5)), i)
	for i in 9:
		Maler.weich(c, Vector2(g.x * i / 8.0, g.y + 10), Vector2(190, 120), Color(0.85, 0.8, 1, 0.55))


# Bei Oma: gemütliche Küche mit Kuchen
static func bei_oma(c: CanvasItem, g: Vector2, boden: float, stunde: float) -> void:
	zimmer(c, g, boden, stunde, "punkte", "karo", {})
