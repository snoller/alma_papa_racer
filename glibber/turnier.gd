extends RefCounted
# DAS TURNIER: Wer ist dabei, welche Runde läuft, wer bekommt wie viele Punkte?
# Das bestimmt nur der "Chef": online der Server, beim Alleine-Spielen das eigene Gerät.
# Wenn etwas passiert, wird ein Ereignis gemeldet, und die Anzeige reagiert darauf.

signal ereignis(art: String, daten: Dictionary)

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var runden := 3
var platz_punkte := [100, 80, 65, 50, 40, 30, 25, 20, 15, 10]
var stern_punkte := 3
var nachlauf := 20.0        # so lange dürfen die anderen noch laufen, wenn jemand im Ziel ist
var ergebnis_dauer := 7.0
# ================================================================

const VORLAUF := 4.0        # Countdown vor dem Start
const LAENGSTENS := 110.0

var phase := "lobby"        # lobby -> rennen -> ergebnis -> (rennen ...) -> ehrung -> lobby
var runde := 0
var uhr := 0.0
var spieler := {}           # Nummer -> {"name", "farbe", "punkte", "dabei", "fertig", "zeit", "x", "sterne"}
var _saat := 0
var _erster := -1.0
var _warten := 0.0


func dazu(nr: int, name: String, farbe: int, punkte := 0) -> void:
	spieler[nr] = {"name": name, "farbe": farbe, "punkte": punkte, "dabei": false,
		"fertig": false, "zeit": -1.0, "x": 0.0, "sterne": 0}


func weg(nr: int) -> void:
	spieler.erase(nr)


func start() -> void:
	if not phase in ["lobby", "ehrung"] or spieler.is_empty():
		return
	runde = 0
	for s in spieler.values():
		s["punkte"] = 0
	_naechste_runde()


func _naechste_runde() -> void:
	runde += 1
	phase = "rennen"
	uhr = -VORLAUF
	_erster = -1.0
	_warten = 0.0
	var letztes_motto := _saat % 4
	_saat = randi() % 1000000000
	if _saat % 4 == letztes_motto:   # nicht zweimal hintereinander das gleiche Motto (siehe strecke.gd)
		_saat += 1
	for s in spieler.values():
		s.merge({"dabei": true, "fertig": false, "zeit": -1.0, "x": 0.0, "sterne": 0}, true)
	ereignis.emit("runde", {"runde": runde, "runden": runden, "saat": _saat, "spieler": liste()})


# Was alle über die Spieler wissen dürfen
func liste() -> Dictionary:
	var l := {}
	for nr in spieler:
		var s: Dictionary = spieler[nr]
		l[nr] = {"name": s["name"], "farbe": s["farbe"], "punkte": s["punkte"], "dabei": s["dabei"]}
	return l


# Jemand ist im Ziel (zeit = die eigene Uhr des Spielers) oder wurde gelöffelt (zeit = -1)
func fertig(nr: int, zeit: float, sterne: int) -> void:
	if phase != "rennen" or not spieler.has(nr) or uhr < 0.0:
		return
	var s: Dictionary = spieler[nr]
	if not s["dabei"] or s["fertig"]:
		return
	s["fertig"] = true
	s["zeit"] = zeit if zeit > 5.0 else -1.0
	s["sterne"] = clampi(sterne, 0, 200)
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
		if s["zeit"] <= 0.0:
			p = int(p / 2.0)   # nicht im Ziel: nur die Hälfte
		var dazu_punkte: int = p + s["sterne"] * stern_punkte
		s["punkte"] += dazu_punkte
		tabelle.append({"nr": nummern[platz], "name": s["name"], "farbe": s["farbe"], "zeit": s["zeit"],
			"sterne": s["sterne"], "plus": dazu_punkte, "punkte": s["punkte"]})
	ereignis.emit("ergebnis", {"runde": runde, "runden": runden, "tabelle": tabelle})
