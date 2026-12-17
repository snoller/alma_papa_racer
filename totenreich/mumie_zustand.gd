extends RefCounted
# DER SPIELZUSTAND IM HAUS DER SCHÖNHEIT (Mumifizierung)
# Wie beim Dorf: Befehle rein ("laufen", "aktion", "waehlen", "start"), Ereignisse raus.
# schritt(delta) lässt die Zeit laufen und wird nur vom Chef aufgerufen
# (an einem Rechner mumie.gd, online der Server).
#
# Die Spieler sind jetzt Ba-Seelen (Seelenvögel). Sie bringen die Dinge in der richtigen
# Reihenfolge zu den beiden Balsamiertischen, damit aus ihren Körpern Mumien werden.

signal ereignis(art: String, daten: Dictionary)

const Bewegung := preload("res://bewegung.gd")

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var lauf_tempo := 280.0
var trocken_dauer := 10.0   # Sekunden für die "40 Tage" im Natron
var wickel_runden := 2.0    # so oft muss man um den Tisch fliegen

# Die Schritte der Mumifizierung, in der richtigen Reihenfolge.
# "teil" ist das Ding, das man dafür zum Tisch bringen muss.
var schritte := [
	{"teil": "wasser", "titel": "Waschen", "ding": "Nilwasser",
		"text": "Zuerst wird der Körper mit Nilwasser gewaschen. Schön sauber für die Ewigkeit!"},
	{"teil": "haken", "titel": "Gehirn raus", "ding": "Haken",
		"text": "Mit dem langen Haken ziehen die Priester das Gehirn durch die NASE heraus. Iiiih!\nDie Ägypter dachten, man denkt mit dem Herzen."},
	{"teil": "kanopen", "titel": "Kanopenkrüge", "ding": "Kanopenkrüge", "frage": true,
		"text": "Leber, Lunge, Magen und Darm kommen in vier Krüge.\nDie vier Söhne des Horus passen darauf auf."},
	{"teil": "natron", "titel": "Natron", "ding": "Natron", "trocknen": true,
		"text": "Der Körper wird in Natron gepackt, ein trockenes Salz.\nJetzt heißt es warten: 40 Tage lang!"},
	{"teil": "binden", "titel": "Einwickeln", "ding": "Leinenbinden", "wickeln": true,
		"text": "Jetzt wird gewickelt! Fliegt um den Tisch herum!\nZu zweit geht es schneller."},
	{"teil": "skarabaeus", "titel": "Herzskarabäus", "ding": "Skarabäus",
		"text": "Der Skarabäus kommt aufs Herz. Darauf steht:\n„Herz, sprich nicht gegen mich beim Totengericht!“"},
	{"teil": "maske", "titel": "Totenmaske", "ding": "goldene Maske",
		"text": "Die goldene Maske! Damit erkennt die Seele ihren Körper immer wieder."},
	{"teil": "totenbuch", "titel": "Totenbuch", "ding": "Totenbuch",
		"text": "Das Totenbuch kommt mit in den Sarg.\nDarin stehen Zaubersprüche für die Reise durchs Totenreich."},
]

# Bei den Kanopenkrügen kommt eine dieser Fragen (zufällig). Die erste Antwort ist die richtige.
var kanopen_fragen := [
	{"frage": "Leber, Lunge, Magen und Darm kommen in die Krüge.\nAber EIN Teil bleibt im Körper. Welcher?",
		"antworten": ["Das Herz", "Die Leber", "Die Lunge"],
		"gut": "Genau! Das Herz bleibt drin.\nOhne Herz kann Anubis nichts wiegen!"},
	{"frage": "Wie viele Kanopenkrüge braucht man?",
		"antworten": ["Vier", "Zwei", "Zehn"],
		"gut": "Richtig! Vier Krüge: für Leber, Lunge, Magen und Darm."},
	{"frage": "Wer passt auf die Kanopenkrüge auf?",
		"antworten": ["Die vier Söhne des Horus", "Die Krokodile vom Nil", "Der Pharao"],
		"gut": "Genau! Amset, Hapi, Duamutef und Kebechsenuef. Ihre Köpfe sind die Deckel."},
	{"frage": "Und wohin kommt das Gehirn?",
		"antworten": ["Es wird weggeworfen", "In einen goldenen Krug", "Es bleibt im Kopf"],
		"gut": "Iiih, ja! Die Ägypter dachten, man denkt mit dem Herzen. Das Gehirn brauchte man nicht."},
]
var kanopen_frage := {}   # die Frage für dieses Spiel (wird in _init() ausgesucht)
# ================================================================

const RAUM := Rect2(40, 110, 1200, 590)
# Wo die Dinge liegen
var stationen := {
	"wasser": Vector2(110, 200), "haken": Vector2(110, 380), "kanopen": Vector2(110, 560),
	"natron": Vector2(1170, 200), "binden": Vector2(1170, 380), "skarabaeus": Vector2(1170, 560),
	"maske": Vector2(530, 650), "totenbuch": Vector2(750, 650),
}
var tisch_mitten := [Vector2(470, 410), Vector2(810, 410)]
const TISCH_GROESSE := Vector2(100, 220)
const PRIESTER := Vector2(640, 290)

var phase := "intro"   # intro -> spiel -> fertig
var zeit := 0.0
var spieler := []
var tische := []
var punkte := {}   # für die Bestenliste: pro Name, was passiert ist (z.B. {"fehler": 1})
var hindernisse := []


func _init(namen: Array = []) -> void:
	if namen.is_empty():
		for s in Spiel.mitspieler():
			namen.append(s["name"])
	for i in namen.size():
		punkte[namen[i]] = {"fehler": 0, "zeit": 0.0}
		spieler.append({
			"name": namen[i], "position": Vector2(560 + i * 160, 560), "richtung": Vector2.ZERO,
			"traegt": "", "dialog": {}, "wickelt": -1, "naechste": "", "winkel": 0.0,
		})
		tische.append({"besitzer": namen[i], "schritt": 0, "trocknen": 0.0, "wickel": 0.0, "wickel_aktiv": false})
	for k in tische.size():
		hindernisse.append(tisch_rect(k))
	_frage_auswuerfeln()
	if namen.size() == 1:   # alleine wickelt man allein
		for schritt in schritte:
			if schritt.get("wickeln", false):
				schritt["text"] = "Jetzt wird gewickelt! Flieg im Kreis um den Tisch herum!\nJe schneller, desto besser."
	for ort in stationen.values():
		hindernisse.append(Rect2(ort - Vector2(30, 20), Vector2(60, 40)))
	hindernisse.append(Rect2(PRIESTER - Vector2(30, 40), Vector2(60, 60)))


func _frage_auswuerfeln() -> void:
	var f: Dictionary = kanopen_fragen.pick_random()
	var optionen: Array = f["antworten"].duplicate()
	optionen.shuffle()
	kanopen_frage = {"frage": f["frage"], "optionen": optionen, "richtig": optionen.find(f["antworten"][0]),
		"falsch": "Nein, das stimmt nicht. Versuch es nochmal!", "gut": f["gut"]}


func tisch_rect(k: int) -> Rect2:
	return Rect2(tisch_mitten[k] - TISCH_GROESSE / 2.0, TISCH_GROESSE)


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
	if phase != "spiel":
		return
	var s: Dictionary = spieler[nummer]
	if not s["dialog"].is_empty():
		return
	var ziel: String = s["naechste"]
	if ziel.begins_with("station:"):
		var teil := ziel.trim_prefix("station:")
		if s["traegt"] == teil:
			s["traegt"] = ""   # zurücklegen
			_meldung(nummer, "Zurückgelegt.", "")
		else:
			s["traegt"] = teil
			_meldung(nummer, "Du hast: %s" % _ding_name(teil), "sprechen")
	elif ziel.begins_with("tisch:"):
		_am_tisch(nummer, int(ziel.trim_prefix("tisch:")))


func _am_tisch(nummer: int, k: int) -> void:
	var s: Dictionary = spieler[nummer]
	var t: Dictionary = tische[k]
	if t["schritt"] >= schritte.size():
		_meldung(nummer, "%s Mumie ist fertig!" % Spiel.genitiv(t["besitzer"]), "")
		return
	if t["trocknen"] > 0.0:
		_meldung(nummer, "Psst … der Körper trocknet noch im Natron.", "")
		return
	var schritt: Dictionary = schritte[t["schritt"]]
	if schritt.get("wickeln", false) and t["wickel_aktiv"]:
		s["wickelt"] = k   # beim Wickeln mithelfen (geht auch ohne Binden in der Hand)
		s["winkel"] = _winkel(s["position"], k)
		_meldung(nummer, "Mitwickeln! Flieg um den Tisch herum!", "sprechen")
		return
	if s["traegt"].is_empty():
		_meldung(nummer, "Hier fehlt noch: %s" % schritt["ding"], "")
		return
	if s["traegt"] != schritt["teil"]:
		_meldung(nummer, "Halt! Erst kommt „%s“.\nDafür brauchst du: %s" % [schritt["titel"], schritt["ding"]], "boese")
		return
	s["traegt"] = ""
	if schritt.get("frage", false):
		s["dialog"] = {"tisch": k}
		s["richtung"] = Vector2.ZERO
		ereignis.emit("dialog_offen", {"spieler": nummer, "frage": kanopen_frage["frage"], "optionen": kanopen_frage["optionen"]})
	elif schritt.get("trocknen", false):
		t["trocknen"] = trocken_dauer
		ereignis.emit("info", {"text": schritt["text"], "ton": "schlafen"})
	elif schritt.get("wickeln", false):
		t["wickel_aktiv"] = true
		t["wickel"] = 0.0
		s["wickelt"] = k
		s["winkel"] = _winkel(s["position"], k)
		ereignis.emit("info", {"text": schritt["text"], "ton": "sprechen"})
	else:
		_schritt_fertig(k)


func _waehlen(nummer: int, wahl: int) -> void:
	var s: Dictionary = spieler[nummer]
	if phase != "spiel" or s["dialog"].is_empty() or wahl < 0 or wahl >= kanopen_frage["optionen"].size():
		return
	var k: int = s["dialog"]["tisch"]
	if wahl == kanopen_frage["richtig"]:
		s["dialog"] = {}
		ereignis.emit("dialog_zu", {"spieler": nummer})
		_meldung(nummer, kanopen_frage["gut"], "gut")
		_schritt_fertig(k)
	else:
		punkte[s["name"]]["fehler"] += 1
		ereignis.emit("dialog_offen", {"spieler": nummer, "frage": kanopen_frage["falsch"], "optionen": kanopen_frage["optionen"], "ton": "boese"})


func _eigene_mumie_fertig(name: String) -> bool:
	for t in tische:
		if t["besitzer"] == name:
			return t["schritt"] >= schritte.size()
	return true


func _schritt_fertig(k: int) -> void:
	var t: Dictionary = tische[k]
	var schritt: Dictionary = schritte[t["schritt"]]
	t["schritt"] += 1
	ereignis.emit("schritt_fertig", {"tisch": k, "text": schritt["text"]})
	for t2 in tische:
		if t2["schritt"] < schritte.size():
			return
	phase = "fertig"
	for s in spieler:
		s["richtung"] = Vector2.ZERO
	ereignis.emit("alles_fertig", {})


func _meldung(nummer: int, text: String, ton: String) -> void:
	ereignis.emit("meldung", {"spieler": nummer, "text": text, "ton": ton})


func _ding_name(teil: String) -> String:
	for schritt in schritte:
		if schritt["teil"] == teil:
			return schritt["ding"]
	return teil


func _winkel(p: Vector2, k: int) -> float:
	return (p - tisch_mitten[k]).angle()


# ---------- Die Zeit läuft (nur beim Chef) ----------

func schritt(delta: float) -> void:
	if phase != "spiel":
		return
	zeit += delta
	for k in tische.size():
		var t: Dictionary = tische[k]
		if t["trocknen"] > 0.0:
			t["trocknen"] = maxf(t["trocknen"] - delta, 0.0)
			if t["trocknen"] == 0.0:
				_schritt_fertig(k)
				if phase != "spiel":
					return
	for nummer in spieler.size():
		var s: Dictionary = spieler[nummer]
		if not _eigene_mumie_fertig(s["name"]):   # eigene Uhr: stoppt, wenn die eigene Mumie fertig ist
			punkte[s["name"]]["zeit"] += delta
		if s["dialog"].is_empty():
			s["position"] = Bewegung.schiebe_raus(s["position"] + s["richtung"] * lauf_tempo * delta, 18.0, RAUM, hindernisse)
		_wickeln(nummer)
		_suche_naechste(nummer)


func _wickeln(nummer: int) -> void:
	var s: Dictionary = spieler[nummer]
	var k: int = s["wickelt"]
	if k < 0:
		return
	var t: Dictionary = tische[k]
	if not t["wickel_aktiv"] or s["position"].distance_to(tisch_mitten[k]) > 240.0:
		s["wickelt"] = -1   # zu weit weg geflogen: nicht mehr am Wickeln
		return
	var neu := _winkel(s["position"], k)
	t["wickel"] += absf(wrapf(neu - s["winkel"], -PI, PI))
	s["winkel"] = neu
	if t["wickel"] >= wickel_runden * TAU:
		t["wickel_aktiv"] = false
		for s2 in spieler:
			if s2["wickelt"] == k:
				s2["wickelt"] = -1
		_schritt_fertig(k)


func _suche_naechste(nummer: int) -> void:
	var s: Dictionary = spieler[nummer]
	s["naechste"] = ""
	var p: Vector2 = s["position"]
	var bester := 75.0
	for teil in stationen:
		var abstand: float = p.distance_to(stationen[teil])
		if abstand < bester:
			bester = abstand
			s["naechste"] = "station:" + teil
	for k in tische.size():
		var abstand := Bewegung.abstand_zu(p, tisch_rect(k))
		if abstand < 60.0 and abstand < bester:
			bester = abstand
			s["naechste"] = "tisch:%d" % k


# ---------- Für die Anzeige ----------

func naechster_schritt(k: int) -> Dictionary:
	var t: Dictionary = tische[k]
	if t["schritt"] >= schritte.size():
		return {}
	return schritte[t["schritt"]]


# Für das Netz: alles, was die Anzeige wissen muss
func stand() -> Dictionary:
	var sp := []
	for s in spieler:
		sp.append({"position": s["position"], "traegt": s["traegt"], "dialog": s["dialog"],
			"wickelt": s["wickelt"], "naechste": s["naechste"]})
	var ti := []
	for t in tische:
		ti.append({"schritt": t["schritt"], "trocknen": t["trocknen"], "wickel": t["wickel"], "wickel_aktiv": t["wickel_aktiv"]})
	return {"phase": phase, "zeit": zeit, "spieler": sp, "tische": ti}


func wende_an(daten: Dictionary) -> void:
	phase = daten["phase"]
	zeit = daten["zeit"]
	for i in daten["spieler"].size():
		spieler[i].merge(daten["spieler"][i], true)
	for k in daten["tische"].size():
		tische[k].merge(daten["tische"][k], true)
