extends RefCounted
# DER AUFSTIEG: Auftragsliste, Werkstatt (einkaufen und umziehen) und das Ergebnis vom Nähen. "a" ist immer das Atelier (atelier.gd).

const UI := preload("res://ui.gd")
const Maler := preload("res://maler.gd")
const Auftraege := preload("res://auftraege.gd")
const Maschinen := preload("res://maschinen.gd")
const Raum := preload("res://dachkammer.gd")
const Haeuser := preload("res://haeuser.gd")


# Taler: eine Goldmünze mit Z und die Zahl daneben
static func taler(eltern: Node, r: Rect2, zahl: int, farbe: Color, gross := 32) -> void:
	UI.bild(eltern, r, func(c):
		var m := Vector2(gross * 0.62, r.size.y / 2.0)
		Maler.scheibe(c, m + Vector2(1, 2), gross * 0.56, Color(0, 0, 0, 0.35))
		Maler.scheibe(c, m, gross * 0.55, Color("a87a24"))
		Maler.scheibe(c, m, gross * 0.47, Color("e8c260"))
		UI.text(c, m + Vector2(0, gross * 0.24), "Z", int(gross * 0.74), Color("8a5e14"), gross, UI.kursiv)
		UI.text(c, Vector2(gross * 1.35, r.size.y / 2.0 + gross * 0.33), str(zahl), gross, farbe))


static func stern(c: CanvasItem, m: Vector2, r: float, an: bool) -> void:   # ein gestickter Stern
	var p := PackedVector2Array()
	for i in 10:
		p.append(m + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * (r if i % 2 == 0 else r * 0.44))
	if an:
		c.draw_colored_polygon(p, Color("d8a63c"))
		for i in 5:
			c.draw_line(m, p[i * 2], Color("f2d27c"), r * 0.09, true)
	p.append(p[0])
	c.draw_polyline(p, Color("8a6420") if an else Color("b3a591"), maxf(r * 0.08, 1.5), true)


# ---------- Alle Aufträge ----------

static func auftraege(a) -> void:
	a._seite("auftraege", Rect2(Vector2.ZERO, Vector2(10, 10)))
	a.rahmen.visible = false
	var g: Vector2 = a.g
	var blatt: Control = a.blatt
	UI.bild(blatt, Rect2(Vector2.ZERO, g), func(c): c.draw_rect(Rect2(Vector2.ZERO, g), Color("efe8dc")))
	UI.schild(blatt, "Aufträge", Rect2(170, 22, g.x - 340, 76), 62, UI.TINTE, UI.kursiv)
	UI.knopf(blatt, "Zurück", Rect2(20, 24, 140, 52), "linie", 18, a.start)
	taler(blatt, Rect2(g.x - 150, 24, 140, 52), Spiel.stand["taler"], UI.TINTE)
	var rolle := ScrollContainer.new()
	rolle.position = Vector2(0, 112)
	rolle.size = g - Vector2(0, 112)
	rolle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	blatt.add_child(rolle)
	var feld := Control.new()
	feld.mouse_filter = Control.MOUSE_FILTER_PASS
	rolle.add_child(feld)
	var pro := 1 if g.y > g.x else 2
	var b := (g.x - 48.0 - (pro - 1) * 16.0) / pro
	var y := 6.0
	var hin := 0.0
	var offen: String = Auftraege.naechster(Spiel.stand).get("id", "")
	for ort in Auftraege.ORTE.size():
		var da: bool = ort <= int(Spiel.stand["werkstatt"])
		UI.schild(feld, Spiel.eigen(Auftraege.ORTE[ort]["name"]), Rect2(26, y, g.x - 60, 44), 30, UI.ROT if da else UI.TINTE, UI.kursiv, HORIZONTAL_ALIGNMENT_LEFT)
		y += 48.0
		if not da:   # Hier war Romy noch nicht
			UI.bild(feld, Rect2(24, y, g.x - 48, 84), func(c):
				c.draw_rect(Rect2(Vector2.ZERO, c.size), UI.LINIE, false, 1.5)
				var m := Vector2(48, 44)
				c.draw_arc(m + Vector2(0, -6), 11, PI, TAU, 16, UI.GRAU, 4.0, true)
				c.draw_rect(Rect2(m + Vector2(-16, -6), Vector2(32, 25)), UI.GRAU)
				var t := "Nach dem Umzug warten hier neue Briefe."
				UI.text(c, Vector2(84, 52), t, UI.passend(UI.kursiv, t, c.size.x - 100.0, 26), Color("6a6158"), 0.0, UI.kursiv))
			y += 104.0
			continue
		var liste: Array = Auftraege.von_hier(ort)
		for i in liste.size():
			var auf: Dictionary = liste[i]
			var r := Rect2(24 + (i % pro) * (b + 16), y + int(i / float(pro)) * 146.0, b, 134)
			if auf["id"] == offen:
				hin = maxf(r.position.y - 60.0, 0.0)
			_brief_karte(a, feld, r, auf, auf["id"] == offen)
		y += ceilf(liste.size() / float(pro)) * 146.0 + 14.0
	feld.custom_minimum_size = Vector2(g.x - 4, y + 20)
	rolle.set_deferred("scroll_vertical", int(hin))


static func _brief_karte(a, eltern: Control, r: Rect2, auf: Dictionary, dran: bool) -> void:
	var sterne := int(Spiel.stand["sterne"].get(auf["id"], 0))
	var k := Button.new()
	k.flat = true
	k.position = r.position
	k.size = r.size
	k.mouse_filter = Control.MOUSE_FILTER_PASS
	k.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	UI.bild(k, Rect2(Vector2.ZERO, r.size), func(c):
		c.draw_rect(Rect2(Vector2(4, 6), r.size), Color(0, 0, 0, 0.14))
		c.draw_rect(Rect2(Vector2.ZERO, r.size), Color("fffdf8"))
		c.draw_rect(Rect2(Vector2.ZERO, r.size).grow(-1), UI.ROT if dran else UI.LINIE, false, 3.0 if dran else 1.5)
		umschlag(c, Rect2(16, 23, 136, 88), auf)
		var x := 172.0
		var w := r.size.x - x - 20.0
		UI.text(c, Vector2(x, 38), auf["wer"].to_upper(), UI.passend(UI.gesperrt(2), auf["wer"].to_upper(), w - 70.0, 19), UI.TINTE, 0.0, UI.gesperrt(2))
		UI.text(c, Vector2(x, 76), auf["titel"], UI.passend(UI.kursiv, auf["titel"], w, 33), UI.TINTE, 0.0, UI.kursiv)
		if sterne > 0:
			for i in 3:
				stern(c, Vector2(x + 16 + i * 34, 106), 14, i < sterne)
			UI.text(c, Vector2(x + 116, 113), "Fertig", 23, Color("2f6a4a"), 0.0, UI.kursiv)
		else:
			UI.text(c, Vector2(x, 113), "%d Taler" % auf["taler"], 25, Color("8a5e14"))
			if dran:
				UI.text(c, Vector2(r.size.x - 74, 113), "Öffnen", 26, UI.ROT, 120.0, UI.kursiv))
	k.pressed.connect(func(): a.zeige_brief(auf))
	eltern.add_child(k)


static func umschlag(c: CanvasItem, r: Rect2, auf: Dictionary) -> void:   # auch groß auf der Brief-Seite
	var f := Color(auf["papier"])
	var u := r.size
	var o := r.position
	var d := u.x / 620.0
	c.draw_rect(Rect2(o + Vector2(8, 14) * maxf(d, 0.4), u), Color(0, 0, 0, 0.4))
	c.draw_polygon(PackedVector2Array([o, o + Vector2(u.x, 0), o + u, o + Vector2(0, u.y)]), PackedColorArray([f, f, f.darkened(0.4), f.darkened(0.4)]))
	var linie := f.lightened(0.25) if f.get_luminance() < 0.4 else f.darkened(0.3)
	c.draw_polyline(PackedVector2Array([o + Vector2(0, u.y), o + u * Vector2(0.42, 0.46), o + u * Vector2(0.58, 0.46), o + u]), Color(linie, 0.6), maxf(2.0 * d, 1.0), true)
	c.draw_colored_polygon(PackedVector2Array([o, o + Vector2(u.x, 0), o + u * Vector2(0.54, 0.58), o + u * Vector2(0.46, 0.58)]), f.lightened(0.08))
	c.draw_polyline(PackedVector2Array([o, o + u * Vector2(0.46, 0.58), o + u * Vector2(0.54, 0.58), o + Vector2(u.x, 0)]), Color(0, 0, 0, 0.45), maxf(3.0 * d, 1.2), true)
	siegel(c, o + u * Vector2(0.5, 0.55), u.x * 0.085 * (1.35 if u.x < 200.0 else 1.0), auf)


static func siegel(c: CanvasItem, m: Vector2, r: float, auf: Dictionary) -> void:
	var f := Color(auf["farbe"])
	var p := PackedVector2Array()
	for i in 28:
		p.append(m + Vector2.from_angle(i * TAU / 28.0) * r * (1.0 + 0.07 * sin(i * 2.7)))
	c.draw_colored_polygon(p, f.darkened(0.2))
	c.draw_circle(m, r * 0.74, f)
	c.draw_arc(m, r * 0.74, PI * 0.9, PI * 1.7, 20, f.lightened(0.55), maxf(r * 0.06, 1.0), true)
	UI.text(c, m + Vector2(0, r * 0.36), auf["siegel"], int(r * 1.0), f.darkened(0.55), r * 2.0, UI.kursiv)


# ---------- Die Werkstatt: einkaufen, umziehen ----------

static func werkstatt(a) -> void:
	var g: Vector2 = a.g
	var h := g.y > g.x
	var st: Dictionary = Spiel.stand
	var ort := int(st["werkstatt"])
	var hoehe := 690.0
	var feld := Rect2(0, g.y - hoehe, g.x, hoehe) if h else Rect2(g.x - 640, 0, 640, g.y)
	a._seite("werkstatt", Rect2(0, 60, g.x, g.y - hoehe - 40) if h else Rect2(0, 0, g.x - 640, g.y))
	a.seitlich = -0.05 if h else 0.0
	a.dreht_selbst = 0.3
	a.blick_soll = {"y": 0.94, "hoch": 2.2}
	a.zeige_letztes()
	var blatt: Control = a.blatt
	UI.knopf(blatt, "Zurück", Rect2(16, 16, 140, 52), "hell", 18, a.start)
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", UI.flach(UI.PAPIER))
	p.position = feld.position
	p.size = feld.size
	blatt.add_child(p)
	var b := feld.size.x
	UI.schild(p, Spiel.eigen(Auftraege.ORTE[ort]["name"]), Rect2(26, 12, b - 190, 58), 42, UI.TINTE, UI.kursiv, HORIZONTAL_ALIGNMENT_LEFT)
	taler(p, Rect2(b - 156, 14, 150, 52), st["taler"], UI.TINTE, 34)
	# Romys Können
	var stufe: int = Auftraege.stufe(st["erfahrung"])
	UI.bild(p, Rect2(26, 74, b - 52, 56), func(c):
		var bis: int = Auftraege.STUFEN[mini(stufe + 1, 5)][1]
		var von: int = Auftraege.STUFEN[stufe][1]
		UI.text(c, Vector2(0, 24), Spiel.eigen("{wer} ist ") + Auftraege.STUFEN[stufe][0], 25, UI.TINTE)
		var ziel := "Nächste Stufe: " + str(Auftraege.STUFEN[stufe + 1][0]) if stufe < 5 else "Besser geht es nicht"
		var w := UI.schrift.get_string_size(ziel, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
		UI.text(c, Vector2(c.size.x - w, 24), ziel, 21, Color("6a6158"))
		c.draw_line(Vector2(0, 42), Vector2(c.size.x, 42), UI.LINIE, 7.0)
		c.draw_line(Vector2(0, 42), Vector2(c.size.x * (1.0 if bis == von else clampf(float(st["erfahrung"] - von) / (bis - von), 0.0, 1.0)), 42), UI.GOLD, 7.0))
	# Drei Angebote
	var kh := (feld.size.y - 152.0) / 3.0
	var y := 140.0
	for was in ["maschine", "lampe", "werkstatt"]:
		_angebot(a, p, Rect2(20, y, b - 40, kh - 10.0), was)
		y += kh


static func _angebot(a, p: Control, r: Rect2, was: String) -> void:
	var liste: Array = {"maschine": Maschinen.MASCHINEN, "lampe": Maschinen.LAMPEN, "werkstatt": Auftraege.ORTE}[was]
	var jetzt := int(Spiel.stand[was])
	var voll := jetzt >= liste.size() - 1
	var nr := jetzt if voll else jetzt + 1
	var d: Dictionary = liste[nr]
	var bb := r.size.y - 20.0
	UI.bild(p, r, func(c):
		c.draw_rect(Rect2(Vector2.ZERO, r.size), Color("fffdf8"))
		c.draw_rect(Rect2(Vector2.ZERO, r.size).grow(-1), UI.LINIE, false, 1.5))
	var bild := UI.bild(p, Rect2(r.position + Vector2(10, 10), Vector2(bb * 1.18, bb)), _male_angebot.bind(was, nr))
	bild.clip_contents = true
	var x := r.position.x + bb * 1.18 + 28.0
	var w := r.end.x - x - 16.0
	UI.schild(p, Spiel.eigen(d["name"]), Rect2(x, r.position.y + 10, w, 40), 31, UI.TINTE, UI.kursiv, HORIZONTAL_ALIGNMENT_LEFT)
	UI.schild(p, d["text"], Rect2(x, r.position.y + 50, w, 30), 21, Color("5a5048"), null, HORIZONTAL_ALIGNMENT_LEFT)
	var kr := Rect2(x, r.end.y - 72, w, 58)
	if voll:
		UI.schild(p, "Gehört dir!", kr, 27, Color("2f6a4a"), UI.kursiv, HORIZONTAL_ALIGNMENT_LEFT)
		return
	var fehlt: int = d["preis"] - int(Spiel.stand["taler"])
	if was == "werkstatt" and not Auftraege.darf_umziehen(Spiel.stand):
		var hier: Array = Auftraege.von_hier(jetzt)
		var ist := hier.filter(func(q): return Spiel.stand["sterne"].has(q["id"])).size()
		UI.knopf(p, "Erst alle Aufträge (%d von %d)" % [ist, hier.size()], kr, "linie", 19, a.auftraege)
	elif fehlt > 0:
		UI.knopf(p, "%d Taler, dir fehlen %d" % [d["preis"], fehlt], kr, "linie", 19, func():
			a._hinweis("Näh noch einen Auftrag oder entwirf frei, dann reicht es."))
	else:
		UI.knopf(p, ("Umziehen" if was == "werkstatt" else "Kaufen") + " für %d Taler" % d["preis"], kr, "rot", 21, func(): _kaufe(a, was, nr, d))


static func _kaufe(a, was: String, nr: int, d: Dictionary) -> void:
	Spiel.stand["taler"] -= d["preis"]
	Spiel.stand[was] = nr
	Spiel.speichere()
	Spiel.ton("taler")
	a._hintergrund(a.ort_bild(), true)
	if was == "werkstatt":
		a.umzug()
	else:
		werkstatt(a)
		a._hinweis("%s ist da!" % d["name"])


static func _male_angebot(c: Control, was: String, nr: int) -> void:
	var g := c.size
	match was:
		"maschine":
			Raum.kasten(c, Rect2(Vector2.ZERO, g), Color("e9dcc6"), Color("cdb998"))
			Raum.kasten(c, Rect2(0, g.y * 0.80, g.x, g.y * 0.2), Color("9a6a40"), Color("5a3820"))
			Maler.weich(c, g * Vector2(0.45, 0.4), g * 0.6, Color(1, 1, 1, 0.5))
			Maschinen.seite(c, g * Vector2(0.49, 0.84), g.x / 245.0, nr)
		"lampe":
			Raum.kasten(c, Rect2(Vector2.ZERO, g), Color("2a2230"), Color("4a3a40"))
			var weit: float = [0.45, 0.75, 1.15][nr]
			var o := g * Vector2(0.5, 0.36)
			Maler.weich(c, o + Vector2(0, g.y * 0.2), g * weit, Color(1, 0.85, 0.55, 0.75))
			var s := g.y / 150.0
			if nr < 2:
				c.draw_line(Vector2(o.x, 0), o, Color("17110f"), 3.0 * s)
				c.draw_colored_polygon(PackedVector2Array([o + Vector2(-10, -8) * s, o + Vector2(10, -8) * s, o + Vector2(38, 26) * s, o + Vector2(-38, 26) * s]), Color("1f4238") if nr == 0 else Color("c49a44"))
				Maler.oval(c, o + Vector2(0, 26) * s, Vector2(37, 7) * s, Color("fff1c4"))
			else:
				for d: float in [-1.0, 1.0]:
					var q := o + Vector2(d * 42, 4) * s
					c.draw_line(q, Vector2(q.x + d * 14 * s, g.y), Color("17110f"), 3.0 * s, true)
					c.draw_set_transform(q, d * 0.35)
					c.draw_rect(Rect2(Vector2(-22, -17) * s, Vector2(44, 34) * s), Color("17110f"))
					c.draw_rect(Rect2(Vector2(-18, -13) * s, Vector2(36, 26) * s), Color("fff8e4"))
					c.draw_set_transform(Vector2.ZERO)
		"werkstatt":   # ein Blick hinein
			var groesse := Vector2(1280, 720)
			var s := maxf(g.x / groesse.x, g.y / groesse.y)
			Maler.vergroessere(c)
			if c.has_meta("blick"):
				c.draw_texture_rect(c.get_meta("blick").get_texture(), Rect2((g - groesse * s) / 2.0, groesse * s), false)
			else:
				var v: SubViewport = preload("res://kino.gd").leinwand(c, groesse, 0.5, func(q):
					male_ort(q, groesse, nr, int(Spiel.stand["maschine"])))
				c.set_meta("blick", v)
				c.queue_redraw.call_deferred()


static func male_ort(c: CanvasItem, g: Vector2, ort: int, maschine: int) -> void:
	match ort:
		0: Raum.male(c, g)
		1: Haeuser.laden(c, g, maschine)
		2: Haeuser.salon(c, g, maschine)
		3: Haeuser.modehaus(c, g, maschine)


# Einzug in die neue Werkstatt: Vorhang auf, Goldpailletten
static func umzug(a) -> void:
	var g: Vector2 = a.g
	a._seite("umzug", Rect2(Vector2.ZERO, Vector2(10, 10)))
	a.rahmen.visible = false
	var ort := int(Spiel.stand["werkstatt"])
	var ab: float = a.uhr
	var flitter := []
	for i in 80:
		flitter.append([Vector2(randf() * g.x, randf_range(-g.y, 0)), randf_range(60, 190), randf() * TAU, randf_range(4, 10)])
	var bild := UI.bild(a.blatt, Rect2(Vector2.ZERO, g), func(c):
		var t: float = a.uhr - ab
		for f in flitter:
			var y := fposmod(f[0].y + f[1] * t, g.y + 40.0) - 20.0
			c.draw_rect(Rect2(f[0].x + sin(t + f[2]) * 24.0, y, f[3], f[3] * absf(sin(t * 4.0 + f[2]))), Color(1, 0.84, 0.45, 0.9))
		var auf := clampf((t - 0.4) / 1.3, 0.0, 1.0)   # Vorhang
		auf = auf * auf * (3.0 - 2.0 * auf)
		for d: float in [-1.0, 1.0]:
			var kante := g.x / 2.0 + d * auf * (g.x / 2.0 + 60.0)
			for i in 9:
				var b := g.x / 14.0
				var x := kante + d * i * b
				Raum.vier(c, Vector2(x, 0), Vector2(x + d * b, 0), Vector2(x + d * b, g.y), Vector2(x, g.y), Color("5a1422"), Color("9a2a3c"), Color("5a1422"), Color("3a0a14"))
		var sicht := clampf((t - 1.3) * 2.0, 0.0, 1.0)
		var m := Vector2(g.x / 2.0, g.y * 0.44)
		c.draw_rect(Rect2(0, m.y - 110, g.x, 196), Color(0.05, 0.03, 0.05, 0.66 * sicht))
		UI.text(c, m + Vector2(0, -52), "WILLKOMMEN!", 26, Color(UI.PAPIER, sicht), g.x - 60, UI.gesperrt(8))
		UI.text(c, m + Vector2(0, 12), Spiel.eigen(Auftraege.ORTE[ort]["name"]), 68, Color("ffe3a0") * Color(1, 1, 1, sicht), g.x - 60, UI.kursiv)
		UI.text(c, m + Vector2(0, 58), Auftraege.ORTE[ort]["text"], 28, Color(UI.PAPIER, sicht), g.x - 60, UI.kursiv))
	bild.set_meta("lebt", true)
	Spiel.ton("umzug")
	UI.knopf(a.blatt, "Neue Aufträge ansehen", Rect2(g.x / 2.0 - 230, g.y - (190 if g.y > g.x else 110), 460, 76), "rot", 24, a.auftraege)


# ---------- Wie gut war die Naht? ----------

static func bilanz(a) -> void:
	var g: Vector2 = a.g
	var e: Dictionary = a.ergebnis
	var h := g.y > g.x
	a._seite("bilanz", Rect2(Vector2.ZERO, Vector2(10, 10)))
	a.rahmen.visible = false
	var blatt: Control = a.blatt
	UI.bild(blatt, Rect2(Vector2.ZERO, g), func(c): c.draw_rect(Rect2(Vector2.ZERO, g), Color(0.03, 0.02, 0.03, 0.70)))
	var karte := Vector2(minf(g.x - 40.0, 640.0), 1080.0) if h else Vector2(1080, 640)
	var o := ((g - karte) / 2.0).floor()
	UI.bild(blatt, Rect2(o, karte), func(c):
		c.draw_rect(Rect2(Vector2(10, 14), karte), Color(0, 0, 0, 0.45))
		c.draw_rect(Rect2(Vector2.ZERO, karte), UI.PAPIER)
		c.draw_rect(Rect2(Vector2(14, 14), karte - Vector2(28, 28)), UI.LINIE, false, 1.5))
	var b := karte.x - 80.0 if h else 460.0
	var x := o.x + 40.0
	var y := o.y + 34.0
	UI.schild(blatt, ["Hält!", "Schöne Arbeit!", "Eine Meisternaht!"][int(e["sterne"]) - 1], Rect2(x, y, b, 70), 56, UI.TINTE, UI.kursiv)
	var ab: float = a.uhr
	var sterne := UI.bild(blatt, Rect2(x, y + 74, b, 110), func(c):
		for i in 3:
			var t := clampf((a.uhr - ab - 0.25 - i * 0.35) * 4.0, 0.0, 1.0)
			stern(c, Vector2(b / 2.0 + (i - 1) * 104, 56), 42, false)
			if i < int(e["sterne"]) and t > 0.0:
				stern(c, Vector2(b / 2.0 + (i - 1) * 104, 56), 42.0 * (1.0 + 0.5 * sin(t * PI)) * t, true))
	sterne.set_meta("lebt", true)
	y += 196.0
	UI.schild(blatt, "%d Punkte" % e["punkte"], Rect2(x, y, b, 48), 40, UI.TINTE)
	var satz := "Dein neuer Rekord!" if e.get("rekord", false) else "Dein Rekord: %d" % Spiel.stand["rekord"]
	UI.schild(blatt, satz, Rect2(x, y + 46, b, 36), 25, UI.ROT if e.get("rekord", false) else Color("6a6158"), UI.kursiv)
	y += 98.0
	var auf: bool = e.get("aufgestiegen", false)
	var stufe: int = Auftraege.stufe(Spiel.stand["erfahrung"])
	UI.bild(blatt, Rect2(x, y, b, 74), func(c):
		var von: int = Auftraege.STUFEN[stufe][1]
		var bis: int = Auftraege.STUFEN[mini(stufe + 1, 5)][1]
		UI.text(c, Vector2(b / 2.0, 26), Spiel.eigen("{wer} ist jetzt %s!" if auf else "{wer} ist %s") % Auftraege.STUFEN[stufe][0], 27, UI.ROT if auf else UI.TINTE, b, UI.kursiv)
		c.draw_line(Vector2(30, 52), Vector2(b - 30, 52), UI.LINIE, 9.0)
		c.draw_line(Vector2(30, 52), Vector2(30 + (b - 60) * (1.0 if bis == von else clampf(float(Spiel.stand["erfahrung"] - von) / (bis - von), 0.0, 1.0)), 52), UI.GOLD, 9.0))
	y += 88.0
	var kn := Rect2(x, o.y + karte.y - 118, b, 78)
	UI.knopf(blatt, "Auf den Laufsteg", kn, "rot", 26, a.enthuellung)
	if not h:
		UI.knopf(blatt, "Noch einmal nähen", Rect2(x, kn.position.y - 58, b, 48), "text", 25, a.naehspiel)
	# Bestenliste
	var lx := x if h else o.x + 560.0
	var lb := b if h else karte.x - 600.0
	var ly := y + 10.0 if h else o.y + 40.0
	var lh := kn.position.y - ly - (74.0 if h else -78.0)
	if h:
		UI.knopf(blatt, "Noch einmal nähen", Rect2(x, kn.position.y - 60, b, 48), "text", 25, a.naehspiel)
	var tafel := UI.bild(blatt, Rect2(lx, ly, lb, lh), func(c): _male_liste(c, a))
	var melde := func():
		if e["punkte"] > 0 and not e.get("gemeldet", false):
			e["gemeldet"] = true
			Bestenliste.melde(Spiel.mein_name, e["punkte"], func(antwort):
				if is_instance_valid(tafel):
					if not antwort.has("fehler"):
						tafel.set_meta("antwort", antwort)
					tafel.set_meta("fehlt", antwort.has("fehler"))
					tafel.queue_redraw())
	if Spiel.name_fest:
		melde.call()
		if e.get("gemeldet", false) and not Bestenliste.listen.get("", {}).is_empty():
			tafel.set_meta("antwort", Bestenliste.listen[""])
	else:
		var f := UI.eingabe(blatt, Rect2(lx, ly + lh - 62, lb - 170, 58), "", "Dein Name", 12, 28)
		var kopf := [null]
		kopf[0] = UI.knopf(blatt, "Eintragen", Rect2(lx + lb - 158, ly + lh - 62, 158, 58), "voll", 18, func():
			if f.text.strip_edges().is_empty():
				f.grab_focus()
				return
			Spiel.name_fest = true
			Spiel.nenne(f.text.strip_edges())
			Spiel.speichere()
			f.queue_free()
			kopf[0].queue_free()
			melde.call())
		Bestenliste.neu.connect(tafel.queue_redraw.unbind(1))
		Bestenliste.hole()


static func _male_liste(c: Control, a) -> void:
	var b := c.size.x
	UI.text(c, Vector2(b / 2.0, 34), "Die besten Nähte", 32, UI.TINTE, b, UI.kursiv)
	c.draw_line(Vector2(0, 50), Vector2(b, 50), UI.TINTE, 1.5)
	var antwort: Dictionary = c.get_meta("antwort", Bestenliste.listen.get("", {}))
	var liste: Array = antwort.get("liste", [])
	if liste.is_empty():
		UI.text(c, Vector2(b / 2.0, 100), ("Die Liste ist gerade nicht erreichbar." if c.get_meta("fehlt", false) else "Die Liste kommt gleich ...") if antwort.is_empty() else "Noch niemand. Du bist die Nummer eins!", 24, Color("6a6158"), b, UI.kursiv)
		return
	var platz := int(antwort.get("platz", Bestenliste.meiner(Spiel.mein_name).get("platz", 0)))
	var passt := maxi(int((c.size.y - 66.0 - (0.0 if Spiel.name_fest else 70.0)) / 42.0), 3)
	var zeilen := range(mini(passt, liste.size()))
	if platz > passt:   # die ersten und ich
		zeilen[-1] = platz - 1
	for n in zeilen.size():
		var i: int = zeilen[n]
		if i >= liste.size():
			continue
		var y := 62.0 + n * 42.0
		var ich: bool = i + 1 == platz
		if ich:
			c.draw_rect(Rect2(0, y, b, 40), Color("f0dcae"))
		UI.text(c, Vector2(14, y + 29), "%d." % (i + 1), 25, UI.ROT if i == 0 else UI.TINTE)
		var p := str(int(liste[i]["punkte"]))
		var pb := UI.schrift.get_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		UI.text(c, Vector2(58, y + 29), str(liste[i]["name"]), UI.passend(UI.schrift, str(liste[i]["name"]), b - pb - 90.0, 26), UI.TINTE)
		UI.text(c, Vector2(b - 12 - pb, y + 29), p, 26, UI.TINTE)
