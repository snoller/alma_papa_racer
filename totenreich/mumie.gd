extends "res://level_basis.gd"
# LEVEL 1: DAS HAUS DER SCHÖNHEIT (Mumifizierung)
# So nannten die alten Ägypter die Werkstatt, in der aus Verstorbenen Mumien wurden.
# Die Spieler sind Ba-Seelen und bringen die Dinge in der richtigen Reihenfolge zu den Tischen.
# Was wirklich passiert, steht in mumie_zustand.gd. Diese Datei malt nur und zeigt Texte.

const ZustandSkript := preload("res://mumie_zustand.gd")
const Zeichnen := preload("res://zeichnen.gd")
const Dinge := preload("res://dinge.gd")
const Bilder := preload("res://bilder.gd")

var funkeln := [0.0, 0.0]   # kurzes Glitzern, wenn ein Schritt geschafft ist


func _neuer_zustand():
	return ZustandSkript.new()


func _naechste_szene() -> String:
	return "res://duat.tscn"


func _ready() -> void:
	super._ready()
	Spiel.musik("musik_gericht")
	var text := "DAS HAUS DER SCHÖNHEIT\n\nIhr seid jetzt Ba-Seelen, kleine Seelenvögel.\nHier machen die Priester aus euren Körpern Mumien, damit sie ewig halten.\n\nHelft mit! Bringt die Dinge in der richtigen Reihenfolge zu den Tischen.\nDas Schild über jedem Tisch zeigt, was als Nächstes dran ist.\n\n[Leertaste / A] Los geht's"
	var gesprochen := "Das Haus der Schönheit. Ihr seid jetzt Ba-Seelen, kleine Seelenvögel. Hier machen die Priester aus euren Körpern Mumien, damit sie ewig halten. Helft mit!"
	if Spiel.anzahl == 1 and not Netz.ist_online():   # alleine
		text = "DAS HAUS DER SCHÖNHEIT\n\nDu bist jetzt eine Ba-Seele, ein kleiner Seelenvogel.\nHier machen die Priester aus deinem Körper eine Mumie, damit er ewig hält.\n\nHilf mit! Bring die Dinge in der richtigen Reihenfolge zum Tisch.\nDas Schild über dem Tisch zeigt, was als Nächstes dran ist.\n\n[Leertaste / A] Los geht's"
		gesprochen = "Das Haus der Schönheit. Du bist jetzt eine Ba-Seele, ein kleiner Seelenvogel. Hier machen die Priester aus deinem Körper eine Mumie, damit er ewig hält. Hilf mit!"
	zeige_gross(text)
	Spiel.sprich(gesprochen, "priester")


func _process(delta: float) -> void:
	super._process(delta)
	for k in funkeln.size():
		funkeln[k] = maxf(funkeln[k] - delta, 0.0)


func _hinweis(i: int) -> String:
	var s: Dictionary = zustand.spieler[i]
	if not s["dialog"].is_empty():
		return ""
	var taste := knopf(i, "aktion")
	if s["wickelt"] >= 0:
		var t: Dictionary = zustand.tische[s["wickelt"]]
		return "Wickeln! Flieg im Kreis um den Tisch!  %d %%" % int(100.0 * t["wickel"] / (zustand.wickel_runden * TAU))
	var ziel: String = s["naechste"]
	if ziel.begins_with("station:"):
		var teil := ziel.trim_prefix("station:")
		if s["traegt"] == teil:
			return "[%s] Zurücklegen" % taste
		return "[%s] %s nehmen" % [taste, zustand._ding_name(teil)]
	if ziel.begins_with("tisch:"):
		var k := int(ziel.trim_prefix("tisch:"))
		var schritt: Dictionary = zustand.naechster_schritt(k)
		if schritt.is_empty():
			return "Diese Mumie ist fertig!"
		if zustand.tische[k]["wickel_aktiv"]:
			return "[%s] Mitwickeln" % taste
		if s["traegt"].is_empty():
			return "Hier fehlt: %s" % schritt["ding"]
		return "[%s] %s" % [taste, schritt["titel"]]
	if not s["traegt"].is_empty():
		return "Du trägst: %s" % zustand._ding_name(s["traegt"])
	return ""


func _bei_ereignis(art: String, daten: Dictionary) -> void:
	match art:
		"los":
			zeige_gross("", 0.0)
			Spiel.ton("gong")
			Spiel.sprich("Los geht's! Zuerst wird gewaschen. Holt das Nilwasser!", "priester")
		"schritt_fertig":
			funkeln[daten["tisch"]] = 1.2
			Spiel.ton("gut")
			zeige_meldung(daten["text"], 6.0)
			Spiel.sprich(daten["text"], "priester")
		"alles_fertig":
			Spiel.ton("fanfare")
			var namen := PackedStringArray()
			for s in zustand.spieler:
				namen.append(s["name"])
			var text := "Geschafft!\n\nDie Mumien von %s sind fertig\nund liegen in ihren bemalten Särgen.\n\nJetzt beginnt die gefährliche Reise\ndurch die Duat, die Unterwelt …\n\n[Leertaste / A] Weiter" % " und ".join(namen)
			zeige_gross(text)
			Spiel.sprich("Geschafft! Die Mumien sind fertig. Jetzt beginnt die gefährliche Reise durch die Duat, die Unterwelt.", "priester")


# ================================================================
#  MALEN
# ================================================================

func _draw() -> void:
	_male_raum()
	for teil in zustand.stationen:
		_male_station(teil, zustand.stationen[teil])
	_male_priester(zustand.PRIESTER)
	for k in zustand.tische.size():
		_male_tisch(k)


func _male_raum() -> void:
	# Wand mit Bildern und Hieroglyphen
	verlauf(Rect2(0, 0, 1280, 120), Color(0.55, 0.4, 0.25), Color(0.68, 0.52, 0.33))
	for k in 3:
		var farbe: Color = [Color(0.15, 0.4, 0.65), Color(0.85, 0.65, 0.2), Color(0.65, 0.2, 0.15)][k]
		draw_rect(Rect2(0, 4 + k * 8, 1280, 5), farbe)
	for k in 26:  # kleine Hieroglyphen-Zeichen (falls die Schrift sie nicht kann, malen wir Formen)
		var x := 30.0 + k * 48.0
		_hieroglyphe(Vector2(x, 72), k)
	# Boden: Steinplatten
	verlauf(Rect2(0, 120, 1280, 600), Color(0.78, 0.66, 0.48), Color(0.62, 0.5, 0.35))
	for y in range(120, 720, 60):
		draw_line(Vector2(0, y), Vector2(1280, y), Color(0.5, 0.4, 0.28, 0.35), 2)
		var versatz := 0 if (y / 60) % 2 == 0 else 60
		for x in range(versatz, 1280, 120):
			draw_line(Vector2(x, y), Vector2(x, y + 60), Color(0.5, 0.4, 0.28, 0.35), 2)
	# Licht von oben durch eine Öffnung im Dach
	draw_colored_polygon(PackedVector2Array([Vector2(520, 120), Vector2(760, 120), Vector2(900, 620), Vector2(380, 620)]),
		Color(1, 0.95, 0.7, 0.08))
	# Säulen
	for x in [40.0, 1240.0]:
		verlauf(Rect2(x - 26, 100, 52, 620), Color(0.85, 0.75, 0.55), Color(0.7, 0.58, 0.4))
		for k in 4:
			draw_rect(Rect2(x - 26, 160 + k * 140, 52, 6), Color(0.2, 0.45, 0.6))
	fackel(Vector2(300, 140))
	fackel(Vector2(980, 140))
	# bunte Vasen an der Wand
	var vasen := ["vase_rot", "vase_blau", "vase_gruen", "vase_orange"]
	for n in 4:
		Bilder.male(self, vasen[n], Vector2([200.0, 400.0, 880.0, 1080.0][n], 150), 52)


func _hieroglyphe(p: Vector2, art: int) -> void:
	var farbe := Color(0.25, 0.15, 0.08, 0.75)
	match art % 6:
		0:  # Auge
			Zeichnen.ellipse(self, p, Vector2(12, 6), farbe)
			draw_circle(p, 3, Color(0.85, 0.7, 0.45))
			draw_line(p + Vector2(-4, 6), p + Vector2(-8, 14), farbe, 2)
		1:  # Ankh
			draw_arc(p + Vector2(0, -8), 6, 0, TAU, 12, farbe, 2.5)
			draw_line(p + Vector2(0, -2), p + Vector2(0, 16), farbe, 2.5)
			draw_line(p + Vector2(-8, 3), p + Vector2(8, 3), farbe, 2.5)
		2:  # Vogel
			Zeichnen.ellipse(self, p + Vector2(0, 2), Vector2(9, 6), farbe)
			draw_circle(p + Vector2(8, -5), 4, farbe)
			draw_line(p + Vector2(-2, 8), p + Vector2(-2, 15), farbe, 2)
		3:  # Wellen (Wasser)
			for r in 3:
				for w in 4:
					draw_line(p + Vector2(-12 + w * 6, -6 + r * 7), p + Vector2(-9 + w * 6, -9 + r * 7), farbe, 2)
					draw_line(p + Vector2(-9 + w * 6, -9 + r * 7), p + Vector2(-6 + w * 6, -6 + r * 7), farbe, 2)
		4:  # Sonne
			draw_circle(p, 7, farbe)
			draw_circle(p, 3, Color(0.85, 0.7, 0.45))
		5:  # Schilfblatt
			draw_colored_polygon(PackedVector2Array([p + Vector2(-3, 14), p + Vector2(3, 14), p + Vector2(4, -6), p + Vector2(0, -14), p + Vector2(-4, -6)]), farbe)


func _male_station(teil: String, ort: Vector2) -> void:
	# kleiner Steintisch mit dem Ding darauf
	Zeichnen.ellipse(self, ort + Vector2(0, 22), Vector2(36, 8), Color(0, 0, 0, 0.2))
	draw_rect(Rect2(ort + Vector2(-32, -4), Vector2(64, 24)), Color(0.55, 0.45, 0.35))
	draw_rect(Rect2(ort + Vector2(-34, -10), Vector2(68, 10)), Color(0.7, 0.6, 0.48))
	var huepf := sin(uhr * 3.0 + ort.y) * 2.0
	if teil == "kanopen":  # vier Krüge der Horus-Söhne
		_male_kanopen(ort + Vector2(-24, -18 + huepf), 0.55)
	else:
		Dinge.male(self, teil, ort + Vector2(0, -26 + huepf), 1.1)
	var schrift := ThemeDB.fallback_font
	var name: String = zustand._ding_name(teil)
	draw_string_outline(schrift, ort + Vector2(-70, 42), name, HORIZONTAL_ALIGNMENT_CENTER, 140, 15, 4, Color(0.2, 0.12, 0.05))
	draw_string(schrift, ort + Vector2(-70, 42), name, HORIZONTAL_ALIGNMENT_CENTER, 140, 15, Color(1, 0.95, 0.8))


# Die vier Kanopenkrüge: Mensch (Amset), Pavian (Hapi), Schakal (Duamutef), Falke (Kebechsenuef)
func _male_kanopen(links: Vector2, s: float) -> void:
	for n in 4:
		var m := links + Vector2(n * 16, 0)
		draw_rect(Rect2(m + Vector2(-8, -6) * s, Vector2(16, 26) * s), Color(0.88, 0.83, 0.72))
		draw_line(m + Vector2(-8, 4) * s, m + Vector2(8, 4) * s, Color(0.3, 0.45, 0.65), 1.5)
		var kopf := m + Vector2(0, -12) * s
		match n:
			0:  # Mensch
				draw_circle(kopf, 8 * s, Zeichnen.HAUT)
				draw_rect(Rect2(kopf + Vector2(-8, -8) * s, Vector2(16, 5) * s), Color(0.2, 0.35, 0.7))
			1:  # Pavian
				draw_circle(kopf, 8 * s, Color(0.55, 0.5, 0.42))
				Zeichnen.ellipse(self, kopf + Vector2(0, 3) * s, Vector2(5, 3) * s, Color(0.8, 0.6, 0.5))
			2:  # Schakal
				draw_circle(kopf, 7 * s, Color(0.15, 0.13, 0.12))
				draw_colored_polygon(PackedVector2Array([kopf + Vector2(-6, -3) * s, kopf + Vector2(-4, -15) * s, kopf + Vector2(-1, -5) * s]), Color(0.15, 0.13, 0.12))
				draw_colored_polygon(PackedVector2Array([kopf + Vector2(1, -5) * s, kopf + Vector2(4, -15) * s, kopf + Vector2(6, -3) * s]), Color(0.15, 0.13, 0.12))
			3:  # Falke
				draw_circle(kopf, 8 * s, Color(0.45, 0.35, 0.25))
				draw_colored_polygon(PackedVector2Array([kopf + Vector2(5, -2) * s, kopf + Vector2(11, 2) * s, kopf + Vector2(5, 4) * s]), Color(0.9, 0.75, 0.3))


func _male_priester(fuss: Vector2) -> void:
	# Ein Priester mit Anubis-Maske (Schakalkopf), wie bei echten Mumifizierungen
	var s := 1.5
	var schwarz := Color(0.08, 0.08, 0.1)
	Zeichnen.person(self, fuss, s, Color(0.97, 0.95, 0.88), Zeichnen.HAUT, false)
	draw_rect(Rect2(fuss + Vector2(-12, -64) * s, Vector2(24, 7) * s), Color(0.9, 0.7, 0.2))
	var kopf := fuss + Vector2(0, -75) * s
	draw_circle(kopf, 11 * s, schwarz)
	draw_colored_polygon(PackedVector2Array([kopf + Vector2(-4, -2) * s, kopf + Vector2(-4, 8) * s, kopf + Vector2(0, 18) * s, kopf + Vector2(4, 8) * s, kopf + Vector2(4, -2) * s]), schwarz)
	for seite in [-1, 1]:
		draw_colored_polygon(PackedVector2Array([kopf + Vector2(seite * 9, -4) * s, kopf + Vector2(seite * 8, -26) * s, kopf + Vector2(seite * 2, -8) * s]), schwarz)
	draw_circle(kopf + Vector2(-4, 0) * s, 1.8 * s, Color(0.95, 0.75, 0.2))
	draw_circle(kopf + Vector2(4, 0) * s, 1.8 * s, Color(0.95, 0.75, 0.2))
	draw_rect(Rect2(kopf + Vector2(-11, 3) * s, Vector2(22, 3) * s), Color(0.9, 0.7, 0.2))
	var schrift := ThemeDB.fallback_font
	draw_string_outline(schrift, fuss + Vector2(-80, 22), "Priester", HORIZONTAL_ALIGNMENT_CENTER, 160, 14, 4, Color.BLACK)
	draw_string(schrift, fuss + Vector2(-80, 22), "Priester", HORIZONTAL_ALIGNMENT_CENTER, 160, 14, Color(1, 0.9, 0.6))


func _male_tisch(k: int) -> void:
	var t: Dictionary = zustand.tische[k]
	var r: Rect2 = zustand.tisch_rect(k)
	var m: Vector2 = zustand.tisch_mitten[k]
	var schritt: int = t["schritt"]
	# Wickel-Kreis anzeigen
	if t["wickel_aktiv"]:
		draw_arc(m, 150, 0, TAU, 64, Color(1, 1, 1, 0.25), 18)
		var anteil: float = t["wickel"] / (zustand.wickel_runden * TAU)
		draw_arc(m, 150, -PI / 2, -PI / 2 + TAU * anteil, 64, Color(1, 0.9, 0.5, 0.8), 18)
	# Tisch aus Stein, mit Löwenfüßen
	Zeichnen.ellipse(self, m + Vector2(0, r.size.y / 2 + 8), Vector2(70, 14), Color(0, 0, 0, 0.25))
	draw_rect(r.grow(8), Color(0.42, 0.33, 0.25))
	draw_rect(r.grow(4), Color(0.6, 0.5, 0.38))
	for ecke in [Vector2(-1, 1), Vector2(1, 1)]:
		draw_circle(m + Vector2(ecke.x * 54, r.size.y / 2 + 6), 9, Color(0.75, 0.55, 0.25))

	# Der Körper (von oben gesehen, Kopf oben)
	_male_koerper(m, schritt, t["trocknen"] > 0.0)

	# Kanopenkrüge neben dem Tisch, sobald sie benutzt wurden
	if schritt > 2:
		_male_kanopen(m + Vector2(-24, r.size.y / 2 + 50), 0.55)
	if schritt > 7:
		Dinge.male(self, "totenbuch", m + Vector2(72, 60), 0.8)

	# Glitzern, wenn gerade ein Schritt geschafft wurde
	if funkeln[k] > 0.05:   # (ganz kleine Sterne kann Godot nicht malen)
		for n in 8:
			var w := TAU * n / 8.0 + uhr * 2.0
			var p: Vector2 = m + Vector2.from_angle(w) * (60 + 60 * (1.2 - funkeln[k]))
			_stern(p, 7 * funkeln[k], Color(1, 0.95, 0.5, funkeln[k]))

	# Natron: 40 Tage zählen
	if t["trocknen"] > 0.0:
		var tage := int(ceil(40.0 * t["trocknen"] / zustand.trocken_dauer))
		_schild(m + Vector2(0, -r.size.y / 2 - 60), "Noch %d Tage …" % tage, "", Color(0.85, 0.85, 0.9))
		return

	# Schild: was ist als Nächstes dran?
	var naechster: Dictionary = zustand.naechster_schritt(k)
	var besitzer: String = t["besitzer"]
	if naechster.is_empty():
		_schild(m + Vector2(0, -r.size.y / 2 - 60), "%s Mumie: fertig!" % Spiel.genitiv(besitzer), "", Color(0.6, 0.95, 0.5))
	else:
		_schild(m + Vector2(0, -r.size.y / 2 - 60), "%s. %s" % [schritt + 1, naechster["titel"]], naechster["teil"], Spiel.spieler[k]["farbe"].lightened(0.5))
	var schrift := ThemeDB.fallback_font
	var oben := m + Vector2(-90, -r.size.y / 2 - 92)
	draw_string_outline(schrift, oben, besitzer, HORIZONTAL_ALIGNMENT_CENTER, 180, 20, 6, Color.BLACK)
	draw_string(schrift, oben, besitzer, HORIZONTAL_ALIGNMENT_CENTER, 180, 20, Spiel.spieler[k]["farbe"].lightened(0.2))


func _male_koerper(m: Vector2, schritt: int, trocknet: bool) -> void:
	var haut := Zeichnen.HAUT
	if schritt >= 3 or trocknet:
		haut = haut.darkened(0.3)   # nach dem Natron: trocken und dunkler
	var gewickelt := schritt >= 5
	var koerper := Color(0.95, 0.92, 0.82) if gewickelt else haut
	# Beine, Körper, Arme
	Zeichnen.ellipse(self, m + Vector2(0, 10), Vector2(26, 80), koerper)
	if not gewickelt:
		draw_rect(Rect2(m + Vector2(-18, -20), Vector2(36, 50)), Color(0.97, 0.95, 0.88))  # Leinentuch über dem Bauch
	else:
		for n in 14:  # Binden, schräg gewickelt
			var y := -60.0 + n * 10.0
			draw_line(m + Vector2(-24, y), m + Vector2(24, y + 6), Color(0.78, 0.74, 0.62), 2)
	# Kopf
	if schritt >= 7:   # goldene Maske
		Dinge.male(self, "maske", m + Vector2(0, -82), 1.25)
	else:
		draw_circle(m + Vector2(0, -80), 18, Zeichnen.HAAR if not gewickelt else Color(0.95, 0.92, 0.82))
		draw_circle(m + Vector2(0, -76), 14, haut if not gewickelt else Color(0.9, 0.86, 0.75))
		if not gewickelt:
			draw_line(m + Vector2(-7, -78), m + Vector2(-2, -78), Color.BLACK, 2)   # Augen zu
			draw_line(m + Vector2(2, -78), m + Vector2(7, -78), Color.BLACK, 2)
	if schritt >= 6:   # Herzskarabäus auf der Brust
		Dinge.male(self, "skarabaeus", m + Vector2(0, -36), 0.7)
	if schritt >= 1 and not gewickelt:  # sauber gewaschen: ein paar Wassertropfen
		for n in 3:
			draw_circle(m + Vector2(-14 + n * 14, 44 + sin(uhr * 2 + n) * 2), 2.5, Color(0.5, 0.75, 1.0, 0.7))
	if trocknet:   # Natron-Körnchen
		for n in 40:
			var p := m + Vector2(fmod(n * 37.0, 60.0) - 30, fmod(n * 53.0, 190.0) - 95)
			draw_circle(p, 3, Color(1, 1, 1, 0.85))


func _schild(mitte: Vector2, text: String, teil: String, farbe: Color) -> void:
	var schrift := ThemeDB.fallback_font
	var breite := schrift.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + (56 if not teil.is_empty() else 24)
	var kasten := Rect2(mitte - Vector2(breite / 2, 22), Vector2(breite, 44))
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(0.96, 0.9, 0.72)
	stil.border_color = farbe.darkened(0.3)
	stil.set_border_width_all(3)
	stil.set_corner_radius_all(8)
	stil.shadow_color = Color(0, 0, 0, 0.3)
	stil.shadow_size = 4
	draw_style_box(stil, kasten)
	var x := kasten.position.x + 12
	if not teil.is_empty():
		var huepf := sin(uhr * 5.0) * 2.0
		Dinge.male(self, teil, Vector2(x + 16, mitte.y + 2 + huepf), 0.75)
		x += 40
	draw_string(schrift, Vector2(x, mitte.y + 6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.25, 0.15, 0.05))


func _stern(p: Vector2, r: float, farbe: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		p + Vector2(0, -r * 2), p + Vector2(r * 0.4, -r * 0.4), p + Vector2(r * 2, 0), p + Vector2(r * 0.4, r * 0.4),
		p + Vector2(0, r * 2), p + Vector2(-r * 0.4, r * 0.4), p + Vector2(-r * 2, 0), p + Vector2(-r * 0.4, -r * 0.4),
	]), farbe)
