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
	_bereite_tor_vor()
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
	if tor_t >= 0.0:
		tor_t += delta
		if tor_t > tor_dauer:
			tor_t = -1.0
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
	if schritt.has("tor"):   # das Tor zum Binsengefilde öffnet sich
		tor_t = 0.0
		tor_dauer = float(schritt["dauer"]) * lese_tempo
		tor_nummer = int(schritt["tor"])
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
		# Erst weiter, wenn die Stimme fertig ist (höchstens 10 Sekunden extra), dann kurz Luft holen
		if Spiel.spricht():
			var extra := 0.0
			while Spiel.spricht() and extra < 10.0:
				await get_tree().create_timer(0.1).timeout
				extra += 0.1
			await get_tree().create_timer(0.4).timeout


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
	if tor_t >= 0.0:
		_male_tor_animation()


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


# ---------- Anubis und Thot, gemalt wie auf ägyptischen Wandbildern ----------
# Kopf und Beine im Profil, Schultern von vorne, ein Fuß vor dem anderen, dunkle Umrisslinien.
# r = Blickrichtung: +1 schaut nach rechts, -1 nach links.

const UMRISS := Color(0.06, 0.04, 0.03, 0.85)
const HAUT_GOTT := Color(0.55, 0.3, 0.17)   # rotbraune Haut, wie auf den Wandbildern


# Punkt in "Figuren-Einheiten" (ähnlich wie Zeichnen.person) in Bildschirm-Koordinaten umrechnen
func _gp(fuss: Vector2, s: float, r: float, x: float, y: float) -> Vector2:
	return fuss + Vector2(x * r, y) * s


func _gpoly(fuss: Vector2, s: float, r: float, punkte: Array, farbe: Color, umriss := true) -> void:
	var p := PackedVector2Array()
	for xy in punkte:
		p.append(_gp(fuss, s, r, xy[0], xy[1]))
	draw_colored_polygon(p, farbe)
	if umriss:
		p.append(p[0])
		draw_polyline(p, UMRISS, maxf(1.2, 0.45 * s), true)


func _garm(fuss: Vector2, s: float, r: float, punkte: Array) -> void:
	var p := PackedVector2Array()
	for xy in punkte:
		p.append(_gp(fuss, s, r, xy[0], xy[1]))
	draw_polyline(p, UMRISS, 5.6 * s, true)
	draw_polyline(p, HAUT_GOTT, 4.4 * s, true)


# Schreitender Götterkörper mit Faltenschurz, Gürtel und breitem Perlenkragen
func _goetter_profil(fuss: Vector2, s: float, r: float) -> void:
	_gpoly(fuss, s, r, [[-7, -25], [-1, -25], [-3, -2], [-7, -2]], HAUT_GOTT.darkened(0.15))   # hinteres Bein
	_gpoly(fuss, s, r, [[-11, -2.5], [-2, -2.5], [-1, 0], [-11, 0]], HAUT_GOTT.darkened(0.15))  # hinterer Fuß
	_gpoly(fuss, s, r, [[-1, -25], [5, -25], [10, -2], [5, -2]], HAUT_GOTT)                     # vorderes Bein
	_gpoly(fuss, s, r, [[4, -2.5], [14, -2.5], [15, 0], [4, 0]], HAUT_GOTT)                     # vorderer Fuß
	_gpoly(fuss, s, r, [[-9, -46], [8, -46], [11, -23], [-10, -21]], LEINEN)                     # Schurz
	_gpoly(fuss, s, r, [[2, -45], [9, -45], [13, -19], [6, -19]], Color(0.92, 0.89, 0.8))       # vordere Schurzfalte
	for k in 4:
		draw_line(_gp(fuss, s, r, 3.5 + k * 2, -44), _gp(fuss, s, r, 6.5 + k * 2, -20), Color(0.75, 0.72, 0.62), 0.5 * s)
	_gpoly(fuss, s, r, [[-9, -46], [8, -46], [10, -63], [-10, -63]], HAUT_GOTT)                  # Oberkörper
	draw_arc(_gp(fuss, s, r, 2, -52), 3.5 * s, 0.3, PI - 0.3, 8, HAUT_GOTT.darkened(0.3), 0.5 * s)  # Brust
	_gpoly(fuss, s, r, [[-9.5, -47.5], [8.5, -47.5], [8.5, -44.5], [-9.5, -44.5]], GOLD)         # Gürtel
	# Breiter Kragen (Usech) aus Perlenreihen
	var hals := _gp(fuss, s, r, 0, -64)
	var reihen := [Color(0.15, 0.35, 0.7), GOLD, Color(0.7, 0.18, 0.12), Color(0.2, 0.55, 0.4), GOLD]
	for k in reihen.size():
		draw_arc(hals, (3.5 + k * 1.5) * s, 0.15, PI - 0.15, 20, reihen[k], 1.6 * s)
	for k in 9:   # Tropfen am Kragenrand
		var winkel := 0.25 + k * (PI - 0.5) / 8.0
		draw_circle(hals + Vector2.from_angle(winkel) * 11.2 * s, 0.9 * s, GOLD)
	_gpoly(fuss, s, r, [[-2.5, -68], [2.5, -68], [2.5, -63.5], [-2.5, -63.5]], HAUT_GOTT, false)  # Hals


# Gestreifte Perücke (blau-gold), hängt hinter dem Kopf auf die Schulter
func _perucke(fuss: Vector2, s: float, r: float, oben := -80.0, breite := 9.0) -> void:
	_gpoly(fuss, s, r, [[-7, oben], [-7 + breite, oben - 1], [-6 + breite, -60], [-8, -60]], Color(0.12, 0.25, 0.55))
	var streifen := int((-60.0 - oben) / 3.2)
	for k in streifen:
		var y := oben + 2.0 + k * 3.2
		draw_line(_gp(fuss, s, r, -7.5, y), _gp(fuss, s, r, -7.5 + breite, y - 0.3), GOLD, 0.9 * s)


func _male_anubis(fuss: Vector2) -> void:
	var s := 2.7
	var r := 1.0   # schaut nach rechts zur Waage
	var schwarz := Color(0.05, 0.05, 0.07)
	# Was-Zepter in der hinteren Hand: langer Stab mit Tierkopf oben und Gabel unten
	var oben := _gp(fuss, s, r, -13, -96)
	var unten := _gp(fuss, s, r, -13, 0)
	draw_line(oben, unten, UMRISS, 2.6 * s)
	draw_line(oben, unten, GOLD, 1.6 * s)
	_gpoly(fuss, s, r, [[-13.5, -96], [-8, -99], [-7, -97], [-12.5, -94]], GOLD)    # Tierkopf
	_gpoly(fuss, s, r, [[-13.5, 0], [-16, 3], [-13, 1.5], [-10, 3], [-12.5, 0]], GOLD)  # Gabel
	_garm(fuss, s, r, [[-8, -61], [-12, -50], [-13, -40]])   # hinterer Arm hält das Zepter
	draw_circle(_gp(fuss, s, r, -13, -40), 2.3 * s, HAUT_GOTT)

	_goetter_profil(fuss, s, r)
	_perucke(fuss, s, r)
	# Schakalkopf
	_gpoly(fuss, s, r, [[-6, -84], [-7.5, -101], [-1, -85]], schwarz)               # hinteres Ohr
	_gpoly(fuss, s, r, [[-6, -76], [-4, -82], [2, -83], [6, -80], [18, -74.5], [19, -72], [17, -70.5],
		[9, -70], [4, -67], [-3, -67], [-6, -71]], schwarz)                           # Kopf mit langer Schnauze
	_gpoly(fuss, s, r, [[-2, -82], [1, -102], [5, -81]], schwarz)                    # vorderes Ohr
	_gpoly(fuss, s, r, [[0, -84], [1.3, -97], [3.2, -83.5]], Color(0.45, 0.18, 0.12), false)   # Ohr innen
	draw_line(_gp(fuss, s, r, 17, -70.8), _gp(fuss, s, r, 9, -71), Color(0.35, 0.3, 0.3), 0.5 * s)   # Maul
	draw_circle(_gp(fuss, s, r, 18.6, -72.8), 1.0 * s, Color(0.3, 0.28, 0.3))       # Nase
	# Auge mit goldener Iris und Kajal-Strich nach hinten
	_gpoly(fuss, s, r, [[4, -76.5], [6.5, -78], [9, -76.5], [6.5, -75.5]], GOLD, false)
	draw_circle(_gp(fuss, s, r, 6.8, -76.8), 0.7 * s, Color.BLACK)
	draw_line(_gp(fuss, s, r, 4, -76.5), _gp(fuss, s, r, -1, -76), GOLD.darkened(0.2), 0.6 * s)
	# Goldener Kopfreif und Halsband
	draw_line(_gp(fuss, s, r, -6, -80.5), _gp(fuss, s, r, 3, -82), GOLD, 1.0 * s)
	# Vorderer Arm greift zur Waage
	_garm(fuss, s, r, [[8, -61], [15, -53], [24, -62]])
	draw_circle(_gp(fuss, s, r, 24.5, -62.5), 2.3 * s, HAUT_GOTT)
	for punkt in [[13.5, -55], [-11.5, -48]]:   # Armreifen
		draw_circle(_gp(fuss, s, r, punkt[0], punkt[1]), 2.0 * s, GOLD)


func _male_thot(fuss: Vector2) -> void:
	var s := 2.7
	var r := -1.0   # schaut nach links zur Waage
	var kopf_farbe := Color(0.07, 0.08, 0.12)
	_garm(fuss, s, r, [[-8, -61], [-6, -51], [4, -50]])   # hinterer Arm hält die Schreibpalette
	_goetter_profil(fuss, s, r)
	# Schreibpalette mit zwei Tintennäpfchen (rot und schwarz)
	_gpoly(fuss, s, r, [[2, -53], [19, -56], [19.5, -53.5], [2.5, -50.5]], Color(0.93, 0.85, 0.62))
	draw_circle(_gp(fuss, s, r, 15.5, -54.2), 0.9 * s, Color(0.75, 0.1, 0.08))
	draw_circle(_gp(fuss, s, r, 17.8, -54.6), 0.9 * s, Color.BLACK)
	draw_circle(_gp(fuss, s, r, 4, -50.5), 2.3 * s, HAUT_GOTT)
	_perucke(fuss, s, r, -75.0, 6.5)   # schmaler, damit der kleine Ibiskopf zur Geltung kommt
	# Ibiskopf: kleiner Kopf, langer gebogener Schnabel
	_gpoly(fuss, s, r, [[-5, -72], [-4, -79], [1, -82], [5, -79], [6, -74], [3, -69], [-3, -67]], kopf_farbe)
	var oben_kante := []
	var unten_kante := []
	for i in 13:   # Schnabel: Oberkante und Unterkante, nach vorne dünner werdend
		var t := i / 12.0
		var x := 5.0 + t * 22.0
		var y := -77.0 + t * t * 15.0
		var dicke := 2.4 * (1.0 - t) + 0.4
		oben_kante.append([x, y - dicke * 0.5])
		unten_kante.push_front([x, y + dicke * 0.5])
	_gpoly(fuss, s, r, oben_kante + unten_kante, Color(0.12, 0.11, 0.1))
	draw_circle(_gp(fuss, s, r, 2.5, -77.5), 1.4 * s, Color(0.95, 0.9, 0.7))   # Auge
	draw_circle(_gp(fuss, s, r, 2.7, -77.5), 0.6 * s, Color.BLACK)
	draw_line(_gp(fuss, s, r, -4, -76), _gp(fuss, s, r, 1, -77.5), GOLD.darkened(0.2), 0.5 * s)
	# Mondsichel und Mondscheibe über dem Kopf
	var mond := _gp(fuss, s, r, 0, -91)
	draw_arc(mond + Vector2(0, 2.5) * s, 7.0 * s, 0.15, PI - 0.15, 16, UMRISS, 2.8 * s)
	draw_arc(mond + Vector2(0, 2.5) * s, 7.0 * s, 0.15, PI - 0.15, 16, Color(0.95, 0.95, 0.85), 1.8 * s)
	draw_circle(mond, 5.0 * s, UMRISS)
	draw_circle(mond, 4.4 * s, Color(0.98, 0.88, 0.45))
	# Vorderer Arm schreibt mit der Binse (bewegt sich ein bisschen)
	var schreiben := sin(uhr * 9.0) * 1.5
	_garm(fuss, s, r, [[8, -61], [13, -53], [14 + schreiben, -57]])
	var hand := _gp(fuss, s, r, 14 + schreiben, -57)
	draw_line(hand, hand + Vector2(-2 * r, 9) * s, Color(0.5, 0.35, 0.15), 0.9 * s)   # Schreibbinse
	draw_circle(hand, 2.3 * s, HAUT_GOTT)
	for punkt in [[12.5, -55], [-6.5, -53]]:   # Armreifen
		draw_circle(_gp(fuss, s, r, punkt[0], punkt[1]), 2.0 * s, GOLD)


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


# =================================================================
#  DAS TOR ZUM BINSENGEFILDE
#  Eine große Animation über dem ganzen Bild (etwa 10 Sekunden):
#  dunkel werden -> Tempeltor -> Licht durch den Spalt -> Torflügel öffnen sich ->
#  Flug durchs Tor -> das Binsengefilde, der Spieler geht mit Horus hinein -> zurück in die Halle
# =================================================================

var tor_t := -1.0         # Zeit seit Beginn (-1 = keine Animation)
var tor_dauer := 10.0
var tor_nummer := 0       # welcher Spieler ins Binsengefilde geht
var aaru_voegel := []
var aaru_funken := []
var aaru_palmen := []


func _bereite_tor_vor() -> void:
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 11
	for i in 9:
		aaru_voegel.append([Vector2(zufall.randf_range(-200, 1280), zufall.randf_range(80, 300)), zufall.randf_range(30, 70), zufall.randf_range(0, TAU)])
	for i in 70:
		aaru_funken.append([Vector2(zufall.randf_range(420, 860), zufall.randf_range(250, 720)), zufall.randf_range(20, 80), zufall.randf_range(0, TAU)])
	for seite: float in [-1.0, 1.0]:
		for k in 4:   # Palmen links und rechts, nach hinten kleiner
			var tiefe := k / 3.0
			aaru_palmen.append([Vector2(640 + seite * lerpf(560, 170, tiefe), lerpf(700, 395, tiefe)), lerpf(1.6, 0.35, tiefe)])


func _weich(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _male_tor_animation() -> void:
	var t := tor_t
	var ende := tor_dauer
	# Schwarzblende: rein (0–0.6 s), am Ende raus (letzte 1.2 s)
	var schwarz := 0.0
	if t < 0.6:
		schwarz = t / 0.6
	elif t < 1.2:
		schwarz = 1.0 - (t - 0.6) / 0.6
	elif t > ende - 1.2 and t < ende - 0.6:
		schwarz = (t - (ende - 1.2)) / 0.6
	elif t >= ende - 0.6:
		schwarz = 1.0 - (t - (ende - 0.6)) / 0.6

	var tor_zu_sehen := t >= 0.6 and t < ende - 0.6
	if tor_zu_sehen:
		var oeffnen := _weich((t - 1.9) / 2.7)
		var flug := _weich((t - 4.6) / 1.8)
		var gehen := clampf((t - 6.3) / (ende - 1.2 - 6.3), 0.0, 1.0)
		_male_aaru(gehen)
		if flug < 1.0:
			# Durch das Tor fliegen: alles um die Tormitte herum vergrößern
			var skala := 1.0 + flug * flug * 3.5
			var mitte := Vector2(640, 430)
			draw_set_transform(mitte * (1.0 - skala), 0.0, Vector2(skala, skala))
			_male_tor_bau(oeffnen, t)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# Helles Licht aus der Öffnung, wird beim Durchfliegen schwächer
		var hell := oeffnen * (1.0 - flug) + flug * (1.0 - flug) * 2.0
		if hell > 0.01:
			_leuchten(Vector2(640, 420), 420, Color(1, 0.95, 0.75, 0.8 * hell))
			for k in 14:   # Lichtstrahlen
				var winkel := -PI / 2.0 + (k - 6.5) * 0.2 + sin(uhr * 0.7 + k) * 0.03
				var spitze := Vector2(640, 430) + Vector2.from_angle(winkel) * 900
				var seite := Vector2.from_angle(winkel).orthogonal() * 40
				draw_colored_polygon(PackedVector2Array([Vector2(640, 430), spitze + seite, spitze - seite]), Color(1, 0.95, 0.7, 0.07 * hell))
		# Goldene Funken steigen auf
		for f: Array in aaru_funken:
			var hoehe := fmod(t * float(f[1]), 520.0)
			var ort: Vector2 = f[0] - Vector2(sin(t * 2.0 + f[2]) * 8.0, hoehe)
			draw_circle(ort, 2.2, Color(1, 0.9, 0.45, 0.8 * maxf(oeffnen, 0.15) * (1.0 - hoehe / 520.0)))
	if schwarz > 0.0:
		draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, clampf(schwarz, 0.0, 1.0)))


# Das Tempeltor: zwei Pylon-Türme, Querbalken mit geflügelter Sonne, zwei Torflügel
func _male_tor_bau(oeffnen: float, t: float) -> void:
	var stein := Color(0.8, 0.66, 0.44)
	var stein_dunkel := Color(0.62, 0.48, 0.3)
	var oben := 170.0     # Oberkante der Toröffnung
	var links := 420.0
	var rechts := 860.0
	# Himmel über den Türmen (früher Morgen)
	_verlauf(Rect2(-400, -400, 2080, 520), Color(0.1, 0.08, 0.25), Color(0.55, 0.3, 0.45))
	# Zwei Pylon-Türme (schräge Seiten wie bei echten Tempeln)
	for seite: float in [-1.0, 1.0]:
		var innen := 640.0 + seite * 220.0
		var aussen := 640.0 + seite * 700.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(innen, 40), Vector2(aussen - seite * 60, 90), Vector2(aussen, 760), Vector2(innen, 760),
		]), stein)
		draw_line(Vector2(innen, 40), Vector2(aussen - seite * 60, 90), stein.lightened(0.2), 8)   # Gesims
		# Eingemeißelte Hieroglyphen-Spalten
		for spalte in 3:
			var x := innen + seite * (70 + spalte * 70)
			for zeile in 8:
				_glyphe(Vector2(x, 140 + zeile * 62), (spalte * 3 + zeile) % 5)
		# Fahnenmasten mit wehenden Wimpeln
		var mast := innen + seite * 25
		draw_line(Vector2(mast, 760), Vector2(mast, -60), Color(0.4, 0.25, 0.12), 7)
		var wimpel := PackedVector2Array()
		for i in 9:
			var w := i / 8.0
			wimpel.append(Vector2(mast + seite * w * 70, -50 + sin(uhr * 5 + w * 4) * 7 * w))
		for i in range(8, -1, -1):
			var w := i / 8.0
			wimpel.append(Vector2(mast + seite * w * 70, -26 + sin(uhr * 5 + w * 4) * 7 * w))
		draw_colored_polygon(wimpel, ROT if seite < 0 else BLAU)
		# Feuerschale vor dem Turm
		_male_fackel(Vector2(innen + seite * 140, 700))
	# Querbalken mit geflügelter Sonnenscheibe
	draw_rect(Rect2(links - 30, 60, rechts - links + 60, oben - 60), stein_dunkel)
	draw_rect(Rect2(links - 40, 50, rechts - links + 80, 18), stein.lightened(0.15))
	_male_sonnenscheibe(Vector2(640, 112))
	# Was hinter dem Tor liegt, sieht man nur durch die Öffnung: davor ein heller Lichtvorhang
	var vorhang := 1.0 - oeffnen
	draw_rect(Rect2(links, oben, rechts - links, 720 - oben + 40), Color(1, 0.95, 0.8, 0.35 * vorhang))
	# Torflügel aus Zedernholz mit Goldbändern; sie drehen sich um die äußeren Angeln
	var breite := (rechts - links) / 2.0
	var winkel := oeffnen * 1.4
	for seite: float in [-1.0, 1.0]:
		var angel := links if seite < 0 else rechts
		var w := breite * cos(winkel)
		var innen := angel - seite * w
		var hoch := sin(winkel) * 55.0   # die innere Kante kommt auf uns zu und wirkt größer
		var holz := Color(0.42, 0.24, 0.12).darkened(0.35 * sin(winkel))
		var tuer := PackedVector2Array([Vector2(angel, oben), Vector2(innen, oben - hoch), Vector2(innen, 760 + hoch), Vector2(angel, 760)])
		draw_colored_polygon(tuer, holz)
		draw_polyline(PackedVector2Array([tuer[0], tuer[1], tuer[2], tuer[3], tuer[0]]), Color(0.2, 0.1, 0.05), 3)
		for band in 5:   # Goldbänder
			var anteil := 0.1 + band * 0.2
			var a := Vector2(angel, lerpf(oben, 760, anteil))
			var b := Vector2(innen, lerpf(oben - hoch, 760 + hoch, anteil))
			draw_line(a, b, GOLD, 7)
			for niete in 4:
				draw_circle(a.lerp(b, (niete + 0.5) / 4.0), 4, GOLD.lightened(0.3))
		if w > 30:   # großes goldenes Ankh in der Mitte jedes Flügels
			var m := Vector2((angel + innen) / 2.0, lerpf(oben, 760, 0.42))
			var schmal := cos(winkel)
			draw_arc(m + Vector2(0, -50), 26, 0, TAU, 24, GOLD, 9)
			draw_rect(Rect2(m + Vector2(-5, -24), Vector2(10, 100)), GOLD)
			draw_rect(Rect2(m + Vector2(-40 * schmal, -14), Vector2(80 * schmal, 11)), GOLD)
	# Bevor sich die Flügel öffnen: goldenes Licht dringt durch den Spalt
	var spalt := _weich((t - 0.9) / 1.0) * (1.0 - oeffnen)
	if spalt > 0.0:
		draw_rect(Rect2(637, oben, 6, 720 - oben), Color(1, 0.97, 0.8, spalt))
		_leuchten(Vector2(640, 430), 160, Color(1, 0.9, 0.55, 0.6 * spalt))


# Das Binsengefilde (Aaru): ewiger Sommer am Nil
func _male_aaru(gehen: float) -> void:
	var horizont := 400.0
	_verlauf(Rect2(0, 0, 1280, horizont), Color(0.3, 0.55, 0.95), Color(1.0, 0.86, 0.6))
	# Sonnenscheibe des Ra mit kreisenden Strahlen
	var sonne := Vector2(640, 250)
	for k in 16:
		var winkel := uhr * 0.15 + k * TAU / 16.0
		var seite := Vector2.from_angle(winkel).orthogonal() * 18
		var spitze := sonne + Vector2.from_angle(winkel) * 260
		draw_colored_polygon(PackedVector2Array([sonne + seite, spitze, sonne - seite]), Color(1, 0.93, 0.6, 0.18))
	_leuchten(sonne, 150, Color(1, 0.92, 0.6, 0.9))
	draw_circle(sonne, 62, Color(1.0, 0.8, 0.3))
	draw_circle(sonne, 52, Color(1.0, 0.92, 0.6))
	# Ferne Hügel
	var huegel := PackedVector2Array([Vector2(0, horizont)])
	for i in 17:
		huegel.append(Vector2(i * 80, horizont - 18 - sin(i * 1.3) * 12))
	huegel.append(Vector2(1280, horizont))
	draw_colored_polygon(huegel, Color(0.55, 0.6, 0.75))
	# Felder in Streifen, die zum Horizont hin enger werden
	var fluchtpunkt := Vector2(640, horizont)
	for k in 14:
		var y0 := horizont + pow(k / 14.0, 1.8) * 330
		var y1 := horizont + pow((k + 1) / 14.0, 1.8) * 330
		var farbe: Color = [Color(0.3, 0.62, 0.25), Color(0.85, 0.72, 0.3), Color(0.38, 0.7, 0.3)][k % 3]
		draw_rect(Rect2(0, y0, 1280, y1 - y0 + 1), farbe)
	for k in 13:   # Kanäle, die auf den Horizont zulaufen
		var unten := Vector2(-600 + k * 210, 730)
		draw_line(fluchtpunkt, unten, Color(0.35, 0.6, 0.85, 0.7), 3)
	# Der Nil schlängelt sich vom Horizont nach vorne
	var links_ufer := PackedVector2Array()
	var rechts_ufer := PackedVector2Array()
	for i in 21:
		var a := i / 20.0
		var y := horizont + a * a * 330
		var x := 640 + sin(a * 5.0 + 0.6) * 160 * a + 260 * a
		var halb := 6 + a * 90
		links_ufer.append(Vector2(x - halb, y))
		rechts_ufer.append(Vector2(x + halb, y))
	var fluss := links_ufer.duplicate()
	for i in range(rechts_ufer.size() - 1, -1, -1):
		fluss.append(rechts_ufer[i])
	draw_colored_polygon(fluss, Color(0.25, 0.5, 0.85))
	for i in 12:   # Glitzern auf dem Wasser
		var a := fmod(i * 0.083 + uhr * 0.04, 1.0)
		var punkt := links_ufer[int(a * 20)].lerp(rechts_ufer[int(a * 20)], 0.3 + 0.4 * sin(i * 2.1) * 0.5 + 0.2)
		draw_line(punkt, punkt + Vector2(10 + a * 20, 0), Color(1, 1, 1, 0.6), 2)
	# Palmen
	for p: Array in aaru_palmen:
		_male_aaru_palme(p[0], p[1])
	# Vögel ziehen über den Himmel
	for v: Array in aaru_voegel:
		var start_ort: Vector2 = v[0]
		var ort := Vector2(fmod(start_ort.x + uhr * float(v[1]) + 200.0, 1680.0) - 200.0, start_ort.y + sin(uhr * 2.0 + float(v[2])) * 6.0)
		var schlag := sin(uhr * 9.0 + float(v[2])) * 6.0
		draw_polyline(PackedVector2Array([ort + Vector2(-12, -schlag), ort, ort + Vector2(12, -schlag)]), Color(0.2, 0.15, 0.2), 2.5)
	# Lotus und Papyrus im Vordergrund
	for seite: float in [-1.0, 1.0]:
		for k in 6:
			var fuss := Vector2(640 + seite * (520 + k * 22), 735)
			var spitze := fuss + Vector2(seite * (-20 + k * 6), -150 - k * 18)
			draw_line(fuss, spitze, Color(0.2, 0.45, 0.2), 4)
			for b in 7:   # Papyrus-Dolde
				draw_line(spitze, spitze + Vector2.from_angle(-PI / 2 + (b - 3) * 0.35) * 26, Color(0.35, 0.65, 0.3), 3)
		draw_circle(Vector2(640 + seite * 430, 700), 16, Color(0.95, 0.6, 0.75))
		draw_circle(Vector2(640 + seite * 430, 694), 9, Color(1, 0.85, 0.9))
	# Der Spieler geht mit Horus in die Felder hinein (wird dabei kleiner)
	if gehen > 0.0 and tor_nummer >= 0 and tor_nummer < Spiel.spieler.size():
		var info: Dictionary = Spiel.spieler[tor_nummer]
		var weg := _weich(gehen)
		var ort := Vector2(lerpf(560, 600, weg), lerpf(740, 470, weg))
		var groesse := lerpf(2.2, 0.55, weg) * float(info["groesse"])
		var huepf := -absf(sin(uhr * 7.0)) * 4.0 * groesse
		Zeichnen.person(self, ort + Vector2(0, huepf), groesse, LEINEN)
		draw_rect(Rect2(ort + Vector2(-10, -63 + huepf / groesse) * groesse, Vector2(20, 6) * groesse), info["farbe"])
		_male_horus(ort + Vector2(48 * groesse, -huepf), groesse * 1.15)
		draw_line(ort + Vector2(12, -50) * groesse, ort + Vector2(48 * groesse, 0) + Vector2(-12, -50) * groesse * 1.15, Zeichnen.HAUT, 4 * groesse)
		if weg < 0.7:
			var schrift := ThemeDB.fallback_font
			var name_ort := ort + Vector2(-80, -100 * groesse)
			draw_string_outline(schrift, name_ort, info["name"], HORIZONTAL_ALIGNMENT_CENTER, 160, 22, 6, Color.BLACK)
			draw_string(schrift, name_ort, info["name"], HORIZONTAL_ALIGNMENT_CENTER, 160, 22, info["farbe"])


func _male_aaru_palme(fuss: Vector2, g: float) -> void:
	var oben := fuss + Vector2(10, -170) * g
	draw_line(fuss, fuss.lerp(oben, 0.5) + Vector2(-6, 0) * g, Color(0.45, 0.3, 0.15), 12 * g)
	draw_line(fuss.lerp(oben, 0.5) + Vector2(-6, 0) * g, oben, Color(0.45, 0.3, 0.15), 10 * g)
	for k in 8:
		var richtung := Vector2.from_angle(-PI / 2.0 + (k - 3.5) * 0.45 + sin(uhr * 1.5 + k) * 0.04)
		var quer := richtung.orthogonal()
		draw_colored_polygon(PackedVector2Array([
			oben, oben + (richtung * 45 + quer * 14) * g, oben + richtung * 95 * g + Vector2(0, 25) * g * absf(richtung.x),
			oben + (richtung * 45 - quer * 14) * g,
		]), Color(0.2, 0.55, 0.22) if k % 2 == 0 else Color(0.28, 0.65, 0.28))


# Horus: Falkenkopf mit Doppelkrone (rot und weiß)
func _male_horus(fuss: Vector2, g: float) -> void:
	Zeichnen.person(self, fuss, g, LEINEN, HAUT_GOTT, false)
	draw_rect(Rect2(fuss + Vector2(-10, -63) * g, Vector2(20, 5) * g), GOLD)
	var kopf := fuss + Vector2(0, -73) * g
	draw_circle(kopf, 9 * g, Color(0.55, 0.42, 0.25))
	draw_colored_polygon(PackedVector2Array([kopf + Vector2(5, -3) * g, kopf + Vector2(12, 1) * g, kopf + Vector2(6, 5) * g]), Color(0.25, 0.2, 0.15))   # Schnabel
	draw_circle(kopf + Vector2(3, -2) * g, 1.6 * g, Color.BLACK)
	draw_line(kopf + Vector2(3, 0) * g, kopf + Vector2(1, 6) * g, Color(0.1, 0.1, 0.1), 1.2 * g)   # Falkenstreifen
	draw_rect(Rect2(kopf + Vector2(-8, -14) * g, Vector2(16, 7) * g), ROT)               # rote Krone
	draw_colored_polygon(PackedVector2Array([kopf + Vector2(-4, -14) * g, kopf + Vector2(4, -14) * g, kopf + Vector2(2, -30) * g, kopf + Vector2(-2, -30) * g]), LEINEN)   # weiße Krone
