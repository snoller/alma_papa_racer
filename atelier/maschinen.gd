extends RefCounted
# ROMYS NÄHMASCHINEN: Je besser, desto ruhiger und schneller. Und so sehen sie aus, von der Seite und von oben.

const Maler := preload("res://maler.gd")
const UI := preload("res://ui.gd")

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
#  tempo: so schnell läuft der Stoff, wackel: so sehr rattert die Nadel, rutsch: so sehr verrutscht der Stoff
# ================================================================
const MASCHINEN := [
	{"name": "Omas Tretmaschine", "text": "Rattert und wackelt, aber sie näht.", "preis": 0, "tempo": 235.0, "wackel": 5.0, "rutsch": 1.0},
	{"name": "Die Flinke", "text": "Mit Strom statt mit den Füßen: schneller und ruhiger.", "preis": 160, "tempo": 290.0, "wackel": 2.6, "rutsch": 0.72},
	{"name": "Primadonna", "text": "Ihr Lichtstrahl zeigt genau, wohin die Nadel läuft.", "preis": 420, "tempo": 340.0, "wackel": 1.2, "rutsch": 0.5},
	{"name": "Goldene Libelle", "text": "Leise wie ein Flügelschlag. Es gibt nur eine davon.", "preis": 900, "tempo": 395.0, "wackel": 0.4, "rutsch": 0.3}]
# weit: so weit sieht man die Linie im Lampenlicht
const LAMPEN := [
	{"name": "Alte Funzel", "text": "Man sieht gerade so die Nadel.", "preis": 0, "weit": 330.0, "dunkel": 0.80},
	{"name": "Helle Lampe", "text": "Zeigt viel mehr von der Kreidelinie.", "preis": 70, "weit": 480.0, "dunkel": 0.62},
	{"name": "Studiolicht", "text": "Hell wie am Tag, bis in jede Ecke.", "preis": 260, "weit": 800.0, "dunkel": 0.30}]
# ================================================================

const LACK := [Color("1b1a20"), Color("6fae9e"), Color("f2eee8"), Color("191417")]
const DUNKLER := [Color("0c0b0f"), Color("3f7468"), Color("b9b2ab"), Color("070506")]
const ZIER := [Color("c89a3c"), Color("f4efe2"), Color("a3121f"), Color("e6bf62")]


# Von oben, die Nadel steht bei o. Der Arm kommt von rechts, damit man die Linie immer sieht
static func oben(c: CanvasItem, o: Vector2, nr: int, stich: float, rechts: float, tempo: float) -> void:
	var lack: Color = LACK[nr]
	var dunkel: Color = DUNKLER[nr]
	var zier: Color = ZIER[nr]
	# Schatten auf dem Stoff
	c.draw_colored_polygon(PackedVector2Array([o + Vector2(30, -34), o + Vector2(70, -58), Vector2(rechts, o.y - 66), Vector2(rechts, o.y + 104), o + Vector2(70, 98), o + Vector2(34, 74)]), Color(0, 0, 0, 0.30))
	# Füßchen: zwei Zehen links und rechts der Nadel
	var stahl := Color("cfd5e2") if nr < 3 else Color("f0d28a")
	for d: float in [-1.0, 1.0]:
		var p := PackedVector2Array([o + Vector2(d * 7, -30), o + Vector2(d * 19, -34), o + Vector2(d * 22, 18), o + Vector2(d * 7, 20)])
		c.draw_colored_polygon(p, stahl.darkened(0.12 if d > 0.0 else 0.0))
		c.draw_line(p[0], p[3], stahl.darkened(0.5), 1.5, true)
		c.draw_line(p[1], p[2], stahl.lightened(0.5), 1.5, true)
	c.draw_rect(Rect2(o + Vector2(-22, 12), Vector2(80, 12)), stahl.darkened(0.2))
	c.draw_line(o + Vector2(-22, 13), o + Vector2(58, 13), Color(1, 1, 1, 0.7), 2.0)
	# Arm
	var arm := PackedVector2Array()
	for i in 9:
		arm.append(o + Vector2(84, 6) + Vector2.from_angle(PI * 1.5 - PI * i / 8.0) * Vector2(44, 62))
	arm.append(Vector2(rechts, o.y + 74))
	arm.append(Vector2(rechts, o.y - 62))
	var farben := PackedColorArray()
	for q in arm:
		farben.append(lack.lerp(dunkel, clampf((q.y - o.y + 40.0) / 110.0, 0.0, 1.0)))
	c.draw_polygon(arm, farben)
	c.draw_line(o + Vector2(80, -48), Vector2(rechts, o.y - 54), Color(1, 1, 1, 0.42 if nr != 2 else 0.9), 5.0, true)
	c.draw_line(o + Vector2(84, 52), Vector2(rechts, o.y + 60), Color(0, 0, 0, 0.25), 6.0, true)
	match nr:
		0:
			for i in 9:   # goldene Ranken
				var m := o + Vector2(120 + i * 58.0, 6)
				if m.x < rechts + 30.0:
					var d := 1.0 if i % 2 == 0 else -1.0
					c.draw_arc(m, 15.0, 0.0, PI * d * 1.5, 18, zier, 3.0, true)
					c.draw_arc(m + Vector2(22, 8 * d), 8.0, 0.0, -PI * d * 1.4, 12, zier, 2.5, true)
					Maler.scheibe(c, m, 3.6, Color("e8cb80"))
			c.draw_line(o + Vector2(92, -34), Vector2(rechts, o.y - 38), zier, 2.0, true)
			c.draw_line(o + Vector2(92, 44), Vector2(rechts, o.y + 48), zier, 2.0, true)
		1:
			c.draw_line(o + Vector2(98, 22), Vector2(rechts, o.y + 24), zier, 14.0, true)
			c.draw_line(o + Vector2(98, 38), Vector2(rechts, o.y + 41), Color("e88a7a"), 5.0, true)
			UI.text(c, o + Vector2(150, -4), "Flinke", 44, zier, 0.0, UI.kursiv)
			Maler.scheibe(c, o + Vector2(110, -14), 13, Color("e88a7a"))
			Maler.scheibe(c, o + Vector2(107, -17), 5, Color(1, 1, 1, 0.7))
		2:
			c.draw_rect(Rect2(o + Vector2(112, -26), Vector2(150, 58)), Color("1c2430"))
			for i in 14:   # kleines Display mit Stichbild
				var h := sin(i * 0.9 + stich * 3.0) * 13.0 * tempo
				c.draw_line(o + Vector2(124 + i * 9.6, 3 - h), o + Vector2(124 + i * 9.6, 3 + h + 2.0), Color("ff6a7a"), 4.0)
			UI.text(c, o + Vector2(286, 18), "PRIMADONNA", 26, zier, 0.0, UI.gesperrt(4))
			c.draw_line(o + Vector2(0, -34), o + Vector2(0, -430), Color(1, 0.15, 0.25, 0.42), 3.0, true)   # Leuchtstrahl
			c.draw_line(o + Vector2(0, -34), o + Vector2(0, -430), Color(1, 0.5, 0.55, 0.14), 13.0, true)
		3:
			for d: float in [-1.0, 1.0]:   # Libellenflügel
				for k in 2:
					var a := o + Vector2(196, 6)
					var e := Vector2.from_angle(d * (0.42 + k * 0.55) - (PI if k == 1 else 0.0) * 0.0 + (0.0 if d > 0 else 0.0)) * Vector2(112 - k * 26, 60)
					var q := e.orthogonal() * 0.16
					c.draw_colored_polygon(PackedVector2Array([a, a + e * 0.5 + q, a + e, a + e * 0.5 - q]), Color(zier, 0.55 + 0.2 * sin(stich * 5.0 + k)))
			c.draw_line(o + Vector2(108, 6), o + Vector2(286, 6), zier, 7.0, true)
			Maler.scheibe(c, o + Vector2(106, 6), 11, zier.lightened(0.2))
			c.draw_line(o + Vector2(92, -36), Vector2(rechts, o.y - 40), zier, 3.0, true)
			c.draw_line(o + Vector2(92, 46), Vector2(rechts, o.y + 50), zier, 3.0, true)
			c.draw_line(o + Vector2(0, -34), o + Vector2(0, -520), Color(1, 0.86, 0.45, 0.50), 3.0, true)
			c.draw_line(o + Vector2(0, -34), o + Vector2(0, -520), Color(1, 0.86, 0.45, 0.15), 15.0, true)
	# Nadelhalter und Nadel (sie saust auf und ab, von oben sieht man das an Größe und Glanz)
	var h := 0.5 + 0.5 * sin(stich * TAU)
	c.draw_line(o + Vector2(52, -4), o + Vector2(2, -4), dunkel.lightened(0.15), 13.0, true)
	c.draw_line(o + Vector2(52, -7), o + Vector2(2, -7), Color(1, 1, 1, 0.45), 3.0, true)
	Maler.scheibe(c, o + Vector2(0, -2), 9.0 + h * 3.0, stahl.darkened(0.25))
	Maler.scheibe(c, o + Vector2(-1, -3 - h * 2.0), 5.5 + h * 2.0, stahl.lightened(0.4))
	Maler.scheibe(c, o, 2.2, Color("17120f"))


# Von der Seite auf einem Tisch, o = Tischkante Mitte. Für die Werkstatt und den Laden
static func seite(c: CanvasItem, o: Vector2, s: float, nr: int) -> void:
	var lack: Color = LACK[nr]
	var dunkel: Color = DUNKLER[nr]
	var zier: Color = ZIER[nr]
	Maler.weich(c, o + Vector2(0, 2) * s, Vector2(130, 14) * s, Color(0, 0, 0, 0.45))
	var fuss := Rect2(o + Vector2(-104, -20) * s, Vector2(208, 20) * s)
	c.draw_polygon(PackedVector2Array([fuss.position, fuss.position + Vector2(fuss.size.x, 0), fuss.end, fuss.position + Vector2(0, fuss.size.y)]), PackedColorArray([lack.lightened(0.1), lack, dunkel, dunkel]))
	var arm := PackedVector2Array()
	var rund := nr in [1, 2]
	for e in ([[94, -20], [94, -92], [84, -108], [66, -116], [-66, -116], [-86, -108], [-94, -92], [-94, -62], [-84, -54], [-58, -54], [-50, -66], [-38, -72], [30, -72], [42, -62], [44, -20]] if rund else
			[[74, -20], [70, -84], [46, -102], [-58, -102], [-82, -94], [-92, -62], [-88, -44], [-66, -44], [-60, -66], [-42, -74], [22, -74], [32, -58], [32, -20]]):
		arm.append(o + Vector2(e[0], e[1]) * s)
	var f := PackedColorArray()
	for q in arm:
		f.append(lack.lightened(0.10).lerp(dunkel, clampf((q.y - o.y + 116.0 * s) / (110.0 * s), 0.0, 1.0) * 0.75))
	c.draw_polygon(arm, f)
	c.draw_line(o + Vector2(-66, -106 if rund else -95) * s, o + Vector2(52, -106 if rund else -95) * s, Color(1, 1, 1, 0.5), 4.0 * s, true)
	c.draw_line(o + Vector2(-72, -54 if rund else -44) * s, o + Vector2(-72, -14) * s, Color("d0d6e2"), 4.5 * s, true)   # Nadel
	c.draw_line(o + Vector2(-86, -19) * s, o + Vector2(-58, -19) * s, Color("d0d6e2"), 4.0 * s, true)
	var rad := o + Vector2(98 if rund else 82, -80) * s
	Maler.oval(c, rad, Vector2(12, 26) * s, dunkel)
	Maler.oval(c, rad + Vector2(-3, 0) * s, Vector2(9, 22) * s, zier if nr != 1 else Color("e88a7a"))
	c.draw_line(o + Vector2(18, -112) * s, o + Vector2(18, -134) * s, Color("8a8a94"), 3.0 * s)
	c.draw_rect(Rect2(o + Vector2(9, -138) * s, Vector2(18, 20) * s), Color("a3121f") if nr != 2 else Color("1c3fae"))
	match nr:
		0:
			for i in 6:
				c.draw_arc(o + Vector2(-44 + i * 15, -86) * s, 5.0 * s, 0, TAU, 14, zier, 2.0 * s, true)
		1:
			c.draw_line(o + Vector2(-80, -80) * s, o + Vector2(84, -80) * s, zier, 7.0 * s)
			UI.text(c, o + Vector2(-46, -88) * s, "Flinke", int(20 * s), zier, 0.0, UI.kursiv)
			for i in 2:
				Maler.scheibe(c, o + Vector2(66, -52 + i * 20) * s, 7 * s, Color("e88a7a"))
		2:
			c.draw_rect(Rect2(o + Vector2(50, -100) * s, Vector2(36, 28) * s), Color("1c2430"))
			c.draw_polyline(PackedVector2Array([o + Vector2(54, -86) * s, o + Vector2(61, -93) * s, o + Vector2(68, -80) * s, o + Vector2(75, -92) * s, o + Vector2(82, -86) * s]), Color("ff6a7a"), 2.0 * s, true)
			c.draw_line(o + Vector2(-84, -78) * s, o + Vector2(40, -78) * s, zier, 3.0 * s)
			c.draw_line(o + Vector2(-86, -52) * s, o + Vector2(-86, -20) * s, Color(1, 0.2, 0.3, 0.6), 2.0 * s)
		3:
			c.draw_polyline(PackedVector2Array(Array(arm).slice(1, 8)), zier, 3.0 * s, true)
			var m := o + Vector2(-8, -88) * s
			for d: float in [-1.0, 1.0]:
				for k: float in [-1.0, 1.0]:
					Maler.vergroessere(c, m)
					var e := Vector2(d * 24, k * 9) * s
					c.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, e * 0.6 + Vector2(0, 5 * k) * s, e, e * 0.6 - Vector2(0, 3 * k) * s]), Color(zier, 0.75))
					Maler.vergroessere(c)
			c.draw_line(m + Vector2(-26, 0) * s, m + Vector2(18, 0) * s, zier.lightened(0.2), 3.5 * s, true)
			Maler.scheibe(c, m + Vector2(20, 0) * s, 4.5 * s, zier.lightened(0.3))
			c.draw_line(o + Vector2(-100, -10) * s, o + Vector2(100, -10) * s, zier, 2.5 * s)
