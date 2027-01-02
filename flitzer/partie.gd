extends RefCounted
# EINE PARTIE: Welches Level läuft, welche Gegner sind schon kaputt, wer hat wie viele Leben und Punkte?
# Das bestimmt nur der "Chef": online der Server, beim Alleine-Spielen das eigene Gerät.
# Das eigene Schiff und die Schüsse rechnet jedes Gerät selbst aus und meldet hier nur seine Treffer.
# Nachrichten an die Handys gehen über das Signal "sende" (an 0 = alle).

signal sende(an: int, art: String, daten: Dictionary)

const LevelSkript := preload("res://level.gd")

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
const SCHWER := [   # Leben, wie schnell Gegner schießen, wie viel Punkte zählen, wie viel dicke Gegner aushalten
	{"name": "Leicht", "leben": 5, "schuss": 0.6, "punkte": 0.6, "hart": 0.7},
	{"name": "Normal", "leben": 3, "schuss": 1.0, "punkte": 1.0, "hart": 1.0},
	{"name": "Wild", "leben": 3, "schuss": 1.5, "punkte": 1.5, "hart": 1.15}]
const EXTRA_LEBEN := 60000       # alle so viele Punkte gibt es ein Leben dazu
# ================================================================

const HOECHSTENS := 4
const VORLAUF := 3.0

var phase := "lobby"             # lobby -> spiel -> ergebnis -> lobby
var uhr := 0.0                   # Level-Uhr
var schwer := 1
var level = null
var level_nr := 0                # zählt immer weiter: 0, 1, 2, dann 3 = wieder Level 1, aber schwerer
var spieler := {}                # Nummer -> {"name", "farbe", "schiff", "platz", "dabei", "leben", "punkte", "kaputt", "orte"}
var schaden := {}                # Gegner -> wie viel er schon abbekommen hat
var tot := {}                    # Gegner, die weg sind
var _fertig := -1.0              # läuft, nachdem der Boss besiegt ist
var _melde_uhr := 0.0
var _neuer_schaden := {}


func dazu(nr: int, name: String, farbe: int, gemerkt) -> void:
	var plaetze := range(HOECHSTENS)
	for s in spieler.values():
		plaetze.erase(s["platz"])
	spieler[nr] = {"name": name, "farbe": farbe, "schiff": 0, "platz": plaetze[0], "dabei": false, "leben": 0, "punkte": 0, "kaputt": 0, "orte": PackedFloat32Array([200, 360, 0, 0])}
	if phase == "spiel":   # mitten im Spiel dazukommen geht
		_ins_spiel(nr, gemerkt)


func weg(nr: int) -> Dictionary:
	var s: Dictionary = spieler[nr]
	spieler.erase(nr)
	_alle_raus()
	return {"punkte": s["punkte"], "leben": s["leben"], "partie": level_nr}


func info() -> Dictionary:
	var l := {}
	for nr in spieler:
		l[nr] = spieler[nr].duplicate()
		l[nr].erase("orte")
	return {"phase": phase, "schwer": schwer, "spieler": l}


func wunsch(nr: int, was: String, wert: int, ist_chef: bool) -> void:
	match was:
		"farbe":
			spieler[nr]["farbe"] = posmod(wert, 10)
		"schiff":
			spieler[nr]["schiff"] = clampi(wert, 0, 99)
			if spieler[nr]["dabei"]:   # mitten im Spiel dazugekommen: gleich allen zeigen
				_stand()
		"schwer":
			if ist_chef and phase == "lobby":
				schwer = clampi(wert, 0, SCHWER.size() - 1)
		"start":
			if ist_chef and phase != "spiel":
				start()
		"lobby":
			if ist_chef and phase == "ergebnis":
				zur_lobby()


func zur_lobby() -> void:
	phase = "lobby"
	level = null
	for s in spieler.values():
		s["dabei"] = false
	sende.emit(0, "lobby", {})


func start(ab_level := 0) -> void:
	if spieler.is_empty():
		return
	phase = "spiel"
	_lade_level(ab_level)
	for nr in spieler:
		spieler[nr]["punkte"] = 0
		spieler[nr]["kaputt"] = 0
		_ins_spiel(nr, null)


func _lade_level(nr: int) -> void:
	level_nr = nr
	level = LevelSkript.new(nr % 3, int(nr / 3.0))
	level.hart = SCHWER[schwer]["hart"]
	uhr = -VORLAUF
	schaden.clear()
	tot.clear()
	_neuer_schaden.clear()
	_fertig = -1.0


func _ins_spiel(nr: int, gemerkt) -> void:
	var s: Dictionary = spieler[nr]
	s["dabei"] = true
	s["leben"] = SCHWER[schwer]["leben"]
	if gemerkt is Dictionary:   # war kurz weg: Punkte und Leben behalten
		s["punkte"] = gemerkt.get("punkte", 0)
		s["leben"] = maxi(gemerkt.get("leben", 1), 1)
	sende.emit(nr, "spiel", _alles())
	_stand()


func _alles() -> Dictionary:
	return {"level": level_nr, "uhr": uhr, "schwer": schwer, "tot": tot.keys(), "schaden": schaden.duplicate(), "leute": leute(), "spieler": info()["spieler"]}


func leute() -> int:
	return maxi(spieler.values().filter(func(s): return s["dabei"]).size(), 1)


func _stand() -> void:
	var l := {}
	for nr in spieler:
		var s: Dictionary = spieler[nr]
		if s["dabei"]:
			l[nr] = {"punkte": s["punkte"], "leben": s["leben"], "platz": s["platz"], "name": s["name"], "farbe": s["farbe"], "schiff": s["schiff"]}
	sende.emit(0, "stand", {"spieler": l})


# =================================================================
#  WAS DIE GERÄTE MELDEN
# =================================================================

func befehl(nr: int, art: String, daten: Dictionary) -> void:
	if phase != "spiel" or not spieler.has(nr) or not spieler[nr]["dabei"]:
		return
	var s: Dictionary = spieler[nr]
	match art:
		"treffer":   # {"t": {Gegner: Schaden}}
			var t = daten.get("t")
			if t is Dictionary and t.size() <= 60:
				for id in t:
					_treffer(nr, int(id), clampf(float(t[id]), 0.0, 60.0))
		"kapsel":
			_punkte(s, 250)
			_stand()
		"hin":
			if s["leben"] > 0:
				s["leben"] -= 1
				sende.emit(0, "hin", {"nr": nr, "leben": s["leben"]})
				_stand()
				_alle_raus()


func _treffer(nr: int, id: int, wie_viel: float) -> void:
	if tot.has(id) or not level.gegner.has(id) or wie_viel <= 0.0:
		return
	var e: Dictionary = level.gegner[id]
	var hp: float = level.hp_von(e, leute())
	if hp <= 0.0 or uhr < e["t"] - 1.0:
		return
	schaden[id] = schaden.get(id, 0.0) + wie_viel
	_neuer_schaden[id] = schaden[id]
	if schaden[id] < hp:
		return
	tot[id] = true
	var punkte: int = level.GEGNER[e["art"]]["punkte"]
	for n in spieler:   # wer trifft, bekommt alles, die anderen die Hälfte
		if spieler[n]["dabei"] and spieler[n]["leben"] > 0:
			_punkte(spieler[n], punkte if n == nr else int(punkte / 2.0))
	spieler[nr]["kaputt"] += 1
	var kapsel: bool = e["kapsel"]
	if e["gruppe"] > 0:   # die ganze Staffel erwischt?
		kapsel = level.reihe.all(func(g): return g["gruppe"] != e["gruppe"] or tot.has(g["id"]))
	sende.emit(0, "tot", {"id": id, "nr": nr, "kapsel": kapsel, "punkte": punkte})
	if id == level.boss:
		_fertig = 0.0
		for g in level.reihe:   # alles andere platzt mit
			tot[g["id"]] = true
		sende.emit(0, "boss_weg", {"nr": nr})
	_stand()


func _punkte(s: Dictionary, wie_viele: int) -> void:
	var alt := int(s["punkte"] / float(EXTRA_LEBEN))
	s["punkte"] += int(wie_viele * SCHWER[schwer]["punkte"] / 10.0) * 10
	if int(s["punkte"] / float(EXTRA_LEBEN)) > alt and s["leben"] > 0:
		s["leben"] += 1


func _alle_raus() -> void:
	if phase != "spiel":
		return
	for s in spieler.values():
		if s["dabei"] and s["leben"] > 0:
			return
	phase = "ergebnis"
	var tabelle := []
	for nr in spieler:
		var s: Dictionary = spieler[nr]
		if s["dabei"]:
			tabelle.append({"nr": nr, "name": s["name"], "farbe": s["farbe"], "schiff": s["schiff"], "punkte": s["punkte"], "kaputt": s["kaputt"]})
	tabelle.sort_custom(func(a, b): return a["punkte"] > b["punkte"])
	sende.emit(0, "ergebnis", {"tabelle": tabelle, "level": level_nr, "schwer": schwer})


# Wo ist mein Schiff? [x, y, Zustand, Waffen]
func standort(nr: int, wo: PackedFloat32Array) -> void:
	if spieler.has(nr) and wo.size() == 4:
		spieler[nr]["orte"] = wo


func schritt(delta: float) -> void:
	if phase != "spiel":
		return
	uhr += delta
	_melde_uhr += delta
	if _melde_uhr > 0.25:
		_melde_uhr = 0.0
		if not _neuer_schaden.is_empty() and leute() > 1:   # damit alle sehen, wie weit der Boss schon ist
			sende.emit(0, "schaden", {"s": _neuer_schaden.duplicate()})
			_neuer_schaden.clear()
	if _fertig >= 0.0:
		_fertig += delta
		if _fertig > 5.5:
			_lade_level(level_nr + 1)
			for s in spieler.values():   # wer raus war, darf mit einem Leben wieder mitmachen
				if s["dabei"] and s["leben"] <= 0:
					s["leben"] = 1
			sende.emit(0, "level", _alles())
			_stand()


# Was sich ständig ändert: die Uhr und wo die anderen sind [Uhr, Platz, x, y, Zustand, Waffen, ...]
func schnell(nr: int) -> PackedFloat32Array:
	if phase != "spiel":
		return PackedFloat32Array()
	var z := PackedFloat32Array([uhr])
	for n in spieler:
		if n != nr and spieler[n]["dabei"] and spieler[n]["leben"] > 0:
			z.append(spieler[n]["platz"])
			z.append_array(spieler[n]["orte"])
	return z
