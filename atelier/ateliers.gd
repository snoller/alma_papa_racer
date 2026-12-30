extends RefCounted
# JEDER SEIN EIGENES ATELIER: gründen, umbenennen und wechseln. "a" ist immer das Atelier (atelier.gd).
# Jedes hat einen Namen, eine Farbe, eigene Taler, Aufträge und ein eigenes Lookbook (gespeichert in spiel.gd).

const UI := preload("res://ui.gd")
const Maler := preload("res://maler.gd")
const Auftraege := preload("res://auftraege.gd")
const Aufstieg := preload("res://aufstieg.gd")

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
const FARBEN := ["a3121f", "b0185c", "5a1c56", "1c3fae", "0f5f6e", "0f5a41", "8a4a1c", "1a1512"]   # dunkel genug für helle Schrift
const IDEEN := ["Nadelöhr", "Seidenfaden", "Knopfloch", "Mondschein", "Fingerhut", "Goldkante", "Sternenstich", "Samtpfote", "Zuckerwatte", "Kragenbär"]
const HOECHSTENS := 8
# ================================================================


# Das Ladenschild mit Namen
static func schild(c: CanvasItem, r: Rect2, name: String, wer: String, farbe: Color) -> void:
	c.draw_rect(Rect2(r.position + Vector2(6, 9), r.size), Color(0, 0, 0, 0.30))
	c.draw_rect(r, farbe)
	c.draw_rect(r.grow(-7), Color("e6bf62"), false, 2.0)
	var m := r.get_center()
	UI.text(c, m + Vector2(0, -r.size.y * 0.27), "ATELIER", maxi(int(r.size.y * 0.12), 13), Color(UI.PAPIER, 0.9), r.size.x - 40, UI.gesperrt(6))
	UI.text(c, m + Vector2(0, r.size.y * 0.14), name, int(r.size.y * 0.42), UI.PAPIER, r.size.x - 44, UI.kursiv)
	UI.text(c, m + Vector2(0, r.size.y * 0.35), "von " + wer, maxi(int(r.size.y * 0.15), 15), Color("f0d28a"), r.size.x - 40, UI.kursiv)


# ---------- Alle Ateliers auf diesem Gerät ----------

static func liste(a) -> void:
	a._seite("ateliers", Rect2(Vector2.ZERO, Vector2(10, 10)))
	a.rahmen.visible = false
	var g: Vector2 = a.g
	var h := g.y > g.x
	var blatt: Control = a.blatt
	UI.bild(blatt, Rect2(Vector2.ZERO, g), func(c): c.draw_rect(Rect2(Vector2.ZERO, g), Color("efe8dc")))
	UI.schild(blatt, "Unsere Ateliers", Rect2(176, 22, g.x - 420, 76), 54, UI.TINTE, UI.kursiv)
	UI.knopf(blatt, "Mit Code öffnen", Rect2(g.x - 220, 24, 200, 52), "linie", 18, a.codeeingabe)
	UI.knopf(blatt, "Zurück", Rect2(20, 24, 140, 52), "linie", 18, a.start)
	var rolle := ScrollContainer.new()
	rolle.position = Vector2(0, 118)
	rolle.size = g - Vector2(0, 118)
	rolle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	blatt.add_child(rolle)
	var feld := Control.new()
	feld.mouse_filter = Control.MOUSE_FILTER_PASS
	rolle.add_child(feld)
	var pro := 1 if h else 2
	var b := (g.x - 48.0 - (pro - 1) * 18.0) / pro
	var ids: Array = Spiel.ateliers.keys()
	var hoehe := 262.0
	for i in ids.size() + (1 if ids.size() < HOECHSTENS else 0):
		var o := Vector2(24 + (i % pro) * (b + 18), 8 + int(i / float(pro)) * (hoehe + 16))
		if i == ids.size():
			var n := _karte(feld, Rect2(o, Vector2(b, hoehe)), func(c):
				c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(1, 1, 1, 0.45))
				for k in int((c.size.x + c.size.y) / 13.0):   # gestrichelter Rand wie eine Naht
					var x := k * 26.0
					if x < c.size.x - 14:
						c.draw_line(Vector2(x + 4, 4), Vector2(x + 18, 4), UI.ROT, 3.0)
						c.draw_line(Vector2(x + 4, c.size.y - 4), Vector2(x + 18, c.size.y - 4), UI.ROT, 3.0)
					if x < c.size.y - 14:
						c.draw_line(Vector2(4, x + 4), Vector2(4, x + 18), UI.ROT, 3.0)
						c.draw_line(Vector2(c.size.x - 4, x + 4), Vector2(c.size.x - 4, x + 18), UI.ROT, 3.0)
				var m: Vector2 = c.size / 2.0
				Maler.scheibe(c, m + Vector2(0, -34), 34, UI.ROT)
				c.draw_line(m + Vector2(-15, -34), m + Vector2(15, -34), UI.PAPIER, 6.0)
				c.draw_line(m + Vector2(0, -49), m + Vector2(0, -19), UI.PAPIER, 6.0)
				UI.text(c, m + Vector2(0, 54), "Neues Atelier eröffnen", 36, UI.TINTE, c.size.x - 30, UI.kursiv))
			n.pressed.connect(a.gruenden.bind(""))
			continue
		var id: String = ids[i]
		var at: Dictionary = Spiel.ateliers[id]
		var st: Dictionary = at["stand"]
		var hier := id == Spiel.aktiv
		var k := _karte(feld, Rect2(o, Vector2(b, hoehe)), func(c):
			c.draw_rect(Rect2(Vector2(4, 6), c.size), Color(0, 0, 0, 0.14))
			c.draw_rect(Rect2(Vector2.ZERO, c.size), Color("fffdf8"))
			c.draw_rect(Rect2(Vector2.ZERO, c.size).grow(-1.5), Color(at["farbe"]) if hier else UI.LINIE, false, 4.0 if hier else 1.5)
			schild(c, Rect2(16, 16, c.size.x - 32, 146), at["name"], at["wer"], Color(at["farbe"]))
			var ort: String = Auftraege.ORTE[int(st["werkstatt"])]["name"].replace("{haus}", at["name"])
			UI.text(c, Vector2(22, 200), ort, UI.passend(UI.kursiv, ort, c.size.x - 180.0, 27), UI.TINTE, 0.0, UI.kursiv)
			UI.text(c, Vector2(22, 236), "%d von %d Aufträgen" % [st["sterne"].size(), Auftraege.LISTE.size()], 23, Color("4d443c")))
		Aufstieg.taler(k, Rect2(b - 142, 172, 130, 44), int(st["taler"]), UI.TINTE, 28)
		k.pressed.connect(a.wechsle.bind(id))
		UI.knopf(k, "Ändern", Rect2(b - 142, 210, 126, 44), "text", 25, a.gruenden.bind(id))
		UI.knopf(k, "Code %s" % at["code"] if at.has("code") else "Code anlegen", Rect2(b - 306, 210, 158, 44), "text", 25, func():
			a.gruende_id = id
			a.codeseite())
	feld.custom_minimum_size = Vector2(g.x - 4, 24 + ceilf((ids.size() + 1) / float(pro)) * (hoehe + 16))


static func _karte(eltern: Control, r: Rect2, malen: Callable) -> Button:
	var k := Button.new()
	k.flat = true
	k.position = r.position
	k.size = r.size
	k.mouse_filter = Control.MOUSE_FILTER_PASS
	k.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	UI.bild(k, Rect2(Vector2.ZERO, r.size), malen)
	eltern.add_child(k)
	return k


# ---------- Gründen oder ändern (id leer = neu) ----------

static func gruenden(a) -> void:
	var g: Vector2 = a.g
	var h := g.y > g.x
	var id: String = a.gruende_id
	var neu := id.is_empty()
	var e: Dictionary = a.gruende_werte   # bleibt beim Drehen vom Handy erhalten
	a._seite("gruendung", Rect2(Vector2.ZERO, Vector2(10, 10)))
	a.rahmen.visible = false
	var blatt: Control = a.blatt
	UI.bild(blatt, Rect2(Vector2.ZERO, g), func(c): c.draw_rect(Rect2(Vector2.ZERO, g), Color(0.03, 0.02, 0.03, 0.62)))
	if not Spiel.ateliers.is_empty():
		UI.knopf(blatt, "Zurück", Rect2(20, 20, 140, 52), "hell", 18, a.ateliers)
	if neu:   # vielleicht gibt es auf einem anderen Gerät schon eins
		UI.knopf(blatt, "Ich habe einen Code", Rect2(g.x - 270, 20, 250, 52), "hell", 18, a.codeeingabe)
	var b := minf(g.x - 48.0, 620.0) if h else 540.0
	var x := (g.x - b) / 2.0 if h else 64.0
	var y := 96.0 if h else 92.0
	UI.schild(blatt, "Dein eigenes Atelier" if neu else "Dein Atelier", Rect2(x, y - 6, b, 66), 54, UI.PAPIER, UI.kursiv)
	var sb := b if h else 540.0
	var sr := Rect2(x, y + 76, b, 200) if h else Rect2(g.x - sb - 64.0, 190, sb, 250)
	var tafel := UI.bild(blatt, sr, func(c):
		schild(c, Rect2(Vector2.ZERO, sr.size), e["name"] if not e["name"].strip_edges().is_empty() else "Wie heißt es?", e["wer"] if not e["wer"].strip_edges().is_empty() else "dir", Color(e["farbe"])))
	y = sr.end.y + 26.0 if h else y + 84.0
	UI.schild(blatt, "Wie heißt dein Atelier?", Rect2(x, y, b, 34), 25, UI.PAPIER, UI.kursiv, HORIZONTAL_ALIGNMENT_LEFT)
	var name := UI.eingabe(blatt, Rect2(x, y + 38, b - 142, 60), e["name"], "Name", 12, 34)
	UI.knopf(blatt, "Idee", Rect2(x + b - 130, y + 38, 130, 60), "hell", 20, func():
		var i: int = (IDEEN.find(e["name"]) + 1) % IDEEN.size() if e["name"] in IDEEN else randi() % IDEEN.size()
		e["name"] = IDEEN[i]
		name.text = e["name"]
		tafel.queue_redraw())
	name.text_changed.connect(func(w):
		e["name"] = w
		tafel.queue_redraw())
	y += 116.0
	UI.schild(blatt, "Wer entwirft hier?", Rect2(x, y, b, 34), 25, UI.PAPIER, UI.kursiv, HORIZONTAL_ALIGNMENT_LEFT)
	var wer := UI.eingabe(blatt, Rect2(x, y + 38, b, 60), e["wer"], "Dein Name", 12, 34)
	wer.text_changed.connect(func(w):
		e["wer"] = w
		tafel.queue_redraw())
	y += 116.0
	UI.schild(blatt, "Deine Farbe", Rect2(x, y, b, 34), 25, UI.PAPIER, UI.kursiv, HORIZONTAL_ALIGNMENT_LEFT)
	var gr := minf(b / FARBEN.size(), 74.0)
	var kreise := []
	for i in FARBEN.size():
		var k := Button.new()
		k.flat = true
		k.position = Vector2(x + i * b / FARBEN.size(), y + 40)
		k.size = Vector2(gr, gr)
		k.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		kreise.append(UI.bild(k, Rect2(0, 0, gr, gr), func(c):
			c.draw_circle(Vector2(gr, gr) / 2.0, gr * 0.40, UI.PAPIER)
			c.draw_circle(Vector2(gr, gr) / 2.0, gr * 0.36, Color(FARBEN[i]))
			if e["farbe"] == FARBEN[i]:
				c.draw_arc(Vector2(gr, gr) / 2.0, gr * 0.47, 0, TAU, 40, Color("f0d28a"), 4.0, true)))
		k.pressed.connect(func():
			Spiel.harfe(i)
			e["farbe"] = FARBEN[i]
			tafel.queue_redraw()
			for q in kreise:
				q.queue_redraw())
		blatt.add_child(k)
	y += 40.0 + gr + 30.0
	UI.knopf(blatt, "Atelier eröffnen" if neu else "Fertig", Rect2(x, y, b, 78) if h else Rect2(sr.position.x, sr.end.y + 34, sb, 78), "rot", 26, func():
		for f: LineEdit in [name, wer]:
			if f.text.strip_edges().is_empty():
				f.grab_focus()
				a._melde_gross("Es braucht noch einen Namen." if f == name else "Wer entwirft hier? Schreib deinen Namen.", true)
				return
		if neu:
			a.eroeffne(e["name"].strip_edges(), e["wer"].strip_edges(), e["farbe"])
		else:
			Spiel.aendere(id, e["name"].strip_edges(), e["wer"].strip_edges(), e["farbe"])
			a.wechsle(id))


# ---------- Der Code: dasselbe Atelier auf einem anderen Gerät ----------

static func _ziffern(eltern: Node, r: Rect2, code: String) -> Control:   # vier Kärtchen wie an der Garderobe
	return UI.bild(eltern, r, func(c):
		var z: String = c.get_meta("code", code)
		var b: float = (r.size.x - 3 * 16.0) / 4.0
		for i in 4:
			var k := Rect2(i * (b + 16.0), 0, b, r.size.y)
			c.draw_rect(Rect2(k.position + Vector2(4, 7), k.size), Color(0, 0, 0, 0.3))
			c.draw_rect(k, UI.PAPIER)
			c.draw_rect(k.grow(-7), UI.ROT, false, 2.0)
			if i < z.length():
				UI.text(c, k.get_center() + Vector2(0, r.size.y * 0.24), z[i], int(r.size.y * 0.68), UI.TINTE, b)
			else:
				c.draw_line(Vector2(k.position.x + b * 0.28, r.size.y * 0.74), Vector2(k.end.x - b * 0.28, r.size.y * 0.74), UI.LINIE, 4.0))


static func _seite(a, name: String) -> Array:   # dunkle Seite mit Zurück-Knopf, gibt [linker Rand, Breite, oben] zurück
	var g: Vector2 = a.g
	a._seite(name, Rect2(Vector2.ZERO, Vector2(10, 10)))
	a.rahmen.visible = false
	UI.bild(a.blatt, Rect2(Vector2.ZERO, g), func(c): c.draw_rect(Rect2(Vector2.ZERO, g), Color(0.03, 0.02, 0.03, 0.70)))
	UI.knopf(a.blatt, "Zurück", Rect2(20, 20, 140, 52), "hell", 18, func():
		if Spiel.ateliers.is_empty():
			a.gruenden("")
		else:
			a.ateliers())
	var b := minf(g.x - 60.0, 620.0)
	return [(g.x - b) / 2.0, b, 170.0 if g.y > g.x else 84.0]


static func code_zeigen(a) -> void:
	var m := _seite(a, "codeseite")
	var x: float = m[0]
	var b: float = m[1]
	var y: float = m[2]
	var id: String = a.gruende_id
	var at: Dictionary = Spiel.ateliers[id]
	UI.schild(a.blatt, "Atelier " + at["name"], Rect2(x, y, b, 70), 54, UI.PAPIER, UI.kursiv)
	if not at.has("code"):
		for i in 3:
			UI.schild(a.blatt, ["Mit einem Code öffnest du dein Atelier", "auch auf einem anderen Handy oder Tablet.", "Alles kommt mit: Taler, Entwürfe und Lookbook."][i], Rect2(x, y + 92 + i * 42, b, 42), 29, UI.PAPIER, UI.kursiv)
		var k: Array = [null]
		k[0] = UI.knopf(a.blatt, "Code anlegen", Rect2(x, y + 262, b, 80), "rot", 26, func():
			if k[0].has_meta("wartet"):
				return
			k[0].set_meta("wartet", true)
			k[0].text = "EINEN MOMENT ..."
			var code: String = await Austausch.neuer_code(id)
			if a.seite != "codeseite":
				return
			if code.is_empty():
				k[0].remove_meta("wartet")
				k[0].text = "CODE ANLEGEN"
				a._melde_gross(Austausch.fehler)
			else:
				Spiel.ton("glissando")
				a.codeseite())
		return
	_ziffern(a.blatt, Rect2(x + b * 0.10, y + 96, b * 0.80, 170), at["code"])
	var zeilen := ["So geht es auf dem anderen Gerät:", "Atelier öffnen, „Atelier wechseln“ antippen,", "dann „Mit Code öffnen“ und die vier Zahlen eingeben."]
	for i in 3:
		UI.schild(a.blatt, zeilen[i], Rect2(x, y + 296 + i * 40, b, 40), 27, Color("f0d28a") if i == 0 else UI.PAPIER, UI.kursiv)
	var stand := UI.schild(a.blatt, "", Rect2(x, y + 432, b, 36), 23, Color(UI.PAPIER, 0.85))
	var zeig := func():
		var um: int = at.get("gesichert_um", 0)
		var vor := int((Time.get_unix_time_from_system() - um) / 60.0)
		stand.text = Austausch.fehler if not Austausch.fehler.is_empty() else ("Noch nicht gesichert." if um == 0 else ("Gerade eben gesichert." if vor < 2 else "Zuletzt gesichert vor %d Minuten." % vor if vor < 120 else "Zuletzt gesichert vor %d Stunden." % int(vor / 60.0)))
	zeig.call()
	await Austausch.gleiche_ab(id)
	if is_instance_valid(stand):
		zeig.call()


static func code_oeffnen(a) -> void:
	var m := _seite(a, "codeeingabe")
	var x: float = m[0]
	var b: float = m[1]
	var y: float = m[2]
	UI.schild(a.blatt, "Atelier mit Code öffnen", Rect2(x, y, b, 70), 50, UI.PAPIER, UI.kursiv)
	UI.schild(a.blatt, "Tippe auf die Karten und gib die vier Zahlen ein.", Rect2(x, y + 72, b, 40), 27, UI.PAPIER, UI.kursiv)
	var r := Rect2(x + b * 0.10, y + 136, b * 0.80, 170)
	var karten := _ziffern(a.blatt, r, "")
	var f := UI.eingabe(a.blatt, r, "", "", 4, 34)   # liegt unsichtbar über den Karten
	f.modulate.a = 0.0
	f.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	f.text_changed.connect(func(w: String):
		var nur := ""
		for z in w:
			if z in "0123456789":
				nur += z
		if nur != w:
			f.text = nur
			f.caret_column = nur.length()
		karten.set_meta("code", nur)
		karten.queue_redraw())
	var k: Array = [null]
	k[0] = UI.knopf(a.blatt, "Öffnen", Rect2(x, y + 346, b, 80), "rot", 26, func():
		if k[0].has_meta("wartet"):
			return
		if f.text.length() < 4:
			f.grab_focus()
			a._melde_gross("Der Code hat vier Zahlen.")
			return
		if Spiel.ateliers.size() >= HOECHSTENS and not Spiel.ateliers.values().any(func(q): return q.get("code", "") == f.text):
			a._melde_gross("Hier ist kein Platz mehr für noch ein Atelier.")
			return
		k[0].set_meta("wartet", true)
		k[0].text = "WIRD GEÖFFNET ..."
		var id: String = await Austausch.oeffne(f.text)
		if a.seite != "codeeingabe":
			return
		if id.is_empty():
			k[0].remove_meta("wartet")
			k[0].text = "ÖFFNEN"
			a._melde_gross(Austausch.fehler)
			f.text = ""
			karten.set_meta("code", "")
			karten.queue_redraw()
			return
		Spiel.name_fest = true
		Spiel.ton("umzug")
		a.wechsle(id)
		a._melde_gross("Willkommen im Atelier %s!" % Spiel.haus()))
	f.text_submitted.connect(func(_t): k[0].pressed.emit())
	f.grab_focus.call_deferred()
