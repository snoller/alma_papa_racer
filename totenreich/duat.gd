extends "res://level_basis.gd"
# LEVEL 2: DIE DUAT, die Unterwelt der alten Ägypter.
# Hier fährt der Sonnengott Ra jede Nacht mit seinem Boot hindurch, und die Seelen der Toten
# müssen an Wächtern, Krokodilen und der Riesenschlange Apophis vorbei.
# Was wirklich passiert, steht in duat_zustand.gd. Diese Datei malt nur und zeigt Texte.

const ZustandSkript := preload("res://duat_zustand.gd")
const Zeichnen := preload("res://zeichnen.gd")
const Bilder := preload("res://bilder.gd")

var tor_auf_anim := 0.0   # 0 = zu, 1 = ganz offen (nur fürs Bild)
var sterne := []


func _neuer_zustand():
	return ZustandSkript.new()


func _naechste_szene() -> String:
	return "res://wiegen.tscn"


func _ready() -> void:
	super._ready()
	seed(7)
	for n in 70:
		sterne.append(Vector3(randf() * 1280, randf() * 720, randf()))
	randomize()
	Spiel.musik("musik_gericht")
	if Spiel.anzahl == 1 and not online:
		zeige_gross("DIE DUAT\nDie Unterwelt\n\nJede Nacht fährt der Sonnengott Ra mit seinem Boot hindurch.\nDu musst an Wächtern, Krokodilen und der Riesenschlange Apophis vorbei,\num zur Halle der zwei Wahrheiten zu kommen.\n\n[Leertaste / A] Los geht's")
		Spiel.sprich("Die Duat. Die Unterwelt. Du musst an Wächtern, Krokodilen und der Riesenschlange Apophis vorbei.", "ra")
	else:
		zeige_gross("DIE DUAT\nDie Unterwelt\n\nJede Nacht fährt der Sonnengott Ra mit seinem Boot hindurch.\nIhr müsst an Wächtern, Krokodilen und der Riesenschlange Apophis vorbei,\num zur Halle der zwei Wahrheiten zu kommen.\n\nBleibt zusammen! Erst wenn ihr BEIDE am Ziel seid, geht es weiter.\n\n[Leertaste / A] Los geht's")
		Spiel.sprich("Die Duat. Die Unterwelt. Ihr müsst an Wächtern, Krokodilen und der Riesenschlange Apophis vorbei. Bleibt zusammen!", "ra")


func _process(delta: float) -> void:
	super._process(delta)
	tor_auf_anim = move_toward(tor_auf_anim, 1.0 if zustand.tor_offen else 0.0, delta * 1.2)


func _hinweis(i: int) -> String:
	var s: Dictionary = zustand.spieler[i]
	if s["angekommen"]:
		return "Geschafft! Warte auf die anderen …"
	if not s["dialog"].is_empty():
		return ""
	var taste := knopf(i, "aktion")
	match s["naechste"]:
		"rolle":
			return "[%s] Seite lesen" % taste
		"waechter":
			return "[%s] Mit dem Wächter sprechen" % taste
	if zustand.raum == 2 and not zustand.tor_offen:
		if zustand.spieler.size() == 1:
			return "Lauf schnell von einer Hebel-Platte zur anderen! Jede bleibt kurz unten."
		return "Stellt euch GLEICHZEITIG auf die beiden Hebel-Platten!"
	if zustand.tor_offen or zustand.raum == 1:
		return "Weiter nach rechts!"
	return ""


func _bei_ereignis(art: String, daten: Dictionary) -> void:
	match art:
		"los":
			zeige_gross("", 0.0)
			_raum_ansage()
		"neuer_raum":
			Spiel.ton("gong")
			tor_auf_anim = 0.0
			_raum_ansage()
		"tor_auf":
			Spiel.ton("fanfare")
			zeige_meldung(daten["text"], 5.0)
			Spiel.sprich(daten["text"], "waechter" if zustand.raum == 0 else "erzaehler")
		"erwischt":
			Spiel.ton("mampf" if daten["von"] == "krokodil" else "schubs")
			if daten["spieler"] in meine_plaetze:
				var text := "SCHNAPP! Das Krokodil hat dich erwischt.\nZurück zum Anfang!" if daten["von"] == "krokodil" \
					else "ZISCH! Apophis hat dich erwischt.\nZurück zum Anfang!"
				_zeige_dialog(daten["spieler"], text, 2.5)
		"angekommen":
			Spiel.ton("gut")
		"alles_fertig":
			Spiel.ton("fanfare")
			if zustand.spieler.size() == 1:
				zeige_gross("Geschafft!\n\nDie Sonnenbarke des Ra holt dich ab\nund bringt dich zur Halle der zwei Wahrheiten.\n\nDort wird dein Herz gewogen …\n\n[Leertaste / A] Weiter", 0.5)
				Spiel.sprich("Geschafft! Die Sonnenbarke des Ra bringt dich zur Halle der zwei Wahrheiten. Dort wird dein Herz gewogen.", "ra")
			else:
				zeige_gross("Geschafft!\n\nDie Sonnenbarke des Ra holt euch ab\nund bringt euch zur Halle der zwei Wahrheiten.\n\nDort wird euer Herz gewogen …\n\n[Leertaste / A] Weiter", 0.5)
				Spiel.sprich("Geschafft! Die Sonnenbarke des Ra bringt euch zur Halle der zwei Wahrheiten. Dort wird euer Herz gewogen.", "ra")


func _raum_ansage() -> void:
	var texte := [
		"Der Wächter lässt nur durch, wer seinen Namen kennt.",
		"Fliegt über den See der Krokodile. Lasst euch nicht schnappen!",
		"Die Riesenschlange Apophis! Und ein Tor, das sich nur zu zweit öffnen lässt.",
	]
	if zustand.spieler.size() == 1:
		texte = ["Der Wächter lässt nur durch, wer seinen Namen kennt.",
			"Flieg über den See der Krokodile. Lass dich nicht schnappen!",
			"Die Riesenschlange Apophis! Und ein Tor mit zwei Hebeln. Sei schnell!"]
	zeige_meldung("%s\n%s" % [zustand.ORTE[zustand.raum], texte[zustand.raum]], 6.0)
	Spiel.sprich(texte[zustand.raum], "erzaehler")


# ================================================================
#  MALEN
# ================================================================

func _draw() -> void:
	match zustand.raum:
		0:
			_male_hoehle(Color(0.1, 0.07, 0.2), Color(0.2, 0.12, 0.3))
			_male_raum_tor()
		1:
			_male_hoehle(Color(0.04, 0.1, 0.14), Color(0.1, 0.18, 0.18))
			_male_see()
		2:
			_male_hoehle(Color(0.15, 0.04, 0.12), Color(0.28, 0.1, 0.15))
			_male_raum_apophis()
	if zustand.phase == "fertig":
		_male_sonnenbarke(Vector2(640, 420))
	var schrift := ThemeDB.fallback_font
	var titel: String = "%d/3  %s" % [zustand.raum + 1, zustand.ORTE[zustand.raum]]
	draw_string_outline(schrift, Vector2(20, 40), titel, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 7, Color.BLACK)
	draw_string(schrift, Vector2(20, 40), titel, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 0.85, 0.35))


func _male_hoehle(oben: Color, unten: Color) -> void:
	verlauf(Rect2(0, 0, 1280, 720), oben, unten)
	for s in sterne:  # glitzernde Steine in der Dunkelheit
		var hell: float = 0.3 + 0.3 * sin(uhr * 2.0 + s.z * 10.0)
		draw_circle(Vector2(s.x, s.y), 1.5 + s.z, Color(0.8, 0.8, 1.0, hell * 0.6))
	# Felsdecke
	var decke := PackedVector2Array([Vector2(0, 0), Vector2(1280, 0)])
	for x in range(1280, -1, -80):
		decke.append(Vector2(x, 70 + 25 * sin(x * 0.05) + 15 * sin(x * 0.013)))
	draw_colored_polygon(decke, oben.darkened(0.5))
	# Boden
	verlauf(Rect2(0, 110, 1280, 610), Color(unten, 0.0), Color(unten.lightened(0.1), 0.8))
	# Ausgang rechts (leuchtet)
	leuchten(Vector2(1260, 380), 160, Color(1, 0.8, 0.4, 0.35))


func _male_raum_tor() -> void:
	for s in zustand.SAEULEN:
		_male_saeule(s)
	fackel(Vector2(1110, 230))
	fackel(Vector2(860, 650))
	_male_pylon(960.0)
	_male_waechter(zustand.WAECHTER)
	var p: Vector2 = zustand.ROLLE
	if true:
		leuchten(p, 60, Color(1, 0.95, 0.6, 0.6 + 0.3 * sin(uhr * 4)))
		_male_rolle(p + Vector2(0, sin(uhr * 3) * 3))


func _male_saeule(fuss: Vector2) -> void:
	# goldener Obelisk (Pixel-Bild), leicht abgedunkelt, weil es in der Unterwelt dunkel ist
	Zeichnen.ellipse(self, fuss + Vector2(0, 8), Vector2(40, 10), Color(0, 0, 0, 0.35))
	leuchten(fuss + Vector2(0, -80), 90, Color(1, 0.8, 0.3, 0.25))
	Bilder.male(self, "obelisk", fuss + Vector2(0, 10), 170, false, Color(0.85, 0.8, 0.9))


func _male_pylon(x: float) -> void:
	# Torbau mit zwei Türflügeln, die sich nach oben/unten öffnen
	var stein := Color(0.4, 0.32, 0.45)
	verlauf(Rect2(x - 10, 80, 60, 250), stein.lightened(0.1), stein)
	verlauf(Rect2(x - 10, 440, 60, 280), stein, stein.darkened(0.3))
	for y in [100.0, 470.0]:
		for k in 4:
			draw_rect(Rect2(x - 4, y + k * 50, 48, 6), Color(0.85, 0.65, 0.2, 0.5))
	var spalt := 60.0 * tor_auf_anim
	draw_rect(Rect2(x, 320, 40, 60 - spalt), Color(0.55, 0.35, 0.18))
	draw_rect(Rect2(x, 380 + spalt, 40, 60 - spalt), Color(0.5, 0.32, 0.16))
	if tor_auf_anim > 0.0:
		leuchten(Vector2(x + 20, 380), 80 * tor_auf_anim, Color(1, 0.85, 0.4, 0.6))


func _male_waechter(fuss: Vector2) -> void:
	# Ein Torwächter der Unterwelt: groß, mit Messer und einem Kopf, der NACH HINTEN schaut
	var s := 1.9
	var haut := Color(0.3, 0.45, 0.35)
	var wackeln := sin(uhr * 2.0) * 2.0
	Zeichnen.person(self, fuss, s, Color(0.75, 0.15, 0.15), haut, false)
	var kopf := fuss + Vector2(0, -75) * s + Vector2(0, wackeln)
	draw_circle(kopf, 12 * s, haut)
	# Schnauze nach HINTEN (links), weg vom Tor
	draw_colored_polygon(PackedVector2Array([kopf + Vector2(-4, -6) * s, kopf + Vector2(-22, 0) * s, kopf + Vector2(-4, 6) * s]), haut.darkened(0.2))
	draw_circle(kopf + Vector2(-6, -3) * s, 2.2 * s, Color(1, 0.3, 0.2))
	for k in 3:  # Zähne
		draw_colored_polygon(PackedVector2Array([kopf + Vector2(-8 - k * 5, 2) * s, kopf + Vector2(-5 - k * 5, 2) * s, kopf + Vector2(-6.5 - k * 5, 6) * s]), Color.WHITE)
	# großes Messer
	var hand := fuss + Vector2(16, -42) * s
	draw_line(hand, hand + Vector2(0, -12) * s, Color(0.4, 0.25, 0.1), 3 * s)
	draw_colored_polygon(PackedVector2Array([hand + Vector2(-3, -12) * s, hand + Vector2(3, -12) * s, hand + Vector2(1, -44) * s, hand + Vector2(-3, -36) * s]), Color(0.85, 0.85, 0.9))
	var schrift := ThemeDB.fallback_font
	if not zustand.tor_offen:
		draw_string_outline(schrift, fuss + Vector2(-80, -190), "Wächter", HORIZONTAL_ALIGNMENT_CENTER, 160, 18, 5, Color.BLACK)
		draw_string(schrift, fuss + Vector2(-80, -190), "Wächter", HORIZONTAL_ALIGNMENT_CENTER, 160, 18, Color(1, 0.5, 0.4))


func _male_rolle(m: Vector2) -> void:
	draw_rect(Rect2(m + Vector2(-20, -12), Vector2(40, 24)), Color(0.95, 0.88, 0.65))
	draw_circle(m + Vector2(-20, 0), 12, Color(0.85, 0.75, 0.5))
	draw_circle(m + Vector2(20, 0), 12, Color(0.85, 0.75, 0.5))
	for k in 3:
		draw_line(m + Vector2(-12, -6 + k * 6), m + Vector2(12, -6 + k * 6), Color(0.3, 0.2, 0.1), 1.5)


func _male_see() -> void:
	# Steiniger Ufer-Weg links und rechts, dazwischen Wasserbahnen
	for b in zustand.BAHNEN.size():
		var x: float = zustand.BAHNEN[b]
		verlauf(Rect2(x - 60, 110, 120, 610), Color(0.05, 0.25, 0.3), Color(0.08, 0.35, 0.35))
		for k in 10:  # Wellen
			var y := fposmod(110 + k * 64 + uhr * 20.0 * sign(zustand.BAHN_TEMPO[b]), 610) + 110
			draw_arc(Vector2(x - 20 + (k % 2) * 30, y), 10, PI * 1.1, PI * 1.9, 8, Color(0.5, 0.8, 0.85, 0.4), 2)
		draw_line(Vector2(x + 60, 110), Vector2(x + 60, 720), Color(0.3, 0.25, 0.2), 6)
		for y in zustand.krokodile(b):
			_male_krokodil(Vector2(x, y), sign(zustand.BAHN_TEMPO[b]))
	# Schilf am Rand
	for n in 18:
		var p := Vector2(250 + (n % 2) * 760, 140 + n * 32)
		var w := sin(uhr * 1.5 + n) * 4
		for k in 3:
			draw_line(p, p + Vector2(-8 + k * 8 + w, -30), Color(0.3, 0.5, 0.25), 3)


func _male_krokodil(m: Vector2, richtung: float) -> void:
	# von oben gesehen, der Kopf zeigt in Schwimmrichtung
	var gruen := Color(0.25, 0.45, 0.2)
	var d := richtung
	Zeichnen.ellipse(self, m + Vector2(4, 6), Vector2(26, 70), Color(0, 0, 0, 0.3))
	Zeichnen.ellipse(self, m, Vector2(22, 55), gruen)
	draw_colored_polygon(PackedVector2Array([m + Vector2(-12, 45 * d), m + Vector2(12, 45 * d), m + Vector2(0, 100 * d)]), gruen)  # Maul vorne
	draw_colored_polygon(PackedVector2Array([m + Vector2(-10, -40 * d), m + Vector2(10, -40 * d), m + Vector2(sin(uhr * 6) * 8, -95 * d)]), gruen.darkened(0.15))  # Schwanz
	for k in 5:  # Rückenschuppen
		draw_circle(m + Vector2(0, (-30 + k * 14) * d), 4, gruen.darkened(0.3))
	for seite in [-1, 1]:  # Beine
		draw_line(m + Vector2(seite * 18, 25 * d), m + Vector2(seite * 32, (35 + sin(uhr * 8) * 6) * d), gruen, 6)
		draw_line(m + Vector2(seite * 18, -20 * d), m + Vector2(seite * 32, (-30 - sin(uhr * 8) * 6) * d), gruen, 6)
		draw_circle(m + Vector2(seite * 9, 62 * d), 4, Color(1, 0.9, 0.2))  # Augen


func _male_raum_apophis() -> void:
	fackel(Vector2(120, 140))
	fackel(Vector2(120, 690))
	for k in 2:
		_male_platte(zustand.PLATTEN[k], zustand.platten[k])
	Bilder.male(self, "obelisk", Vector2(940, 330), 150, false, Color(0.85, 0.8, 0.9))
	Bilder.male(self, "obelisk", Vector2(940, 700), 150, false, Color(0.85, 0.8, 0.9))
	_male_pylon(zustand.TOR_X)
	_male_apophis()


func _male_platte(m: Vector2, gedrueckt: bool) -> void:
	var farbe := Color(0.95, 0.75, 0.2) if gedrueckt else Color(0.6, 0.45, 0.3)
	if gedrueckt:
		leuchten(m, 90, Color(1, 0.85, 0.3, 0.6))
	Zeichnen.ellipse(self, m, Vector2(52, 26), farbe.darkened(0.4))
	Zeichnen.ellipse(self, m + Vector2(0, -4 if not gedrueckt else 0), Vector2(46, 22), farbe)
	# Ankh-Zeichen auf der Platte
	var p := m + Vector2(0, -4)
	draw_arc(p + Vector2(0, -6), 6, 0, TAU, 12, Color(0.3, 0.2, 0.1), 3)
	draw_line(p + Vector2(0, 0), p + Vector2(0, 14), Color(0.3, 0.2, 0.1), 3)
	draw_line(p + Vector2(-8, 3), p + Vector2(8, 3), Color(0.3, 0.2, 0.1), 3)
	# Hebel daneben
	var winkel := 0.6 if gedrueckt else -0.6
	var dreh := m + Vector2(70, 0)
	draw_line(dreh, dreh + Vector2.from_angle(-PI / 2 + winkel) * 50, Color(0.5, 0.35, 0.2), 6)
	draw_circle(dreh + Vector2.from_angle(-PI / 2 + winkel) * 50, 8, Color(0.85, 0.2, 0.2))
	draw_circle(dreh, 7, Color(0.3, 0.25, 0.2))


func _male_apophis() -> void:
	var teile: Array = zustand.apophis()
	# von hinten nach vorne malen, damit der Kopf oben liegt
	for k in range(teile.size() - 1, -1, -1):
		var r := 34.0 - k * 1.4
		var farbe := Color(0.55, 0.2, 0.5) if k % 2 == 0 else Color(0.85, 0.6, 0.15)
		Zeichnen.ellipse(self, teile[k] + Vector2(4, 8), Vector2(r, r * 0.8), Color(0, 0, 0, 0.3))
		draw_circle(teile[k], r, farbe)
		draw_circle(teile[k] + Vector2(-r * 0.3, -r * 0.3), r * 0.35, farbe.lightened(0.2))
	var kopf: Vector2 = teile[0]
	var blick: Vector2 = (teile[0] - teile[1]).normalized()
	var quer := blick.orthogonal()
	draw_colored_polygon(PackedVector2Array([kopf + quer * 30, kopf + blick * 55, kopf - quer * 30]), Color(0.45, 0.15, 0.4))
	for seite in [-1, 1]:
		var auge: Vector2 = kopf + quer * seite * 14 + blick * 12
		draw_circle(auge, 8, Color(1, 0.9, 0.2))
		draw_circle(auge + blick * 2, 3.5, Color.BLACK)
	# Zunge (zischt)
	if fmod(uhr, 1.0) < 0.5:
		var spitze: Vector2 = kopf + blick * 80
		draw_line(kopf + blick * 50, spitze, Color(0.9, 0.1, 0.2), 4)
		draw_line(spitze, spitze + (blick + quer * 0.6) * 12, Color(0.9, 0.1, 0.2), 3)
		draw_line(spitze, spitze + (blick - quer * 0.6) * 12, Color(0.9, 0.1, 0.2), 3)


func _male_sonnenbarke(m: Vector2) -> void:
	leuchten(m + Vector2(0, -80), 300, Color(1, 0.85, 0.4, 0.7))
	# Boot
	var boot := PackedVector2Array()
	for i in 21:
		var t := i / 20.0
		boot.append(m + Vector2(-220 + t * 440, 30 * sin(t * PI)))
	boot.append(m + Vector2(250, -60))
	boot.append(m + Vector2(-250, -60))
	draw_colored_polygon(boot, Color(0.75, 0.5, 0.2))
	draw_rect(Rect2(m + Vector2(-180, -70), Vector2(360, 12)), Color(0.9, 0.7, 0.25))
	# Sonnenscheibe des Ra
	draw_circle(m + Vector2(0, -150), 50, Color(1, 0.6, 0.1))
	draw_circle(m + Vector2(0, -150), 40, Color(1, 0.85, 0.3))
	# Ra mit Falkenkopf
	Zeichnen.person(self, m + Vector2(0, -60), 1.3, Color(0.97, 0.95, 0.88), Zeichnen.HAUT, false)
	var kopf := m + Vector2(0, -60 - 75 * 1.3)
	draw_circle(kopf, 13, Color(0.45, 0.35, 0.25))
	draw_colored_polygon(PackedVector2Array([kopf + Vector2(8, -4), kopf + Vector2(22, 4), kopf + Vector2(8, 8)]), Color(0.9, 0.75, 0.3))
	draw_circle(kopf + Vector2(4, -3), 2.5, Color.BLACK)
