extends RefCounted
# DER SPIELZUSTAND IN DER DUAT (der Unterwelt der alten Ägypter)
# Die Ba-Seelen müssen durch drei gefährliche Orte, bevor sie zur Halle der zwei Wahrheiten kommen:
#   0: Das erste Tor. Der Wächter lässt nur durch, wer seinen Namen kennt.
#   1: Der See der Krokodile. Nicht schnappen lassen!
#   2: Apophis, die Riesenschlange, und das Tor der zwei Hebel (nur zu zweit zu öffnen).
# Befehle rein ("laufen", "aktion", "waehlen", "start"), Ereignisse raus, wie im Dorf.

signal ereignis(art: String, daten: Dictionary)

const Bewegung := preload("res://bewegung.gd")

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var lauf_tempo := 260.0
var krokodil_tempo := 1.0     # größer = schnellere Krokodile
var apophis_tempo := 1.0      # größer = schnellere Schlange
var einrasten := 4.0          # alleine: so viele Sekunden bleibt eine Hebel-Platte unten

# Der Wächter hat jedes Mal einen anderen Namen. Einer davon wird zufällig ausgesucht,
# die anderen sind die falschen Antworten.
var waechter_namen := ["Der nach hinten schaut", "Der mit dem Messer", "Der das Feuer frisst",
	"Der Schlangenbeißer", "Der mit den Krokodilzähnen", "Der niemals schläft", "Der Donnerbrüller", "Der Schattenfresser"]
var waechter_frage := {}
var rolle_text := ""
# ================================================================

const RAUM := Rect2(40, 110, 1200, 590)
const ORTE := ["Das erste Tor", "Krokodilsee", "Apophis"]
# Raum 0
const WAECHTER := Vector2(905, 280)
const ROLLE := Vector2(640, 620)
const SAEULEN := [Vector2(420, 240), Vector2(420, 540), Vector2(640, 390)]
# Raum 1: Wasserbahnen (x-Mitte) mit Krokodilen
const BAHNEN := [340.0, 480.0, 620.0, 760.0, 900.0]
const BAHN_TEMPO := [150.0, -190.0, 170.0, -210.0, 160.0]
# Raum 2
const PLATTEN := [Vector2(230, 200), Vector2(230, 590)]
const TOR_X := 1000.0

var phase := "intro"   # intro -> spiel -> fertig
var zeit := 0.0
var raum := 0
var tor_offen := false
var rolle_gefunden := false
var platten := [false, false]
var platten_zeit := [0.0, 0.0]   # alleine: wie lange eine Platte noch eingerastet ist
var spieler := []
var punkte := {}   # für die Bestenliste: pro Name {"fehler": .., "erwischt": ..}


func _init(namen: Array = []) -> void:
	if namen.is_empty():
		for s in Spiel.mitspieler():
			namen.append(s["name"])
	_waechter_auswuerfeln()
	for i in namen.size():
		punkte[namen[i]] = {"fehler": 0, "erwischt": 0, "zeit": 0.0}
		spieler.append({"name": namen[i], "position": _startpunkt(i), "richtung": Vector2.ZERO,
			"dialog": {}, "angekommen": false, "schreck": 0.0, "naechste": ""})


func _waechter_auswuerfeln() -> void:
	var namen := waechter_namen.duplicate()
	namen.shuffle()
	var richtig: String = namen[0]
	var optionen := [richtig, namen[1], namen[2]]
	optionen.shuffle()
	waechter_frage = {
		"frage": "HALT! Ich bin der Wächter des ersten Tores.\nNur wer meinen NAMEN kennt, darf hindurch. Wie heiße ich?",
		"optionen": optionen,
		"richtig": optionen.find(richtig),
	}
	rolle_text = "Eine Seite aus eurem Totenbuch!\nDarauf steht: „Der Wächter des ersten Tores heißt: %s.“" % richtig


func _startpunkt(i: int) -> Vector2:
	return Vector2(110, 330 + i * 110)


func hindernisse() -> Array:
	var liste := []
	match raum:
		0:
			liste.append(Rect2(960, 110, 40, 210))
			liste.append(Rect2(960, 440, 40, 260))
			if not tor_offen:
				liste.append(Rect2(960, 320, 40, 120))
			liste.append(Rect2(WAECHTER - Vector2(25, 40), Vector2(50, 50)))
			for s in SAEULEN:
				liste.append(Rect2(s - Vector2(30, 30), Vector2(60, 40)))
		2:
			liste.append(Rect2(TOR_X, 110, 40, 210))
			liste.append(Rect2(TOR_X, 440, 40, 260))
			if not tor_offen:
				liste.append(Rect2(TOR_X, 320, 40, 120))
	return liste


# ---------- Befehle ----------

func befehl(nummer: int, was: String, wert = null) -> void:
	match was:
		"start":
			if phase == "intro":
				phase = "spiel"
				ereignis.emit("los", {})
			elif phase == "fertig":
				ereignis.emit("level_fertig", {})
		"laufen":
			spieler[nummer]["richtung"] = (wert as Vector2).limit_length(1.0)
		"aktion":
			_aktion(nummer)
		"waehlen":
			_waehlen(nummer, int(wert))


func _aktion(nummer: int) -> void:
	var s: Dictionary = spieler[nummer]
	if phase != "spiel" or not s["dialog"].is_empty() or s["angekommen"]:
		return
	match s["naechste"]:
		"rolle":
			rolle_gefunden = true
			ereignis.emit("info", {"text": rolle_text, "ton": "gut", "stimme": "erzaehler"})
		"waechter":
			s["dialog"] = {"frage": "waechter"}
			s["richtung"] = Vector2.ZERO
			ereignis.emit("dialog_offen", {"spieler": nummer, "frage": waechter_frage["frage"],
				"optionen": waechter_frage["optionen"], "stimme": "waechter", "ton": "gong"})


func _waehlen(nummer: int, wahl: int) -> void:
	var s: Dictionary = spieler[nummer]
	if phase != "spiel" or s["dialog"].is_empty() or wahl < 0 or wahl > 2:
		return
	s["dialog"] = {}
	ereignis.emit("dialog_zu", {"spieler": nummer})
	if wahl == waechter_frage["richtig"]:
		tor_offen = true
		ereignis.emit("tor_auf", {"text": "„Richtig! Du kennst meinen Namen. Geht hindurch, ihr Seelen!“"})
	else:
		punkte[s["name"]]["fehler"] += 1
		var tipp := "Ihr habt die Seite doch gelesen …" if rolle_gefunden else "Sucht die Seite aus eurem Totenbuch! Sie liegt hier irgendwo."
		ereignis.emit("meldung", {"spieler": nummer, "text": "„FALSCH!“, brüllt der Wächter.\n" + tipp, "ton": "boese"})


# ---------- Die Zeit läuft (nur beim Chef) ----------

func schritt(delta: float) -> void:
	if phase != "spiel":
		return
	zeit += delta
	var liste := hindernisse()
	for nummer in spieler.size():
		var s: Dictionary = spieler[nummer]
		s["schreck"] = maxf(s["schreck"] - delta, 0.0)
		if s["angekommen"]:
			continue
		punkte[s["name"]]["zeit"] += delta   # eigene Uhr: läuft, bis man selbst am Ziel ist
		if s["dialog"].is_empty() and s["schreck"] <= 0.5:
			s["position"] = Bewegung.schiebe_raus(s["position"] + s["richtung"] * lauf_tempo * delta, 18.0, RAUM, liste)
		_gefahren(nummer)
		_suche_naechste(nummer)
		if s["position"].x > RAUM.end.x - 30 and (raum == 1 or tor_offen):
			s["angekommen"] = true
			ereignis.emit("angekommen", {"spieler": nummer})
	if raum == 2 and not tor_offen:
		for k in 2:
			var drauf := false
			for s in spieler:
				if not s["angekommen"] and s["position"].distance_to(PLATTEN[k]) < 50.0:
					drauf = true
			# Zu zweit muss man gleichzeitig drauf stehen. Alleine rastet die Platte kurz ein.
			if drauf and spieler.size() == 1:
				platten_zeit[k] = einrasten
			else:
				platten_zeit[k] = maxf(platten_zeit[k] - delta, 0.0)
			platten[k] = drauf or platten_zeit[k] > 0.0
		if platten[0] and platten[1]:
			tor_offen = true
			ereignis.emit("tor_auf", {"text": "Rumpel, rumpel … Beide Hebel sind unten. Das Tor geht auf!"})
	var alle := true
	for s in spieler:
		alle = alle and s["angekommen"]
	if alle:
		_naechster_raum()


func _naechster_raum() -> void:
	if raum >= ORTE.size() - 1:
		phase = "fertig"
		ereignis.emit("alles_fertig", {})
		return
	raum += 1
	tor_offen = false
	platten = [false, false]
	platten_zeit = [0.0, 0.0]
	for i in spieler.size():
		spieler[i]["angekommen"] = false
		spieler[i]["position"] = _startpunkt(i)
		spieler[i]["dialog"] = {}
	ereignis.emit("neuer_raum", {"raum": raum})


func _gefahren(nummer: int) -> void:
	var s: Dictionary = spieler[nummer]
	if s["schreck"] > 0.0:
		return
	var p: Vector2 = s["position"]
	var erwischt := ""
	if raum == 1:
		for b in BAHNEN.size():
			if absf(p.x - BAHNEN[b]) < 42.0:
				for y in krokodile(b):
					if absf(p.y - y) < 70.0:
						erwischt = "krokodil"
	elif raum == 2:
		for teil in apophis():
			if p.distance_to(teil) < 36.0:
				erwischt = "apophis"
	if not erwischt.is_empty():
		s["schreck"] = 1.0
		punkte[s["name"]]["erwischt"] += 1
		s["position"] = _startpunkt(nummer)
		ereignis.emit("erwischt", {"spieler": nummer, "von": erwischt})


# Wo die Krokodile in Bahn b gerade sind (y-Werte)
func krokodile(b: int) -> Array:
	var liste := []
	for n in 2:
		var y := fposmod(n * 410.0 + b * 137.0 + BAHN_TEMPO[b] * krokodil_tempo * zeit, 820.0) + 0.0
		liste.append(y)
	return liste


# Die Teile der Schlange Apophis: der erste ist der Kopf
func apophis() -> Array:
	var teile := []
	for k in 14:
		var t := zeit * apophis_tempo - k * 0.11
		teile.append(Vector2(650 + 230 * sin(t * 0.8), 405 + 250 * sin(t * 1.05 + 0.6)))
	return teile


func _suche_naechste(nummer: int) -> void:
	var s: Dictionary = spieler[nummer]
	s["naechste"] = ""
	if raum != 0:
		return
	var p: Vector2 = s["position"]
	if p.distance_to(ROLLE) < 70.0:
		s["naechste"] = "rolle"
	elif p.distance_to(WAECHTER) < 110.0 and not tor_offen:
		s["naechste"] = "waechter"


# ---------- Netz ----------

func stand() -> Dictionary:
	var sp := []
	for s in spieler:
		sp.append({"position": s["position"], "dialog": s["dialog"], "angekommen": s["angekommen"],
			"schreck": s["schreck"], "naechste": s["naechste"]})
	return {"phase": phase, "zeit": zeit, "raum": raum, "tor_offen": tor_offen,
		"rolle_gefunden": rolle_gefunden, "platten": platten, "spieler": sp}


func wende_an(daten: Dictionary) -> void:
	phase = daten["phase"]
	zeit = daten["zeit"]
	raum = daten["raum"]
	tor_offen = daten["tor_offen"]
	rolle_gefunden = daten["rolle_gefunden"]
	platten = daten["platten"]
	for i in daten["spieler"].size():
		spieler[i].merge(daten["spieler"][i], true)
