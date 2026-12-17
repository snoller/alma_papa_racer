extends RefCounted
# SETHI, DER FRECHE LEHRLING DES SETH (Computer-Gegner im Dorf)
#
# Sethi ist für das Spiel ein ganz normaler Spieler: Er schickt dieselben Befehle wie
# du mit der Tastatur ("laufen", "aktion", "waehlen", "schubsen"). Nur denkt er sie sich selbst aus.
# Er läuft zu den Begegnungen, entscheidet sich mal gut und mal böse, schubst ab und zu
# und geht nach Hause schlafen, wenn er fertig ist oder du schlafen gehst.

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var tempo := 0.85            # 1.0 = so schnell wie du, kleiner = langsamer
var boese_chance := 0.5      # wie oft er sich für das Böse entscheidet (0 = nie, 1 = immer)
var denkpause := 1.2         # Sekunden, die er bei einer Entscheidung überlegt
var schubs_lust := 0.15      # wie gern er schubst, wenn du nah bist (pro Sekunde)
var gute_sprueche := ["Na gut … heute bin ich mal nett.", "Pff. War nur ein Versehen!", "Erzähl das bloß nicht Seth!"]
var boese_sprueche := ["Hehe, das merkt doch keiner!", "Seth wäre stolz auf mich!", "Pech gehabt!", "Mir doch egal!"]
# ================================================================

const ZELLE := 40.0   # Größe der Kästchen für die Wegsuche

var zustand
var platz := 1
var weg := PackedVector2Array()   # Wegpunkte zum Ziel
var ziel_art := ""                # "", "begegnung" oder "haus"
var ziel_nummer := -1
var pause := 0.0
var schubs_pause := 10.0
var stecken_uhr := 0.0
var letzte_position := Vector2.ZERO
var gitter: AStarGrid2D
var zweig := ""   # was er zuletzt gemacht hat (hilft bei der Fehlersuche)


func _init(neuer_zustand, neuer_platz: int) -> void:
	zustand = neuer_zustand
	platz = neuer_platz
	_baue_gitter()


# Karte in Kästchen teilen; Kästchen mit Häusern, Tempel, Nil usw. sind gesperrt
func _baue_gitter() -> void:
	var groesse: Vector2 = zustand.karte.groesse
	gitter = AStarGrid2D.new()
	gitter.region = Rect2i(0, 0, int(groesse.x / ZELLE), int(groesse.y / ZELLE))
	gitter.cell_size = Vector2(ZELLE, ZELLE)
	gitter.offset = Vector2(ZELLE, ZELLE) / 2.0   # Wegpunkte in der Kästchen-Mitte
	gitter.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	gitter.update()
	for x in gitter.region.size.x:
		for y in gitter.region.size.y:
			var mitte := Vector2(x + 0.5, y + 0.5) * ZELLE
			var gesperrt := mitte.y < 80.0
			for h: Rect2 in zustand.karte.hindernisse:
				if h.grow(22.0).has_point(mitte):
					gesperrt = true
			gitter.set_point_solid(Vector2i(x, y), gesperrt)


func _kaestchen(ort: Vector2) -> Vector2i:
	var k := Vector2i(int(ort.x / ZELLE), int(ort.y / ZELLE))
	k = k.clamp(gitter.region.position, gitter.region.end - Vector2i.ONE)
	if not gitter.is_point_solid(k):
		return k
	for r in range(1, 6):   # das nächste freie Kästchen suchen
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				var n := k + Vector2i(dx, dy)
				if gitter.is_in_boundsv(n) and not gitter.is_point_solid(n):
					return n
	return k


func _plane_weg(ziel: Vector2) -> void:
	var s: Dictionary = zustand.spieler[platz]
	weg = gitter.get_point_path(_kaestchen(s["position"]), _kaestchen(ziel))
	weg.append(ziel)


# Wird jeden Spielschritt aufgerufen (nur beim Chef, also an einem Rechner)
func denke(delta: float) -> void:
	var s: Dictionary = zustand.spieler[platz]
	if zustand.phase != "tag" or s["schlaeft"]:
		zweig = "wartet"
		return
	pause = maxf(pause - delta, 0.0)
	schubs_pause = maxf(schubs_pause - delta, 0.0)

	# Im Gespräch: kurz überlegen, dann entscheiden, dann weiter
	if not s["dialog"].is_empty():
		zweig = "gespraech"
		_laufe(Vector2.ZERO)
		if pause > 0.0:
			return
		if s["dialog"]["phase"] == "frage":
			zustand.befehl(platz, "waehlen", _entscheide(s["dialog"]["begegnung"]))
			pause = 1.6
		else:
			zustand.befehl(platz, "aktion")   # Gespräch beenden
			ziel_art = ""
			pause = 0.4
		return
	if s["taumeln"] > 0.0:
		zweig = "taumelt"
		return

	_vielleicht_schubsen(delta)
	if ziel_art == "" or _ziel_erledigt():
		_neues_ziel()

	# Angekommen? Dann ansprechen oder schlafen gehen
	if ziel_art == "begegnung" and s["naechste"] == ziel_nummer:
		zweig = "angekommen"
		_laufe(Vector2.ZERO)
		if pause <= 0.0:
			zustand.befehl(platz, "aktion")
			pause = denkpause
		return
	if ziel_art == "haus" and s["am_haus"]:
		zweig = "schlafen"
		_laufe(Vector2.ZERO)
		zustand.befehl(platz, "aktion")
		return
	zweig = "unterwegs"
	_folge_weg(delta)


func _ziel_erledigt() -> bool:
	if ziel_art == "begegnung":
		return zustand.begegnungen[ziel_nummer]["erledigt_von"].has(zustand.spieler[platz]["name"]) or _soll_heim()
	return false


func _soll_heim() -> bool:
	var mensch_schlaeft := true
	for i in zustand.spieler.size():
		if i != platz and not zustand.spieler[i]["schlaeft"]:
			mensch_schlaeft = false
	return mensch_schlaeft or zustand.restzeit() < 25.0


func _neues_ziel() -> void:
	var s: Dictionary = zustand.spieler[platz]
	ziel_art = "haus"
	var beste := INF
	if not _soll_heim():
		for k in zustand.begegnungen.size():
			if zustand.begegnungen[k]["erledigt_von"].has(s["name"]):
				continue
			var abstand: float = s["position"].distance_to(zustand.begegnungen[k]["daten"]["ort"])
			if abstand < beste:
				beste = abstand
				ziel_art = "begegnung"
				ziel_nummer = k
	if ziel_art == "begegnung":
		_plane_weg(zustand.begegnungen[ziel_nummer]["daten"]["ort"])
	else:
		_plane_weg(zustand.karte.haustuer())


func _folge_weg(delta: float) -> void:
	var s: Dictionary = zustand.spieler[platz]
	var ort: Vector2 = s["position"]
	# Wie nah er einem Wegpunkt kommen muss, hängt davon ab, wie weit er pro Schritt läuft
	# (sonst zappelt er bei ruckeligen Bildern vor dem Wegpunkt hin und her)
	var schwelle := maxf(14.0, zustand.lauf_tempo * tempo * delta * 1.5)
	while weg.size() > 1 and ort.distance_to(weg[0]) < schwelle:
		weg.remove_at(0)
	if weg.is_empty():
		zweig = "kein_weg"
		_laufe(Vector2.ZERO)
		return
	_laufe((weg[0] - ort).normalized() * tempo)
	# Hängt er fest (z.B. nach einem Schubser)? Dann den Weg neu planen.
	stecken_uhr += delta
	if stecken_uhr > 1.0:
		if ort.distance_to(letzte_position) < 4.0:
			ziel_art = ""
		letzte_position = ort
		stecken_uhr = 0.0


func _laufe(richtung: Vector2) -> void:
	zustand.befehl(platz, "laufen", richtung)


# Gut oder böse? Er würfelt.
func _entscheide(nummer: int) -> int:
	var optionen: Array = zustand.begegnungen[nummer]["daten"]["optionen"]
	var gute := []
	var boese := []
	for n in optionen.size():
		(gute if optionen[n]["gut"] else boese).append(n)
	if not boese.is_empty() and randf() < boese_chance:
		return boese.pick_random()
	return gute.pick_random() if not gute.is_empty() else 0


func _vielleicht_schubsen(delta: float) -> void:
	if schubs_pause > 0.0:
		return
	var s: Dictionary = zustand.spieler[platz]
	for i in zustand.spieler.size():
		var anderer: Dictionary = zustand.spieler[i]
		if i == platz or anderer["schlaeft"] or not anderer["dialog"].is_empty():
			continue
		if s["position"].distance_to(anderer["position"]) < 65.0 and randf() < schubs_lust * delta * boese_chance * 2.0:
			zustand.befehl(platz, "schubsen")
			schubs_pause = 20.0
			return


func spruch(gut: bool) -> String:
	return (gute_sprueche if gut else boese_sprueche).pick_random()
