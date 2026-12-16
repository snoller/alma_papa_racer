extends Node2D
# DAS TOTENGERICHT
# In der Halle der zwei Wahrheiten wird jedes Herz gegen die Feder der Maat gewogen.
# Anubis bedient die Waage, Thot liest aus seinem Buch vor, Osiris schaut zu.
# Und Ammit, die Herzfresserin, wartet hungrig ...

const Zeichnen := preload("res://zeichnen.gd")

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var boese_tat_gewicht := 1.0   # so viel schwerer macht eine böse Tat das Herz
var gute_tat_gewicht := 0.5    # so viel leichter macht eine gute Tat das Herz
var lese_tempo := 1.0          # größer = Texte bleiben länger stehen
# ================================================================

var herz_gewicht := 0.0
var winkel := 0.0         # Neigung der Waage
var herz_sichtbar := true
var ammit_x := 120.0
var ammit_maul := 0.0     # 0 = zu, 1 = weit auf
var licht := 0.0          # goldenes Leuchten, wenn jemand bestanden hat
var titel: Label
var text: Label
var fertig := false

const DREHPUNKT := Vector2(640, 250)
const ARM := 170.0
const BODEN := 600.0


func _ready() -> void:
	_baue_texte()
	_ablauf()


func _process(delta: float) -> void:
	# Schweres Herz = linke Seite geht runter
	var ziel := clampf(-herz_gewicht * 0.12, -0.38, 0.38)
	winkel = lerpf(winkel, ziel, delta * 3.0)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if fertig and event.is_action_pressed("start") and not event.is_echo():
		get_tree().change_scene_to_file("res://dorf.tscn")


# ---------- Der Ablauf ----------

func _ablauf() -> void:
	titel.text = "Die Halle der zwei Wahrheiten"
	Spiel.musik("musik_gericht")
	Spiel.ton("gong")
	await _sag("Hier wird entschieden, wer ins ewige Leben darf.", 3.0)
	await _sag("Auf der rechten Seite der Waage liegt die Feder der Maat.\nSie steht für Wahrheit und Gerechtigkeit.", 4.0)

	var ergebnisse := PackedStringArray()
	for s in Spiel.spieler:
		var name: String = s["name"]
		herz_gewicht = 0.0
		herz_sichtbar = true
		licht = 0.0
		titel.text = Spiel.genitiv(name) + " Herz"
		await _sag("Anubis legt %s Herz auf die Waage.\nThot, der Schreiber der Götter, schlägt sein Buch auf." % Spiel.genitiv(name), 3.5)

		var taten: Array = Spiel.taten_von(name)
		if taten.is_empty():
			await _sag("%s hat den ganzen Tag nichts getan …\nThot findet keine einzige Zeile." % name, 3.5)

		for tat in taten:
			await _sag("%s: „%s“" % [name, tat["bekenntnis"]], 2.2)
			if tat["gut"]:
				herz_gewicht -= gute_tat_gewicht
				Spiel.ton("gut")
				await _sag("Thot nickt: „Das stimmt. %s“" % tat["notiz"], 2.6)
			else:
				herz_gewicht += boese_tat_gewicht
				Spiel.ton("boese")
				await _sag("Thot: „GELOGEN! %s“" % tat["notiz"], 3.0)

		await _sag("Die Waage schwankt …", 2.0)
		if herz_gewicht <= 0.0:
			var leuchten := create_tween()
			leuchten.tween_property(self, "licht", 1.0, 1.5)
			Spiel.ton("fanfare")
			await _sag("Das Herz ist leicht wie die Feder!", 2.5)
			await _sag("Horus führt %s zu Osiris.\nDas Tor zum Binsengefilde öffnet sich: das ewige, schöne Land!" % name, 4.5)
			ergebnisse.append("%s lebt für immer im Binsengefilde." % name)
		else:
			await _sag("Oh oh … das Herz ist schwerer als die Feder!", 2.5)
			await _ammit_frisst()
			await _sag("MAMPF! Ammit hat %s Herz verschluckt.\n%s ist für immer verschwunden." % [Spiel.genitiv(name), name], 4.0)
			ergebnisse.append("%s wurde von Ammit gefressen." % name)
		var zurueck := create_tween()
		zurueck.tween_property(self, "licht", 0.0, 0.8)
		await zurueck.finished

	titel.text = "Das Urteil"
	Spiel.ton("gong")
	text.text = "\n".join(ergebnisse) + "\n[Leertaste / A] Nochmal leben"
	fertig = true


func _ammit_frisst() -> void:
	var hin := create_tween()
	hin.tween_property(self, "ammit_x", 400.0, 1.6)
	await hin.finished
	ammit_maul = 1.0
	Spiel.ton("mampf")
	await get_tree().create_timer(0.5).timeout
	herz_sichtbar = false
	herz_gewicht = 0.0
	ammit_maul = 0.0
	await get_tree().create_timer(0.4).timeout
	var weg := create_tween()
	weg.tween_property(self, "ammit_x", 120.0, 1.2)


func _sag(satz: String, dauer: float) -> void:
	text.text = satz
	await get_tree().create_timer(dauer * lese_tempo).timeout


# ---------- Malen ----------

func _draw() -> void:
	_male_halle()
	if licht > 0.0:
		for r in [420.0, 300.0, 190.0]:
			draw_circle(Vector2(640, 330), r, Color(1, 0.85, 0.3, 0.12 * licht))
	_male_osiris(Vector2(1140, BODEN))
	_male_thot(Vector2(930, BODEN))
	_male_waage()
	_male_anubis(Vector2(300, BODEN))
	_male_ammit(Vector2(ammit_x, BODEN))


func _male_halle() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.42, 0.3, 0.2))                  # Wand
	for k in 5:  # bunte Streifen oben
		var farbe: Color = [Color(0.2, 0.45, 0.7), Color(0.85, 0.65, 0.2), Color(0.7, 0.2, 0.15)][k % 3]
		draw_rect(Rect2(0, 20 + k * 12, 1280, 8), farbe)
	draw_rect(Rect2(0, BODEN, 1280, 720 - BODEN), Color(0.28, 0.2, 0.14))    # Boden
	for x in [60.0, 1220.0]:  # Säulen
		draw_rect(Rect2(x - 32, 90, 64, BODEN - 90), Color(0.78, 0.65, 0.45))
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - 55, 90), Vector2(x + 55, 90), Vector2(x + 32, 130), Vector2(x - 32, 130),
		]), Color(0.3, 0.55, 0.35))


func _male_waage() -> void:
	var gold := Color(0.88, 0.7, 0.25)
	# Ständer
	draw_colored_polygon(PackedVector2Array([
		Vector2(580, BODEN), Vector2(700, BODEN), Vector2(665, BODEN - 30), Vector2(615, BODEN - 30),
	]), gold.darkened(0.2))
	draw_line(Vector2(640, BODEN - 30), DREHPUNKT, gold, 10)
	# Balken
	var links := DREHPUNKT + Vector2(-ARM, 0).rotated(winkel)
	var rechts := DREHPUNKT + Vector2(ARM, 0).rotated(winkel)
	draw_line(links, rechts, gold, 8)
	draw_circle(DREHPUNKT, 10, gold.lightened(0.2))
	# Schalen
	for ende in [links, rechts]:
		var schale: Vector2 = ende + Vector2(0, 110)
		draw_line(ende, schale + Vector2(-40, 0), gold, 2)
		draw_line(ende, schale + Vector2(40, 0), gold, 2)
		var bogen := PackedVector2Array()
		for i in 13:
			bogen.append(schale + Vector2.from_angle(PI * i / 12.0) * Vector2(42, 18))
		draw_colored_polygon(bogen, gold.darkened(0.1))
	# Herz links, Feder rechts
	if herz_sichtbar:
		Zeichnen.herz(self, links + Vector2(0, 92), 1.4)
	var feder := rechts + Vector2(0, 76)
	draw_set_transform(feder, -0.35)
	Zeichnen.ellipse(self, Vector2.ZERO, Vector2(9, 30), Color(0.97, 0.97, 0.95))
	draw_line(Vector2(0, -26), Vector2(0, 34), Color(0.7, 0.7, 0.7), 2)
	draw_set_transform(Vector2.ZERO, 0.0)


func _male_anubis(fuss: Vector2) -> void:
	var s := 2.7
	var schwarz := Color(0.08, 0.08, 0.1)
	Zeichnen.person(self, fuss, s, Color(0.97, 0.95, 0.88), Color(0.35, 0.22, 0.14), false)
	draw_rect(Rect2(fuss + Vector2(-11, -64) * s, Vector2(22, 7) * s), Color(0.9, 0.7, 0.2))  # Goldkragen
	var kopf := fuss + Vector2(0, -74) * s
	draw_circle(kopf, 11 * s, schwarz)
	draw_colored_polygon(PackedVector2Array([  # Schnauze (schaut nach rechts zur Waage)
		kopf + Vector2(4, -6) * s, kopf + Vector2(24, 2) * s, kopf + Vector2(4, 6) * s,
	]), schwarz)
	draw_colored_polygon(PackedVector2Array([  # lange Ohren
		kopf + Vector2(-8, -6) * s, kopf + Vector2(-5, -28) * s, kopf + Vector2(0, -8) * s,
	]), schwarz)
	draw_colored_polygon(PackedVector2Array([
		kopf + Vector2(0, -8) * s, kopf + Vector2(4, -28) * s, kopf + Vector2(7, -5) * s,
	]), schwarz)
	draw_circle(kopf + Vector2(4, -2) * s, 1.8 * s, Color(0.95, 0.75, 0.2))  # Auge


func _male_thot(fuss: Vector2) -> void:
	var s := 2.7
	Zeichnen.person(self, fuss, s, Color(0.97, 0.95, 0.88), Color(0.45, 0.3, 0.18), false)
	draw_rect(Rect2(fuss + Vector2(-11, -64) * s, Vector2(22, 7) * s), Color(0.2, 0.45, 0.7))  # Kragen
	draw_rect(Rect2(fuss + Vector2(-22, -54) * s, Vector2(14, 18) * s), Color(0.95, 0.88, 0.65))  # Papyrus
	var kopf := fuss + Vector2(0, -74) * s
	draw_circle(kopf, 10 * s, Color(0.95, 0.95, 0.92))  # weißer Ibiskopf
	draw_circle(kopf + Vector2(0, 6) * s, 7 * s, Color(0.1, 0.1, 0.1))  # schwarzer Hals
	var schnabel := PackedVector2Array()  # langer gebogener Schnabel nach links
	for i in 9:
		var t := i / 8.0
		schnabel.append(kopf + Vector2(-6 - t * 26, -1 + t * t * 16) * s)
	draw_polyline(schnabel, Color(0.12, 0.12, 0.12), 2.6 * s)
	draw_circle(kopf + Vector2(-4, -3) * s, 1.6 * s, Color.BLACK)


func _male_osiris(fuss: Vector2) -> void:
	var s := 2.4
	# Thron
	draw_rect(Rect2(fuss + Vector2(-20, -45) * s, Vector2(40, 45) * s), Color(0.25, 0.4, 0.6))
	draw_rect(Rect2(fuss + Vector2(8, -75) * s, Vector2(12, 75) * s), Color(0.25, 0.4, 0.6))
	# Körper in weißen Tüchern, grüne Haut (Farbe der Wiedergeburt)
	var gruen := Color(0.3, 0.6, 0.35)
	draw_rect(Rect2(fuss + Vector2(-12, -62) * s, Vector2(22, 62) * s), Color(0.97, 0.96, 0.92))
	var kopf := fuss + Vector2(-1, -72) * s
	draw_circle(kopf, 9 * s, gruen)
	draw_colored_polygon(PackedVector2Array([  # weiße Atef-Krone
		kopf + Vector2(-7, -6) * s, kopf + Vector2(7, -6) * s, kopf + Vector2(3, -34) * s, kopf + Vector2(-3, -34) * s,
	]), Color(0.97, 0.96, 0.92))
	draw_circle(kopf + Vector2(0, -35) * s, 3 * s, Color(0.9, 0.7, 0.2))
	# Krummstab und Geißel über Kreuz
	draw_line(fuss + Vector2(-10, -30) * s, fuss + Vector2(6, -56) * s, Color(0.9, 0.7, 0.2), 2.5 * s)
	draw_line(fuss + Vector2(6, -30) * s, fuss + Vector2(-10, -56) * s, Color(0.2, 0.35, 0.65), 2.5 * s)
	draw_circle(kopf + Vector2(-3, -1) * s, 1.4 * s, Color.BLACK)


func _male_ammit(fuss: Vector2) -> void:
	# Ammit ist halb Krokodil, halb Löwe, halb Nilpferd. Und immer hungrig.
	var nilpferd := Color(0.55, 0.45, 0.42)
	var loewe := Color(0.85, 0.65, 0.3)
	var krokodil := Color(0.3, 0.5, 0.25)
	Zeichnen.ellipse(self, fuss + Vector2(0, -2), Vector2(75, 10), Color(0, 0, 0, 0.25))
	for x in [-50, -30, 25, 45]:
		draw_rect(Rect2(fuss + Vector2(x - 7, -40), Vector2(14, 40)), loewe.darkened(0.15) if x > 0 else nilpferd.darkened(0.15))
	Zeichnen.ellipse(self, fuss + Vector2(-35, -55), Vector2(42, 30), nilpferd)  # Hinterteil
	Zeichnen.ellipse(self, fuss + Vector2(20, -60), Vector2(38, 28), loewe)       # Vorderteil
	draw_circle(fuss + Vector2(48, -80), 26, loewe.darkened(0.25))                # Mähne
	var maul_auf := ammit_maul * 0.5
	var kopf := fuss + Vector2(60, -82)
	draw_set_transform(kopf, -maul_auf)  # Oberkiefer
	draw_colored_polygon(PackedVector2Array([Vector2(0, -12), Vector2(70, -4), Vector2(70, 2), Vector2(0, 4)]), krokodil)
	for k in 5:
		draw_colored_polygon(PackedVector2Array([Vector2(14 + k * 12, 2), Vector2(20 + k * 12, 2), Vector2(17 + k * 12, 8)]), Color.WHITE)
	draw_circle(Vector2(12, -8), 4, Color(0.95, 0.85, 0.2))
	draw_set_transform(kopf, maul_auf * 0.6)  # Unterkiefer
	draw_colored_polygon(PackedVector2Array([Vector2(0, 4), Vector2(66, 4), Vector2(66, 10), Vector2(0, 14)]), krokodil.darkened(0.15))
	draw_set_transform(Vector2.ZERO, 0.0)


# ---------- Texte ----------

func _baue_texte() -> void:
	var ebene := CanvasLayer.new()
	add_child(ebene)

	titel = Label.new()
	titel.size = Vector2(1280, 60)
	titel.position = Vector2(0, 88)
	titel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titel.add_theme_font_size_override("font_size", 40)
	titel.add_theme_color_override("font_color", Color(1, 0.85, 0.35))
	titel.add_theme_color_override("font_outline_color", Color.BLACK)
	titel.add_theme_constant_override("outline_size", 10)
	ebene.add_child(titel)

	text = Label.new()
	var kasten := StyleBoxFlat.new()
	kasten.bg_color = Color(0.96, 0.9, 0.72)
	kasten.border_color = Color(0.45, 0.3, 0.12)
	kasten.set_border_width_all(4)
	kasten.set_corner_radius_all(10)
	kasten.set_content_margin_all(12)
	text.add_theme_stylebox_override("normal", kasten)
	text.add_theme_color_override("font_color", Color(0.25, 0.15, 0.05))
	text.add_theme_font_size_override("font_size", 23)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size = Vector2(1100, 100)
	text.position = Vector2(90, 612)
	ebene.add_child(text)
