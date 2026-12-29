extends RefCounted
# EINE PARTIE: Wer ist in welcher Familie, wie lange noch, wer hat gewonnen?
# Das bestimmt nur der "Chef": online der Server, beim Alleine-Spielen das eigene Gerät.
# Nachrichten an die Handys gehen über das Signal "sende" (an 0 = alle).

signal sende(an: int, art: String, daten: Dictionary)

const HausSkript := preload("res://haus.gd")
const KISkript := preload("res://ki.gd")

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
const FAMILIEN := ["Käsekrümel", "Rumpel", "Socke", "Zottel", "Pudding"]
var minuten := 4                 # so lange dauert eine Partie
var ueberfall_bei := 0.5         # nach der Hälfte der Zeit kommt die Verwandtschaft der Mäuse
# ================================================================

const HOECHSTENS := 10
const VORLAUF := 4.0
const TAGES_MINUTEN := 4         # beim Haus des Tages für alle gleich lang

var phase := "lobby"             # lobby -> spiel -> ergebnis -> lobby
var uhr := 0.0
var spieler := {}                # Nummer -> {"name", "farbe", "familie", "siege", "dabei"}
var haeuser := {}                # Familie -> Haus
var computer := {}               # Familie -> Computer-Köpfe (nur Familien ohne Menschen)
var computer_familien := 0       # so viele spielen mit (beim Alleine-Spielen einstellbar)
var tages := false               # "Haus des Tages": eine Familie gegen die Rangliste, alle bekommen dasselbe Haus
var tag := ""
var _ueberfallen := false
var _stand_uhr := 0.0
var _takt := 0


func dauer() -> float:
	return (TAGES_MINUTEN if tages else minuten) * 60.0


# Beim Haus des Tages gehören alle zusammen
func _familie(nr: int) -> int:
	return 0 if tages else spieler[nr]["familie"]


func dazu(nr: int, name: String, farbe: int, gemerkt) -> void:
	var familie := 0
	if gemerkt is Dictionary:
		familie = gemerkt.get("familie", 0)
	else:   # die Familie mit den wenigsten Leuten (erst mal nur zwei Familien füllen)
		var voll := [0, 0]
		for s in spieler.values():
			if s["familie"] < 2:
				voll[s["familie"]] += 1
		familie = 1 if voll[1] < voll[0] else 0
	spieler[nr] = {"name": name, "farbe": farbe, "familie": familie, "siege": gemerkt["siege"] if gemerkt is Dictionary else 0, "dabei": false}
	# Mitten im Spiel dazugekommen: gibt es das Haus schon, darf man gleich mithelfen
	if phase == "spiel" and haeuser.has(_familie(nr)) and not computer.has(_familie(nr)):
		_ins_haus(nr)


# Gibt zurück, was man sich für die Rückkehr merken soll
func weg(nr: int) -> Dictionary:
	var s: Dictionary = spieler[nr]
	if haeuser.has(_familie(nr)):
		haeuser[_familie(nr)].weg(nr)
	spieler.erase(nr)
	return {"familie": s["familie"], "siege": s["siege"]}


func info() -> Dictionary:
	var l := {}
	for nr in spieler:
		l[nr] = spieler[nr].duplicate()
	return {"phase": phase, "minuten": minuten, "tages": tages, "spieler": l}


# Wünsche aus der Lobby
func wunsch(nr: int, was: String, wert: int, ist_chef: bool) -> void:
	match was:
		"farbe":
			spieler[nr]["farbe"] = posmod(wert, 10)
		"familie":
			if phase == "lobby":
				spieler[nr]["familie"] = clampi(wert, 0, FAMILIEN.size() - 1)
		"minuten":
			if ist_chef and phase == "lobby":
				minuten = clampi(wert, 2, 8)
		"tages":
			if ist_chef and phase == "lobby":
				tages = wert == 1
		"start":
			if ist_chef and phase != "spiel":
				start()
		"lobby":
			if ist_chef and phase == "ergebnis":
				zur_lobby()


func zur_lobby() -> void:
	phase = "lobby"
	haeuser.clear()
	computer.clear()
	for s in spieler.values():
		s["dabei"] = false
	sende.emit(0, "lobby", {})


func start() -> void:
	if spieler.is_empty():
		return
	phase = "spiel"
	uhr = -VORLAUF
	_ueberfallen = false
	haeuser.clear()
	computer.clear()
	var saat := randi()
	tag = Time.get_date_string_from_system(true)
	if tages:
		saat = tag.hash()
	var groesse := {}
	for nr in spieler:
		groesse[_familie(nr)] = groesse.get(_familie(nr), 0) + 1
	for f in groesse:
		haeuser[f] = HausSkript.new(f, saat, groesse[f])   # gleiche Saat = für alle gleich viel Unordnung
	# Computer-Familien: so viele wie gewünscht, aber mindestens ein Gegner
	for i in 0 if tages else maxi(computer_familien, 1 if groesse.size() == 1 else 0):
		for f in FAMILIEN.size():
			if not haeuser.has(f):
				haeuser[f] = HausSkript.new(f, saat, 1)
				haeuser[f].dazu(-1 - f, ["Opa Kurt", "Tante Inge", "Onkel Bert", "Oma Lotte", "Cousine Pia"][f], f * 2 + 1)
				var kopf = KISkript.new()
				kopf.fleiss = randf_range(0.35, 0.9)
				kopf.frech = randf_range(0.0, 0.4)
				kopf.grob = randf_range(0.1, 0.8)
				computer[f] = kopf
				break
	for nr in spieler:
		_ins_haus(nr)


func _ins_haus(nr: int) -> void:
	var s: Dictionary = spieler[nr]
	s["dabei"] = true
	var f := _familie(nr)
	haeuser[f].dazu(nr, s["name"], s["farbe"])
	sende.emit(nr, "spiel", {"familie": f, "tages": tages, "tag": tag, "familien": haeuser.keys(), "dauer": dauer(), "uhr": uhr,
		"zustand": haeuser[f].zustand(), "stand": _stand()})


# Jemand hat im Spiel etwas angetippt
func befehl(nr: int, art: String, daten: Dictionary) -> void:
	if phase == "spiel" and uhr >= 0.0 and spieler.has(nr) and haeuser.has(_familie(nr)):
		haeuser[_familie(nr)].auftrag(nr, art, daten)


# Wie steht es bei den anderen?
func _stand() -> Dictionary:
	var s := {}
	for f in haeuser:
		s[f] = {"sauber": haeuser[f].sauberkeit(), "maeuse": haeuser[f].maeuse.size(), "deko": haeuser[f].deko.size()}
	return s


func schritt(delta: float) -> void:
	if phase != "spiel":
		return
	uhr += delta
	if uhr < 0.0:
		return
	for f in haeuser:
		var h = haeuser[f]
		if computer.has(f):
			computer[f].schritt(h, -1 - f, delta)
		h.schritt(delta)
		for e in h.ereignisse:
			if e["art"] == "rueber":
				_zum_nachbarn(f)
	if not _ueberfallen and uhr > dauer() * ueberfall_bei:
		_ueberfallen = true
		for h in haeuser.values():
			h.ueberfall()
	_stand_uhr += delta
	var stand_neu := _stand_uhr > 1.0
	if stand_neu:
		_stand_uhr = 0.0
	_takt += 1
	for nr in spieler:
		if not spieler[nr]["dabei"]:
			continue
		var h = haeuser[_familie(nr)]
		if not h.ereignisse.is_empty():
			sende.emit(nr, "ereignisse", {"liste": h.ereignisse.duplicate()})
		if h.geaendert:
			sende.emit(nr, "haus", h.zustand())
		if stand_neu:
			sende.emit(nr, "stand", {"stand": _stand(), "uhr": uhr})
	for h in haeuser.values():
		h.ereignisse.clear()
		h.geaendert = false
	if uhr >= dauer():
		_auswertung()


# Eine Maus wurde über den Zaun geschmuggelt: ab ins nächste Haus!
func _zum_nachbarn(von: int) -> void:
	var andere := haeuser.keys()
	andere.erase(von)
	if andere.is_empty():
		return
	var wer: int = andere.pick_random()
	haeuser[wer].maus_dazu(120.0, 2)
	haeuser[wer].ereignisse.append({"art": "besuch", "x": 130.0, "e": 2.0, "nr": 0, "text": FAMILIEN[von]})


func _auswertung() -> void:
	phase = "ergebnis"
	var tabelle := []
	for f in haeuser:
		var w: Dictionary = haeuser[f].wertung(dauer())
		w["familie"] = f
		w["leute"] = haeuser[f].leute.values().map(func(p): return {"name": p["name"], "farbe": p["farbe"]})
		w["summe"] = w["schnell"] + w["dauerhaft"] + w["nett"] + w["schoen"]
		tabelle.append(w)
	tabelle.sort_custom(func(a, b): return a["summe"] > b["summe"])
	for s in spieler.values():
		if not tages and s["dabei"] and s["familie"] == tabelle[0]["familie"]:
			s["siege"] += 1
	sende.emit(0, "ergebnis", {"tabelle": tabelle, "tages": tages, "tag": tag})


# Was sich ständig bewegt (15 Mal pro Sekunde, darf auch mal verloren gehen)
func schnell(nr: int) -> PackedFloat32Array:
	if phase != "spiel" or not spieler[nr]["dabei"]:
		return PackedFloat32Array()
	return haeuser[_familie(nr)].bewegung()
