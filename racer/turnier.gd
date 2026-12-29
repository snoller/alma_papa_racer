extends RefCounted
# DAS TURNIER: Wer ist dabei, welches Rennen läuft, wer bekommt wie viele Punkte?
# Das bestimmt nur der "Chef": online der Server, beim Alleine-Spielen das eigene Gerät.
# Wenn etwas passiert, wird ein Ereignis gemeldet, und die Anzeige reagiert darauf.

signal ereignis(art: String, daten: Dictionary)

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var runden := 3             # wie viele Rennen
var fahr_runden := 3        # wie viele Runden pro Rennen
var platz_punkte := [10, 8, 6, 5, 4, 3, 2, 1, 1, 1]
var nachlauf := 25.0        # so lange dürfen die anderen noch fahren, wenn jemand im Ziel ist
var ergebnis_dauer := 9.0
# ================================================================

const VORLAUF := 4.0        # Countdown vor dem Start
const LAENGSTENS := 240.0
const STRECKEN_ZAHL := 3

var phase := "lobby"        # lobby -> rennen -> ergebnis -> (rennen ...) -> ehrung -> lobby
var runde := 0
var uhr := 0.0
var spieler := {}           # Nummer -> {"name", "farbe", "punkte", "dabei", "fertig", "zeit", "x", "beste"}
var strecke_wunsch := -1    # -1 = Zufall, sonst die Nummer der ersten Strecke
var _strecke := 0
var _erster := -1.0
var _warten := 0.0


func dazu(nr: int, name: String, farbe: int, punkte := 0) -> void:
	spieler[nr] = {"name": name, "farbe": farbe, "punkte": punkte, "dabei": false,
		"fertig": false, "zeit": -1.0, "x": 0.0, "beste": -1.0}


func weg(nr: int) -> void:
	spieler.erase(nr)


func start() -> void:
	if not phase in ["lobby", "ehrung"] or spieler.is_empty():
		return
	runde = 0
	_strecke = strecke_wunsch if strecke_wunsch >= 0 else randi() % STRECKEN_ZAHL
	for s in spieler.values():
		s["punkte"] = 0
	_naechste_runde()


func _naechste_runde() -> void:
	runde += 1
	phase = "rennen"
	uhr = -VORLAUF
	_erster = -1.0
	_warten = 0.0
	for s in spieler.values():
		s.merge({"dabei": true, "fertig": false, "zeit": -1.0, "x": -INF, "beste": -1.0}, true)
	ereignis.emit("runde", {"runde": runde, "runden": runden, "strecke": (_strecke + runde - 1) % STRECKEN_ZAHL, "fahr_runden": fahr_runden, "spieler": liste()})


# Was alle über die Spieler wissen dürfen
func liste() -> Dictionary:
	var l := {}
	for nr in spieler:
		var s: Dictionary = spieler[nr]
		l[nr] = {"name": s["name"], "farbe": s["farbe"], "punkte": s["punkte"], "dabei": s["dabei"]}
	return l


# Jemand ist im Ziel (zeit = die eigene Uhr des Spielers, beste = schnellste Runde)
func fertig(nr: int, zeit: float, beste: float) -> void:
	if phase != "rennen" or not spieler.has(nr) or uhr < 0.0:
		return
	var s: Dictionary = spieler[nr]
	if not s["dabei"] or s["fertig"]:
		return
	s["fertig"] = true
	s["zeit"] = zeit if zeit > 5.0 else -1.0
	s["beste"] = beste
	if s["zeit"] > 0.0 and _erster < 0.0:
		_erster = uhr


func schritt(delta: float) -> void:
	uhr += delta
	match phase:
		"rennen":
			var alle := true
			for s in spieler.values():
				if s["dabei"] and not s["fertig"]:
					alle = false
			if alle:
				_warten += delta
			if _warten > 1.5 or uhr > LAENGSTENS or (_erster >= 0.0 and uhr - _erster > nachlauf):
				_auswertung()
		"ergebnis":
			if uhr > ergebnis_dauer:
				if runde >= runden:
					phase = "ehrung"
					uhr = 0.0
					ereignis.emit("ehrung", {"spieler": liste()})
				else:
					_naechste_runde()
		"ehrung":
			if uhr > 40.0:
				zur_lobby()


func zur_lobby() -> void:
	phase = "lobby"
	runde = 0
	for s in spieler.values():
		s["dabei"] = false
	ereignis.emit("lobby", {})


func _auswertung() -> void:
	phase = "ergebnis"
	uhr = 0.0
	var nummern := []
	for nr in spieler:
		if spieler[nr]["dabei"]:
			nummern.append(nr)
	# Erst alle im Ziel (nach Zeit), dann die anderen (wer weiter gekommen ist)
	nummern.sort_custom(func(a, b):
		var sa: Dictionary = spieler[a]
		var sb: Dictionary = spieler[b]
		if (sa["zeit"] > 0.0) != (sb["zeit"] > 0.0):
			return sa["zeit"] > 0.0
		if sa["zeit"] > 0.0:
			return sa["zeit"] < sb["zeit"]
		return sa["x"] > sb["x"])
	var tabelle := []
	for platz in nummern.size():
		var s: Dictionary = spieler[nummern[platz]]
		var p: int = platz_punkte[mini(platz, platz_punkte.size() - 1)]
		var dazu_punkte: int = p if s["zeit"] > 0.0 else int(p / 2.0)   # nicht im Ziel: nur die Hälfte
		s["punkte"] += dazu_punkte
		tabelle.append({"nr": nummern[platz], "name": s["name"], "farbe": s["farbe"], "zeit": s["zeit"],
			"beste": s["beste"], "plus": dazu_punkte, "punkte": s["punkte"]})
	ereignis.emit("ergebnis", {"runde": runde, "runden": runden, "tabelle": tabelle})
