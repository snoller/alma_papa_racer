extends Node2D
# DAS TOTENGERICHT
# In der Halle der zwei Wahrheiten wird jedes Herz gegen die Feder der Maat gewogen.
# Anubis bedient die Waage, Thot liest aus seinem Buch vor, Osiris schaut zu.
# Und Ammit, die Herzfresserin, wartet hungrig ...
#
# Diese Datei spielt nur das "Drehbuch" ab, das gericht_ablauf.gd aus Thots Buch schreibt.

const Zeichnen := preload("res://zeichnen.gd")
const AblaufSkript := preload("res://gericht_ablauf.gd")
const MenuSkript := preload("res://spielmenu.gd")
const ChatSkript := preload("res://chat.gd")

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var lese_tempo := 1.0          # größer = Texte bleiben länger stehen
# (Wie schwer gute und böse Taten wiegen, steht in gericht_ablauf.gd)
# ================================================================

var herz_gewicht := 0.0
var winkel := 0.0         # Neigung der Waage
var herz_sichtbar := true
var ammit_x := -220.0     # Ammit wartet erst draußen links
var uhr := 0.0
var spieler_nr := -1      # wer gerade gewogen wird
var stimmung := ""        # "", "froh" oder "traurig"
var ammit_maul := 0.0     # 0 = zu, 1 = weit auf
var licht := 0.0          # goldenes Leuchten, wenn jemand bestanden hat
var titel: Label
var text: Label
var fertig := false
var menu
var chat = null

const DREHPUNKT := Vector2(640, 250)
const ARM := 170.0
const BODEN := 600.0


func _ready() -> void:
	_baue_texte()
	menu = MenuSkript.new()
	add_child(menu)
	Touch.setze_modus("gericht")
	if Netz.ist_online():
		chat = ChatSkript.new()
		add_child(chat)
	_ablauf()


func _process(delta: float) -> void:
	uhr += delta
	# Schweres Herz = linke Seite geht runter
	var ziel := clampf(-herz_gewicht * 0.12, -0.38, 0.38)
	winkel = lerpf(winkel, ziel, delta * 3.0)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or menu.offen or (chat != null and chat.offen):
		return
	# Esc öffnet immer das Menü. Der Start-Knopf am Controller nur, solange das Urteil noch nicht da ist
	# (danach heißt Start "Nochmal leben").
	if event.is_action_pressed("menu") and (event is InputEventKey or not fertig):
		menu.oeffnen()
		return
	if chat != null and event.is_action_pressed("chat"):
		chat.oeffnen(event is InputEventKey)
		return
	if fertig and event.is_action_pressed("start") and not event.is_echo():
		if Netz.ist_online():
			Netz.sende_befehl("start")   # der Server startet für beide neu
			text.text = "Warte auf die anderen …"
		else:
			get_tree().change_scene_to_file("res://dorf.tscn")


# ---------- Der Ablauf ----------

func _ablauf() -> void:
	var namen := []
	for s in Spiel.spieler:
		namen.append(s["name"])
	var drehbuch: Array = AblaufSkript.new().erstelle(Spiel.buch, namen)
	if Netz.ist_online():  # online schreibt der Server das Drehbuch
		drehbuch = Netz.drehbuch
	for schritt in drehbuch:
		await _spiele_schritt(schritt)


func _spiele_schritt(schritt: Dictionary) -> void:
	if schritt.has("titel"):
		titel.text = schritt["titel"]
	if schritt.has("musik"):
		Spiel.musik(schritt["musik"])
	if schritt.has("ton"):
		Spiel.ton(schritt["ton"])
	if schritt.get("neues_herz", false):
		herz_sichtbar = true
		spieler_nr = schritt.get("spieler", -1)
		stimmung = ""
	if schritt.has("herz"):
		herz_gewicht = schritt["herz"]
	if schritt.get("licht", false):
		stimmung = "froh"
	if schritt.has("licht"):
		create_tween().tween_property(self, "licht", 1.0 if schritt["licht"] else 0.0, 1.5 if schritt["licht"] else 0.8)
	if schritt.get("ammit", false):
		stimmung = "traurig"
		_ammit_frisst()
	if schritt.has("text"):
		text.text = schritt["text"]
		var sprecher := "erzaehler"
		if schritt["text"].begins_with("Thot"):
			sprecher = "thot"
		elif schritt["text"].contains(": „"):   # ein Spieler sagt sein Bekenntnis
			sprecher = "spieler0" if schritt["text"].begins_with(Spiel.spieler[0]["name"]) else "spieler1"
		Spiel.sprich(schritt["text"].get_slice("[", 0), sprecher)
	if schritt.get("ende", false):
		fertig = true
	if schritt["dauer"] > 0.0:
		await get_tree().create_timer(schritt["dauer"] * lese_tempo).timeout


func _ammit_frisst() -> void:
	var hin := create_tween()
	hin.tween_property(self, "ammit_x", 400.0, 1.8)
	await hin.finished
	ammit_maul = 1.0
	Spiel.ton("mampf")
	await get_tree().create_timer(0.5).timeout
	herz_sichtbar = false
	herz_gewicht = 0.0
	ammit_maul = 0.0
	await get_tree().create_timer(0.4).timeout
	var weg := create_tween()
	weg.tween_property(self, "ammit_x", -220.0, 1.6)


# ---------- Malen ----------

# ---------- Malen ----------

const GOLD := Color(0.95, 0.75, 0.25)
const BLAU := Color(0.15, 0.35, 0.7)
const ROT := Color(0.7, 0.18, 0.12)
const LEINEN := Color(0.97, 0.95, 0.88)


func _draw() -> void:
	_male_halle()
	# Lichtstrahl von oben auf die Waage (wird hell, wenn jemand bestanden hat)
	var strahl := 0.06 + 0.25 * licht
	draw_colored_polygon(PackedVector2Array([Vector2(560, 0), Vector2(720, 0), Vector2(860, BODEN + 20), Vector2(420, BODEN + 20)]),
		Color(1, 0.92, 0.6, strahl))
	if licht > 0.0:
		for r in [420.0, 300.0, 190.0]:
			draw_circle(Vector2(640, 330), r, Color(1, 0.85, 0.3, 0.12 * licht))
	_male_osiris(Vector2(1135, BODEN))
	_male_thot(Vector2(930, BODEN))
	_male_spieler(Vector2(170, BODEN + 10))
	_male_waage()
	_male_anubis(Vector2(330, BODEN))
	_male_ammit(Vector2(ammit_x, BODEN + 15))
	_male_staub()


func _verlauf(r: Rect2, oben: Color, unten: Color) -> void:
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([oben, oben, unten, unten]))


func _leuchten(mitte: Vector2, radius: float, farbe: Color) -> void:
	for k in 6:
		draw_circle(mitte, radius * (1.0 - k / 6.0), Color(farbe, farbe.a * 0.16))


func _male_halle() -> void:
	# Wand
	_verlauf(Rect2(0, 0, 1280, 440), Color(0.3, 0.16, 0.1), Color(0.55, 0.37, 0.22))
	# Cheker-Fries ganz oben (die typische ägyptische Zierleiste)
	draw_rect(Rect2(0, 0, 1280, 34), Color(0.2, 0.1, 0.06))
	for k in 54:
		var x := k * 24.0
		var farbe: Color = [BLAU, GOLD, ROT, Color(0.2, 0.55, 0.4)][k % 4]
		draw_rect(Rect2(x + 4, 4, 16, 22), farbe)
		draw_circle(Vector2(x + 12, 6), 8, farbe)
	for k in 3:
		draw_rect(Rect2(0, 36 + k * 7, 1280, 4), [GOLD, BLAU, ROT][k])
	# Die 42 Totenrichter sitzen in einer Reihe an der Wand, jeder mit einer Feder der Maat
	for seite in [-1, 1]:
		for n in 21:
			var x: float = 640 + seite * (190 + n * 21.5)
			if x < 20 or x > 1260:
				continue
			_male_richter(Vector2(x, 200), seite)
	draw_rect(Rect2(0, 204, 1280, 5), GOLD.darkened(0.3))
	# Geflügelte Sonnenscheibe über der Waage
	_male_sonnenscheibe(Vector2(640, 92))
	# Hieroglyphen-Spalten an der Wand
	for k in 16:
		var x := 120.0 + k * 70.0
		if absf(x - 640) < 130:
			continue
		for z in 4:
			_glyphe(Vector2(x, 245 + z * 42), k * 3 + z)
	# Sockelleiste
	for k in 3:
		draw_rect(Rect2(0, 410 + k * 9, 1280, 6), [ROT, GOLD, BLAU][k].darkened(0.2))
	# Boden mit Perspektive
	_verlauf(Rect2(0, 440, 1280, 280), Color(0.42, 0.3, 0.2), Color(0.25, 0.17, 0.11))
	var flucht := Vector2(640, 250)
	for k in range(-12, 13):
		var unten := Vector2(640 + k * 120, 720)
		var oben := flucht.lerp(unten, (440 - flucht.y) / (720 - flucht.y))
		draw_line(oben, unten, Color(0, 0, 0, 0.18), 2)
	for k in 7:
		var y := 440 + pow(k / 6.0, 1.6) * 280
		draw_line(Vector2(0, y), Vector2(1280, y), Color(0, 0, 0, 0.15), 2)
	# Säulen mit Lotus-Kapitell
	for x in [45.0, 1235.0]:
		_male_saeule(x)
	# Fackeln an der Wand
	for x in [470.0, 810.0]:
		_male_fackel(Vector2(x, 330))


func _male_richter(fuss: Vector2, seite: float) -> void:
	# ein kleiner sitzender Gott (von der Seite), schaut zur Mitte
	var haut := Color(0.55, 0.35, 0.2)
	var s := -seite
	draw_rect(Rect2(fuss + Vector2(-6, -16), Vector2(12, 16)), LEINEN.darkened(0.1))   # Körper
	draw_rect(Rect2(fuss + Vector2(-6 + s * 4, -6), Vector2(10, 6)), LEINEN.darkened(0.2))  # Knie
	draw_circle(fuss + Vector2(0, -21), 5, Color(0.12, 0.12, 0.2))  # Haare
	draw_circle(fuss + Vector2(s * 2, -20), 3.5, haut)
	draw_colored_polygon(PackedVector2Array([fuss + Vector2(-1, -26), fuss + Vector2(1.5, -26), fuss + Vector2(s * 3, -40)]), Color(1, 1, 0.95))  # Feder


func _male_sonnenscheibe(m: Vector2) -> void:
	_leuchten(m, 90, Color(1, 0.75, 0.3, 0.5))
	for seite in [-1, 1]:
		for reihe in 3:  # Flügelfedern in drei Reihen
			var farbe: Color = [BLAU, GOLD, Color(0.2, 0.55, 0.4)][reihe]
			var punkte := PackedVector2Array([m + Vector2(seite * 30, -12 + reihe * 10)])
			for i in 9:
				var t := i / 8.0
				punkte.append(m + Vector2(seite * (30 + t * (200 - reihe * 30)), -12 + reihe * 10 - sin(t * PI * 0.6) * 18 + t * 10))
			punkte.append(m + Vector2(seite * 30, -2 + reihe * 10))
			draw_polyline(punkte, farbe, 9)
	draw_circle(m, 30, ROT)
	draw_circle(m + Vector2(-8, -8), 10, ROT.lightened(0.25))
	for seite in [-1, 1]:  # zwei Kobras (Uräus) an der Sonne
		draw_line(m + Vector2(seite * 28, 24), m + Vector2(seite * 34, -6), GOLD, 5)
		draw_circle(m + Vector2(seite * 34, -10), 6, GOLD)


func _glyphe(p: Vector2, art: int) -> void:
	var farbe := Color(0.18, 0.1, 0.05, 0.55)
	match art % 6:
		0:
			Zeichnen.ellipse(self, p, Vector2(12, 6), farbe)
			draw_circle(p, 3, Color(0.6, 0.45, 0.3))
		1:
			draw_arc(p + Vector2(0, -8), 6, 0, TAU, 12, farbe, 2.5)
			draw_line(p + Vector2(0, -2), p + Vector2(0, 14), farbe, 2.5)
			draw_line(p + Vector2(-8, 3), p + Vector2(8, 3), farbe, 2.5)
		2:
			Zeichnen.ellipse(self, p + Vector2(0, 2), Vector2(9, 6), farbe)
			draw_circle(p + Vector2(8, -5), 4, farbe)
		3:
			for w in 4:
				draw_line(p + Vector2(-12 + w * 6, 0), p + Vector2(-9 + w * 6, -4), farbe, 2)
				draw_line(p + Vector2(-9 + w * 6, -4), p + Vector2(-6 + w * 6, 0), farbe, 2)
		4:
			draw_circle(p, 7, farbe)
		5:
			draw_colored_polygon(PackedVector2Array([p + Vector2(-3, 12), p + Vector2(3, 12), p + Vector2(0, -12)]), farbe)


func _male_saeule(x: float) -> void:
	_verlauf(Rect2(x - 34, 120, 68, BODEN + 40 - 120), Color(0.85, 0.72, 0.5), Color(0.6, 0.48, 0.32))
	for k in 5:
		draw_rect(Rect2(x - 34, 200 + k * 90, 68, 8), [BLAU, ROT, GOLD][k % 3])
	# Lotus-Kapitell (wie eine offene Blüte)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 34, 130), Vector2(x - 62, 70), Vector2(x - 40, 60), Vector2(x - 20, 80),
		Vector2(x, 56), Vector2(x + 20, 80), Vector2(x + 40, 60), Vector2(x + 62, 70), Vector2(x + 34, 130)]), Color(0.25, 0.55, 0.4))
	for k in 5:
		draw_line(Vector2(x - 30 + k * 15, 128), Vector2(x - 46 + k * 23, 70), GOLD, 2)
	draw_rect(Rect2(x - 70, 50, 140, 12), Color(0.7, 0.55, 0.35))
	draw_rect(Rect2(x - 44, BODEN + 30, 88, 14), Color(0.5, 0.4, 0.28))


func _male_fackel(fuss: Vector2) -> void:
	draw_rect(Rect2(fuss + Vector2(-4, -36), Vector2(8, 36)), Color(0.3, 0.2, 0.1))
	draw_rect(Rect2(fuss + Vector2(-9, -42), Vector2(18, 8)), GOLD.darkened(0.3))
	var f := sin(uhr * 11.0 + fuss.x) * 3.0
	_leuchten(fuss + Vector2(0, -56), 110, Color(1, 0.7, 0.3, 0.55))
	draw_colored_polygon(PackedVector2Array([fuss + Vector2(-10, -42), fuss + Vector2(10, -42), fuss + Vector2(f, -76)]), Color(1, 0.5, 0.1))
	draw_colored_polygon(PackedVector2Array([fuss + Vector2(-5, -42), fuss + Vector2(5, -42), fuss + Vector2(f * 0.6, -64)]), Color(1, 0.9, 0.4))


func _male_staub() -> void:
	# goldener Staub schwebt langsam nach oben
	for n in 45:
		var x := fposmod(n * 97.3 + sin(uhr * 0.5 + n) * 30.0, 1280.0)
		var y := fposmod(700.0 - uhr * (12.0 + n % 7 * 4.0) - n * 53.0, 700.0)
		var hell := 0.25 + 0.25 * sin(uhr * 3.0 + n) + 0.4 * licht
		draw_circle(Vector2(x, y), 1.5 + (n % 3) * 0.7, Color(1, 0.88, 0.5, clampf(hell, 0.0, 1.0)))


# ---------- Die Waage ----------

func _male_waage() -> void:
	var gold := GOLD
	# Sockel und Säule
	draw_colored_polygon(PackedVector2Array([
		Vector2(570, BODEN + 10), Vector2(710, BODEN + 10), Vector2(672, BODEN - 30), Vector2(608, BODEN - 30),
	]), gold.darkened(0.35))
	draw_rect(Rect2(626, DREHPUNKT.y, 28, BODEN - 30 - DREHPUNKT.y), gold.darkened(0.15))
	draw_rect(Rect2(626, DREHPUNKT.y, 9, BODEN - 30 - DREHPUNKT.y), gold.lightened(0.2))
	for k in 3:
		draw_rect(Rect2(620, 330 + k * 80, 40, 8), BLAU)
	# Pavian des Thot sitzt oben auf der Waage
	_male_pavian(DREHPUNKT + Vector2(0, -16))
	# Balken
	var links := DREHPUNKT + Vector2(-ARM, 0).rotated(winkel)
	var rechts := DREHPUNKT + Vector2(ARM, 0).rotated(winkel)
	draw_line(links, rechts, gold.darkened(0.2), 10)
	draw_line(links + Vector2(0, -2), rechts + Vector2(0, -2), gold.lightened(0.15), 4)
	draw_circle(DREHPUNKT, 12, gold.lightened(0.2))
	draw_circle(DREHPUNKT, 5, ROT)
	# Lot (zeigt, wohin die Waage kippt)
	var lot := DREHPUNKT + Vector2(0, 70).rotated(winkel)
	draw_line(DREHPUNKT, lot, gold.darkened(0.3), 2)
	draw_colored_polygon(PackedVector2Array([lot + Vector2(-7, 0), lot + Vector2(7, 0), lot + Vector2(0, 14)]), gold)
	# Schalen an Ketten
	for ende in [links, rechts]:
		var schale: Vector2 = ende + Vector2(0, 110)
		for seite in [-40.0, 40.0]:
			var ziel: Vector2 = schale + Vector2(seite, 0)
			for k in 8:
				draw_circle(ende.lerp(ziel, k / 7.0), 2, gold.darkened(0.2))
		var bogen := PackedVector2Array()
		for i in 13:
			bogen.append(schale + Vector2.from_angle(PI * i / 12.0) * Vector2(44, 20))
		draw_colored_polygon(bogen, gold.darkened(0.1))
		draw_line(schale + Vector2(-44, 0), schale + Vector2(44, 0), gold.lightened(0.2), 4)
	# Herz links (es schlägt!), Feder rechts
	if herz_sichtbar:
		var schlag := 1.4 + 0.1 * maxf(sin(uhr * 7.0), 0.0)
		_leuchten(links + Vector2(0, 90), 40, Color(1, 0.3, 0.3, 0.4))
		Zeichnen.herz(self, links + Vector2(0, 92), schlag)
	_male_feder(rechts + Vector2(0, 70))


func _male_feder(m: Vector2) -> void:
	# Die Feder der Maat: eine gebogene Straußenfeder
	_leuchten(m, 45, Color(1, 1, 0.9, 0.35 + 0.2 * licht))
	var punkte := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		punkte.append(m + Vector2(sin(t * PI) * 13 + t * 10 + 1, -34 + t * 68))
	for i in range(12, -1, -1):
		var t := i / 12.0
		punkte.append(m + Vector2(-sin(t * PI) * 9 + t * 10 - 1, -34 + t * 68.5))
	draw_colored_polygon(punkte, Color(0.98, 0.98, 0.95))
	for k in 8:
		var y := -26.0 + k * 8
		draw_line(m + Vector2(4 + k, y), m + Vector2(14 + k, y + 5), Color(0.8, 0.8, 0.78), 1.5)
	draw_line(m + Vector2(0, -34), m + Vector2(10, 36), Color(0.65, 0.6, 0.55), 2)


func _male_pavian(fuss: Vector2) -> void:
	var fell := Color(0.6, 0.6, 0.55)
	Zeichnen.ellipse(self, fuss + Vector2(0, -12), Vector2(14, 14), fell)
	draw_circle(fuss + Vector2(0, -32), 11, fell)
	Zeichnen.ellipse(self, fuss + Vector2(0, -29), Vector2(6, 5), Color(0.85, 0.55, 0.5))
	draw_circle(fuss + Vector2(-3, -34), 1.6, Color.BLACK)
	draw_circle(fuss + Vector2(3, -34), 1.6, Color.BLACK)
	draw_circle(fuss + Vector2(0, -50), 7, GOLD)   # Mondscheibe auf dem Kopf
	draw_arc(fuss + Vector2(0, -48), 9, 0, PI, 10, GOLD.darkened(0.2), 3)


# ---------- Figuren ----------

func _male_spieler(fuss: Vector2) -> void:
	if spieler_nr < 0 or spieler_nr >= Spiel.spieler.size():
		return
	var info: Dictionary = Spiel.spieler[spieler_nr]
	var s: float = 2.0 * info["groesse"]
	var huepf := 0.0
	if stimmung == "froh":
		huepf = -absf(sin(uhr * 6.0)) * 18.0
	var f := fuss + Vector2(0, huepf)
	Zeichnen.person(self, f, s, LEINEN)
	draw_rect(Rect2(f + Vector2(-10, -63) * s, Vector2(20, 6) * s), info["farbe"])   # Kragen in Spielerfarbe
	draw_rect(Rect2(f + Vector2(-9, -46) * s, Vector2(18, 3) * s), info["farbe"])
	if info["bart"]:
		draw_rect(Rect2(f + Vector2(-2.5, -63) * s, Vector2(5, 8) * s), Zeichnen.HAAR)
	if stimmung == "froh":   # Arme hoch!
		draw_line(f + Vector2(-12, -58) * s, f + Vector2(-20, -84) * s, Zeichnen.HAUT, 5 * s)
		draw_line(f + Vector2(12, -58) * s, f + Vector2(20, -84) * s, Zeichnen.HAUT, 5 * s)
		draw_arc(f + Vector2(0, -68) * s, 4 * s, 0.2, PI - 0.2, 8, Color.BLACK, 1.2 * s)   # Lächeln
	elif stimmung == "traurig":
		draw_circle(f + Vector2(-4, -66) * s + Vector2(0, fmod(uhr * 30, 20)), 2.5 * s, Color(0.4, 0.7, 1.0))   # Tränen
		draw_circle(f + Vector2(4, -66) * s + Vector2(0, fmod(uhr * 30 + 10, 20)), 2.5 * s, Color(0.4, 0.7, 1.0))
		draw_arc(f + Vector2(0, -64) * s, 4 * s, PI + 0.3, TAU - 0.3, 8, Color.BLACK, 1.2 * s)
	var schrift := ThemeDB.fallback_font
	draw_string_outline(schrift, f + Vector2(-80, -100 * s), info["name"], HORIZONTAL_ALIGNMENT_CENTER, 160, 22, 6, Color.BLACK)
	draw_string(schrift, f + Vector2(-80, -100 * s), info["name"], HORIZONTAL_ALIGNMENT_CENTER, 160, 22, info["farbe"])


# Körper eines Gottes von vorne, mit Faltenrock, Kragen und Armreifen
func _goetter_koerper(fuss: Vector2, s: float, haut: Color, kragen: Color) -> void:
	Zeichnen.person(self, fuss, s, LEINEN, haut, false)
	for k in 5:  # Falten im Rock
		draw_line(fuss + Vector2(-8 + k * 4, -44) * s, fuss + Vector2(-11 + k * 5.5, -21) * s, Color(0.8, 0.78, 0.7), 1.2)
	draw_rect(Rect2(fuss + Vector2(-9, -47) * s, Vector2(18, 3) * s), GOLD)   # Gürtel
	for k in 3:  # breiter Halskragen in Streifen
		draw_rect(Rect2(fuss + Vector2(-12 + k, -64 + k * 2.5) * s, Vector2(24 - k * 2, 2.5) * s), [kragen, GOLD, kragen.darkened(0.3)][k])
	for seite in [-1, 1]:  # Armreifen
		draw_rect(Rect2(fuss + Vector2(seite * 11.5 - 3, -50) * s, Vector2(6, 3) * s), GOLD)


func _male_anubis(fuss: Vector2) -> void:
	var s := 2.7
	var schwarz := Color(0.07, 0.07, 0.09)
	_goetter_koerper(fuss, s, Color(0.35, 0.22, 0.14), BLAU)
	var kopf := fuss + Vector2(0, -75) * s
	draw_circle(kopf, 10 * s, schwarz)
	draw_colored_polygon(PackedVector2Array([  # lange Schnauze nach rechts zur Waage
		kopf + Vector2(4, -7) * s, kopf + Vector2(24, -1) * s, kopf + Vector2(25, 2) * s, kopf + Vector2(4, 6) * s,
	]), schwarz)
	draw_circle(kopf + Vector2(24, 0) * s, 1.6 * s, Color(0.25, 0.25, 0.3))   # Nase
	for seite in [-1, 1]:  # Ohren mit goldenem Innenrand
		var basis: Vector2 = kopf + Vector2(seite * 3 - 2, -7) * s
		draw_colored_polygon(PackedVector2Array([basis + Vector2(-5, 0) * s, basis + Vector2(0, -22) * s, basis + Vector2(5, 0) * s]), schwarz)
		draw_colored_polygon(PackedVector2Array([basis + Vector2(-2, -2) * s, basis + Vector2(0, -15) * s, basis + Vector2(2, -2) * s]), GOLD.darkened(0.3))
	draw_circle(kopf + Vector2(5, -2) * s, 2 * s, GOLD)  # Auge
	draw_line(kopf + Vector2(3, -2) * s, kopf + Vector2(11, -1) * s, GOLD.darkened(0.4), 1.5)
	# Kopftuch-Streifen
	for k in 3:
		draw_line(kopf + Vector2(-9, -2 + k * 4) * s, kopf + Vector2(-4, 8 + k * 3) * s, BLAU, 2)
	# Hand an der Waage
	draw_line(fuss + Vector2(12, -56) * s, fuss + Vector2(30, -66) * s, Color(0.35, 0.22, 0.14), 5 * s)


func _male_thot(fuss: Vector2) -> void:
	var s := 2.7
	_goetter_koerper(fuss, s, Color(0.45, 0.3, 0.18), Color(0.2, 0.55, 0.4))
	# Papyrusrolle und Schreibbinse (schreibt mit!)
	draw_rect(Rect2(fuss + Vector2(-30, -58) * s, Vector2(18, 22) * s), Color(0.95, 0.88, 0.65))
	for k in 4:
		draw_line(fuss + Vector2(-27, -53 + k * 4) * s, fuss + Vector2(-15, -53 + k * 4) * s, Color(0.3, 0.2, 0.1), 1.2)
	var stift := fuss + Vector2(-18 + sin(uhr * 9) * 2, -44) * s
	draw_line(stift, stift + Vector2(10, -18) * s, Color(0.5, 0.35, 0.15), 1.5 * s)
	var kopf := fuss + Vector2(0, -75) * s
	draw_circle(kopf, 10 * s, Color(0.96, 0.96, 0.93))
	draw_circle(kopf + Vector2(0, 7) * s, 6 * s, Color(0.1, 0.1, 0.1))
	var schnabel := PackedVector2Array()
	for i in 11:
		var t := i / 10.0
		schnabel.append(kopf + Vector2(-6 - t * 28, -1 + t * t * 18) * s)
	draw_polyline(schnabel, Color(0.12, 0.12, 0.12), 2.8 * s)
	draw_circle(kopf + Vector2(-4, -3) * s, 1.8 * s, Color.BLACK)
	# Mondscheibe auf dem Kopf
	draw_circle(kopf + Vector2(0, -16) * s, 6 * s, GOLD)
	draw_arc(kopf + Vector2(0, -14) * s, 8 * s, 0.1, PI - 0.1, 12, GOLD.darkened(0.25), 2 * s)


func _male_osiris(fuss: Vector2) -> void:
	var s := 2.3
	# Isis und Nephthys stehen hinter dem Thron
	_male_goettin(fuss + Vector2(-70, -10), 1.6, Color(0.75, 0.15, 0.15), "isis")
	_male_goettin(fuss + Vector2(75, -10), 1.6, Color(0.2, 0.45, 0.35), "nephthys")
	# Baldachin
	for x in [-62.0, 62.0]:
		draw_rect(Rect2(fuss + Vector2(x - 5, -265), Vector2(10, 265)), GOLD.darkened(0.2))
	draw_rect(Rect2(fuss + Vector2(-75, -280), Vector2(150, 20)), BLAU)
	for k in 10:  # Kobra-Fries auf dem Dach
		draw_circle(fuss + Vector2(-68 + k * 15, -286), 5, GOLD)
	# Thron
	draw_rect(Rect2(fuss + Vector2(-22, -45) * s, Vector2(44, 45) * s), BLAU)
	draw_rect(Rect2(fuss + Vector2(10, -75) * s, Vector2(12, 75) * s), BLAU.darkened(0.2))
	for k in 4:
		draw_rect(Rect2(fuss + Vector2(-22, -40 + k * 10) * s, Vector2(44, 3) * s), GOLD)
	# Körper in weißen Tüchern, grüne Haut (Farbe der Wiedergeburt)
	var gruen := Color(0.3, 0.62, 0.38)
	draw_rect(Rect2(fuss + Vector2(-12, -62) * s, Vector2(22, 62) * s), LEINEN)
	for k in 3:
		draw_rect(Rect2(fuss + Vector2(-13 + k, -64 + k * 2.5) * s, Vector2(24 - k * 2, 2.5) * s), [BLAU, GOLD, ROT][k])
	var kopf := fuss + Vector2(-1, -72) * s
	draw_circle(kopf, 9 * s, gruen)
	# Atef-Krone mit zwei Federn
	draw_colored_polygon(PackedVector2Array([
		kopf + Vector2(-7, -6) * s, kopf + Vector2(7, -6) * s, kopf + Vector2(3, -34) * s, kopf + Vector2(-3, -34) * s,
	]), LEINEN)
	for seite in [-1, 1]:
		draw_colored_polygon(PackedVector2Array([kopf + Vector2(seite * 6, -6) * s, kopf + Vector2(seite * 12, -32) * s, kopf + Vector2(seite * 4, -30) * s]), Color(0.95, 0.92, 0.8))
	draw_circle(kopf + Vector2(0, -35) * s, 3 * s, GOLD)
	draw_rect(Rect2(kopf + Vector2(-1.5, 5) * s, Vector2(3, 9) * s), Color(0.15, 0.25, 0.5))  # Götterbart
	# Krummstab und Geißel über Kreuz
	draw_line(fuss + Vector2(-10, -30) * s, fuss + Vector2(6, -56) * s, GOLD, 2.5 * s)
	draw_arc(fuss + Vector2(9, -58) * s, 3 * s, PI, TAU, 8, GOLD, 2 * s)
	draw_line(fuss + Vector2(6, -30) * s, fuss + Vector2(-10, -56) * s, BLAU, 2.5 * s)
	for k in 3:
		draw_line(fuss + Vector2(-10, -56) * s, fuss + Vector2(-16 + k * 2, -46) * s, BLAU, 1.5 * s)
	draw_circle(kopf + Vector2(-3, -1) * s, 1.4 * s, Color.BLACK)
	draw_circle(kopf + Vector2(3, -1) * s, 1.4 * s, Color.BLACK)


func _male_goettin(fuss: Vector2, s: float, kleid: Color, wer: String) -> void:
	Zeichnen.person(self, fuss, s, kleid)
	draw_rect(Rect2(fuss + Vector2(-9, -62) * s, Vector2(18, 40) * s), kleid)   # langes Kleid
	var kopf := fuss + Vector2(0, -76) * s
	if wer == "isis":   # Thron-Zeichen auf dem Kopf
		draw_rect(Rect2(kopf + Vector2(-6, -24) * s, Vector2(12, 10) * s), GOLD)
		draw_rect(Rect2(kopf + Vector2(-6, -30) * s, Vector2(5, 8) * s), GOLD)
	else:   # Haus-Zeichen mit Korb
		draw_rect(Rect2(kopf + Vector2(-7, -22) * s, Vector2(14, 8) * s), GOLD)
		draw_colored_polygon(PackedVector2Array([kopf + Vector2(-8, -22) * s, kopf + Vector2(8, -22) * s, kopf + Vector2(5, -28) * s, kopf + Vector2(-5, -28) * s]), GOLD.darkened(0.2))


func _male_ammit(fuss: Vector2) -> void:
	if ammit_x < -150:
		return
	# Ammit ist halb Krokodil, halb Löwe, halb Nilpferd. Und immer hungrig.
	var nilpferd := Color(0.55, 0.45, 0.42)
	var loewe := Color(0.88, 0.66, 0.3)
	var krokodil := Color(0.3, 0.52, 0.25)
	var lauf := sin(uhr * 10.0) * 5.0
	Zeichnen.ellipse(self, fuss + Vector2(0, -2), Vector2(80, 12), Color(0, 0, 0, 0.3))
	for x in [-50, -30, 25, 45]:
		var dx := lauf if x % 2 == 0 else -lauf
		draw_rect(Rect2(fuss + Vector2(x - 8 + dx, -42), Vector2(16, 42)), loewe.darkened(0.15) if x > 0 else nilpferd.darkened(0.15))
	Zeichnen.ellipse(self, fuss + Vector2(-38, -58), Vector2(46, 32), nilpferd)  # Hinterteil (Nilpferd)
	for k in 5:
		draw_circle(fuss + Vector2(-60 + k * 10, -66 + (k % 2) * 8), 3, nilpferd.darkened(0.2))
	Zeichnen.ellipse(self, fuss + Vector2(20, -62), Vector2(40, 30), loewe)        # Vorderteil (Löwe)
	for k in 9:  # Mähne
		var w := -PI * 0.9 + k * 0.25
		draw_line(fuss + Vector2(48, -82), fuss + Vector2(48, -82) + Vector2.from_angle(w) * 38, loewe.darkened(0.35), 6)
	draw_circle(fuss + Vector2(48, -82), 26, loewe.darkened(0.25))
	var maul_auf := ammit_maul * 0.5
	var kopf := fuss + Vector2(60, -84)
	draw_set_transform(kopf, -maul_auf)  # Oberkiefer (Krokodil)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -14), Vector2(74, -4), Vector2(76, 2), Vector2(0, 4)]), krokodil)
	for k in 6:
		draw_colored_polygon(PackedVector2Array([Vector2(12 + k * 11, 2), Vector2(18 + k * 11, 2), Vector2(15 + k * 11, 9)]), Color.WHITE)
	for k in 4:
		draw_circle(Vector2(20 + k * 13, -6), 2.5, krokodil.darkened(0.3))
	draw_circle(Vector2(12, -9), 5, Color(0.95, 0.85, 0.2))
	draw_circle(Vector2(13, -9), 2, Color.BLACK)
	draw_set_transform(kopf, maul_auf * 0.6)  # Unterkiefer
	draw_colored_polygon(PackedVector2Array([Vector2(0, 4), Vector2(70, 4), Vector2(70, 10), Vector2(0, 15)]), krokodil.darkened(0.15))
	for k in 5:
		draw_colored_polygon(PackedVector2Array([Vector2(16 + k * 11, 5), Vector2(22 + k * 11, 5), Vector2(19 + k * 11, -1)]), Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0)


func _baue_texte() -> void:
	var ebene := CanvasLayer.new()
	add_child(ebene)

	titel = Label.new()
	titel.size = Vector2(1280, 60)
	titel.position = Vector2(0, 122)
	titel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titel.add_theme_font_size_override("font_size", 36)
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
