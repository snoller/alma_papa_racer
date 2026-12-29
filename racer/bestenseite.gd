extends Control
# DIE BESTENLISTE IM MENÜ (in allen Handy-Spielen gleich): links "Diese Woche", rechts "Für immer".
# Dazu das goldene Band auf der Startseite, das immer den Rekord zeigt.

const Maler := preload("res://maler.gd")
const UI := preload("res://ui.gd")

const GOLD := Color("ffd21f")
const MEDAILLEN := [Color("ffd21f"), Color("dfe7f5"), Color("f0a060")]
const BRAUN := Color("4a2600")

var _zusatz := ""
var _fehler := ""
var _uhr := 0.0


# zusatz: nur beim Racer, die Nummer der Strecke ("-1")
func _init(zusatz := "") -> void:
	_zusatz = zusatz


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Bestenliste.hole(_zusatz)
	Bestenliste.neu.connect(_antwort_da)


func _antwort_da(antwort: Dictionary) -> void:
	_fehler = antwort.get("fehler", "")


func _process(delta: float) -> void:
	_uhr += delta
	queue_redraw()


func _draw() -> void:
	var daten: Dictionary = Bestenliste.listen.get(_zusatz, {})
	_male_liste(Vector2(60, 112), "Diese Woche", daten.get("woche", {}), "Diese Woche war noch\nniemand dran. Los!")
	_male_liste(Vector2(660, 112), "Für immer", daten, "Noch niemand.\nHol dir Platz 1!")


func _male_liste(o: Vector2, titel: String, daten: Dictionary, leer: String) -> void:
	draw_style_box(UI.kasten(Color(0.12, 0.07, 0.2, 0.88), 28, Color(1, 1, 1, 0.35), 3), Rect2(o, Vector2(560, 590)))
	pokal(self, o + Vector2(60, 34), 0.5)
	pokal(self, o + Vector2(500, 34), 0.5)
	Maler.text(self, o + Vector2(280, 46), titel, 34, GOLD, 440)
	var liste: Array = daten.get("liste", [])
	if liste.is_empty():
		var text := leer if daten.has("liste") else (_fehler if not _fehler.is_empty() else "Moment ...")
		for i in text.split("\n").size():
			Maler.text(self, o + Vector2(280, 290 + i * 40), text.split("\n")[i], 28, Color(1, 1, 1, 0.85), 540)
		return
	# Die ersten zehn. Bin ich weiter hinten, steht unten statt Platz 10 mein eigener
	var zeilen := range(mini(10, liste.size()))
	for i in range(10, liste.size()):
		if _bin_ich(liste[i]):
			zeilen[9] = i
	for n in zeilen.size():
		var i: int = zeilen[n]
		var e: Dictionary = liste[i]
		var da := clampf(_uhr * 5.0 - n * 0.25, 0.0, 1.0)
		var r := Rect2(o + Vector2(14 + (1.0 - da) * 40.0, 66 + n * 51.5), Vector2(532, 46))
		var meins := _bin_ich(e)
		if meins:
			draw_style_box(UI.kasten(Color("ff4f79"), 13, Color.WHITE, 3), r)
		else:
			draw_style_box(UI.kasten(Color(1, 0.85, 0.3, 0.2) if i == 0 else Color(1, 1, 1, 0.08), 13, Color(1, 1, 1, 0.12), 1), r)
		var m := r.position + Vector2(30, 23)
		if i < 3:
			draw_circle(m, 17, MEDAILLEN[i].darkened(0.35))
			draw_circle(m, 14.5, MEDAILLEN[i])
			draw_string(ThemeDB.fallback_font, m + Vector2(-20, 8), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 40, 21, BRAUN)
		else:
			Maler.text(self, m + Vector2(0, 8), "%d." % (i + 1), 22, Color.WHITE, 60)
		Maler.text(self, r.position + Vector2(62, 32), e["name"], 26, GOLD if i == 0 and not meins else Color.WHITE)
		Maler.text(self, r.position + Vector2(338, 31), e.get("datum", "").left(6), 17, Color(1, 1, 1, 0.65), 90)
		Maler.text(self, r.position + Vector2(460, 33), Bestenliste.zeige(e["punkte"]), 28, Color.WHITE if meins else Color("9dff8a"), 140)


func _bin_ich(e: Dictionary) -> bool:
	return e["name"].to_lower() == Spiel.mein_name.to_lower()


# ---------- Das goldene Band auf der Startseite: Rekord, bester der Woche, mein Bester (immer abwechselnd) ----------

# listen: [["", ""]] oder beim Racer für jede Strecke [Zusatz, Name der Strecke]
static func band(eltern: Node, r: Rect2, listen: Array, wenn: Callable) -> void:
	for l in listen:
		Bestenliste.hole(l[0])
	var b := UI.knopf(eltern, "", r, Color("e9a21a"), 20, wenn)
	var bild := Control.new()
	bild.size = r.size
	bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bild.clip_contents = true
	bild.set_meta("lebt", true)   # das Menü malt es in jedem Bild neu
	bild.draw.connect(func():
		var jetzt := Time.get_ticks_msec() / 1000.0
		var glanz := fposmod(jetzt * 420.0, r.size.x * 2.2) - 120.0   # ein Lichtstreifen wandert über das Gold
		bild.draw_colored_polygon(PackedVector2Array([Vector2(glanz, 6), Vector2(glanz + 50, 6), Vector2(glanz + 20, r.size.y - 6), Vector2(glanz - 30, r.size.y - 6)]), Color(1, 1, 1, 0.28))
		pokal(bild, Vector2(40, r.size.y / 2.0 - 2.0), r.size.y / 100.0)
		var breit := r.size.x - 78.0 - 172.0
		var saetze := _band_saetze(listen)
		var t := jetzt / 3.6
		var satz: String = saetze[int(t) % saetze.size()]
		var rein := minf(fposmod(t, 1.0) * 9.0, 1.0)
		var gross := 27
		while gross > 15 and ThemeDB.fallback_font.get_string_size(satz, HORIZONTAL_ALIGNMENT_LEFT, -1, gross).x > breit:
			gross -= 1
		bild.draw_string(ThemeDB.fallback_font, Vector2(78, r.size.y / 2.0 + gross * 0.36 + (1.0 - rein) * 16.0), satz, HORIZONTAL_ALIGNMENT_LEFT, -1, gross, Color(BRAUN, rein))
		var schild := Rect2(r.size.x - 164, 9, 150, r.size.y - 18)
		bild.draw_style_box(UI.kasten(BRAUN, 14, Color(1, 1, 1, 0.5), 2), schild)
		Maler.text(bild, schild.get_center() + Vector2(0, 7), "Bestenliste", 21, GOLD, 146))
	b.add_child(bild)


static func _band_saetze(listen: Array) -> Array:
	var saetze := []
	for l in listen:
		var ort: String = l[1] + ": " if not l[1].is_empty() else ""
		var r: Dictionary = Bestenliste.rekord(l[0])
		if r.is_empty():
			if Bestenliste.listen.has(l[0]):
				saetze.append(ort + "Noch kein Rekord. Hol ihn dir!")
			continue
		saetze.append("%sRekord %s von %s" % [ort, Bestenliste.zeige(r["punkte"]), r["name"]])
		var woche: Array = Bestenliste.listen[l[0]].get("woche", {}).get("liste", [])
		if listen.size() == 1:
			if not woche.is_empty():
				saetze.append("Diese Woche vorn: %s mit %s" % [woche[0]["name"], Bestenliste.zeige(woche[0]["punkte"])])
			var ich: Dictionary = Bestenliste.meiner(Spiel.mein_name, l[0])
			saetze.append("Dein Bester: %s (Platz %d)" % [Bestenliste.zeige(ich["punkte"]), ich["platz"]] if not ich.is_empty() else "Du fehlst noch in der Liste!")
	return saetze if not saetze.is_empty() else ["Wer hält den Rekord?"]


static func pokal(c: CanvasItem, m: Vector2, s: float) -> void:
	for d in [-1.0, 1.0]:
		c.draw_arc(m + Vector2(d * 23, -14) * s, 12 * s, 0, TAU, 20, Color("b8720a"), 6 * s, true)
	var p := PackedVector2Array()
	for e in [[-27, -33], [27, -33], [21, 4], [8, 17], [-8, 17], [-21, 4]]:
		p.append(m + Vector2(e[0], e[1]) * s)
	c.draw_colored_polygon(p, Color("ffd84a"))
	p.append(p[0])
	c.draw_polyline(p, Color("b8720a"), 3.5 * s, true)
	c.draw_line(m + Vector2(-16, -26) * s, m + Vector2(-12, 1) * s, Color(1, 1, 1, 0.85), 6 * s, true)
	c.draw_rect(Rect2(m + Vector2(-5, 17) * s, Vector2(10, 13) * s), Color("b8720a"))
	c.draw_rect(Rect2(m + Vector2(-19, 29) * s, Vector2(38, 11) * s), Color("7a3f08"))
