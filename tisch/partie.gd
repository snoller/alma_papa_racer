extends RefCounted
# EIN FAMILIENESSEN: Wer isst, wer spickt heimlich aufs Handy, wer wird erwischt, welche Ausnahme gilt?
# Alle Regeln stehen hier (ohne Grafik). Online rechnet das der Server, alleine das eigene Gerät.
# Nachrichten an die Handys gehen über das Signal "sende" (an 0 = alle).

signal sende(an: int, art: String, daten: Dictionary)

const KISkript := preload("res://ki.gd")

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
const GAENGE := ["Suppe", "Spaghetti", "Eis"]
var gang_dauer := 60.0           # Sekunden pro Gang
var happen := 3.2                # so viel Prozent vom Teller schafft ein "Happs!"
var portionen := 2               # danach ist man satt
var teller_punkte := 35
var brav_punkte := 50           # Bonus für einen ganzen Gang ohne heimliches Handy
var handy_punkte := 2.5          # pro Sekunde heimliches Handy ...
var handy_mehr := 1.1            # ... und jede Sekunde wird es so viel mehr
var herz_punkte := 2
var nachricht_punkte := 15       # wenn man eine neue Nachricht schnell liest
var erwischt_minus := 10
var petz_punkte := 20            # für den, der jemanden erwischt
var falsch_minus := 8            # wenn man jemanden zu Unrecht beschuldigt
var korb_zeit := 10.0            # so lange liegt das Handy nach dem Erwischen im Körbchen
var ausnahme_punkte := 40        # genehmigte Ausnahme nur für mich
var ausnahme_alle_punkte := 25   # genehmigte Ausnahme für alle
var erlaubt_zeit := 12.0         # so lange darf man dann ganz offiziell ans Handy
var stimm_punkte := 5            # wer mit der Mehrheit stimmt
var antraege_pro_gang := 3       # so oft tagt der Familienrat pro Gang (jeder darf einmal)
var rat_zeit := 25.0
var oma_warnt := 0.95            # so lange hebt Oma erst den Kopf, bevor sie guckt
var oma_guckt := 1.5
const GAST_NAMEN := [["Onkel Bert", 2], ["Tante Inge", 9], ["Cousin Kalle", 6], ["Opa Kurt", 8], ["Cousine Pia", 5],
	["Tante Uschi", 0], ["Onkel Rolf", 4], ["Cousine Mia", 3], ["Cousin Tim", 7]]   # Name und Aussehen (0 bis 9)
# ================================================================

const HOECHSTENS := 10
const VORLAUF := 4.0
const PAUSE := 6.0               # zwischen den Gängen

var phase := "lobby"             # lobby -> spiel -> ergebnis -> lobby
var spieler := {}                # Nummer -> {"name", "farbe", "siege", "dabei", "platz"}
var computer_gaeste := 2
var tisch := []                  # alle am Tisch, siehe _neuer_gast()
var gang := 0
var uhr := 0.0                   # läuft in jedem Gang von vorne (negativ: gleich geht es los)
var antrag := {}                 # {"platz", "text", "alle", "uhr", "stimmen", "fertig"}
var antraege := 0                # wie viele es in diesem Gang schon gab
var regeln := []                 # genehmigte Ausnahmen
var oma := {"wen": -1, "phase": 0, "uhr": 3.0}   # phase: 0 isst, 1 hebt den Kopf, 2 guckt, 3 ist kurz weg
var dunkel := 0.0                # Stromausfall!
var _klingel_uhr := 9.0
var _klingel_reihe := []
var _ereignis_uhr := 30.0


# ---------- Wer spielt mit? ----------

func dazu(nr: int, name: String, farbe: int, gemerkt) -> void:
	spieler[nr] = {"name": name, "farbe": farbe, "siege": gemerkt["siege"] if gemerkt is Dictionary else 0, "dabei": false, "platz": -1}


# Gibt zurück, was man sich für die Rückkehr merken soll
func weg(nr: int) -> Dictionary:
	var s: Dictionary = spieler[nr]
	spieler.erase(nr)
	if phase == "spiel" and s["dabei"]:   # ein Computer isst den Teller leer
		var g: Dictionary = tisch[s["platz"]]
		g["nr"] = 0
		g["kopf"] = _neuer_kopf()
		_handy_weg(g)
		sende.emit(0, "gegangen", {"platz": s["platz"]})
	return {"siege": s["siege"]}


func info() -> Dictionary:
	var l := {}
	for nr in spieler:
		l[nr] = spieler[nr].duplicate()
	return {"phase": phase, "computer": computer_gaeste, "spieler": l}


func wunsch(nr: int, was: String, wert: int, ist_chef: bool) -> void:
	match was:
		"farbe":
			spieler[nr]["farbe"] = posmod(wert, 10)
		"computer":
			if ist_chef and phase == "lobby":
				computer_gaeste = clampi(wert, 0, GAST_NAMEN.size())
		"start":
			if ist_chef and phase != "spiel":
				start()
		"lobby":
			if ist_chef and phase == "ergebnis":
				zur_lobby()


func zur_lobby() -> void:
	phase = "lobby"
	tisch.clear()
	for s in spieler.values():
		s["dabei"] = false
	sende.emit(0, "lobby", {})


func _neuer_kopf():
	var kopf = KISkript.new()
	kopf.mut = randf_range(0.2, 0.9)
	kopf.adlerauge = randf_range(0.15, 0.6)
	return kopf


func _neuer_gast(nr: int, name: String, farbe: int) -> Dictionary:
	return {"nr": nr, "name": name, "farbe": farbe, "kopf": null, "punkte": 0, "teller": 0.0, "geschafft": 0, "kaut": 0.0,
		"handy": -1.0, "verdient": 0.0, "korb": 0.0, "erlaubt": 0.0, "sperre": 0.0, "nachricht": 0.0, "herz": 0.0, "beantragt": false, "brav": true,
		# für die Preise am Ende
		"heimlich": 0, "erwischt": 0, "gepetzt": 0, "genehmigt": 0, "gegessen": 0, "bravs": 0}


func start() -> void:
	if spieler.is_empty():
		return
	phase = "spiel"
	tisch.clear()
	regeln.clear()
	antrag = {}
	var nummern := spieler.keys()
	nummern.shuffle()
	for nr in nummern:
		spieler[nr]["platz"] = tisch.size()
		spieler[nr]["dabei"] = true
		tisch.append(_neuer_gast(nr, spieler[nr]["name"], spieler[nr]["farbe"]))
	# Computer-Gäste: so viele wie gewünscht, aber mindestens zu dritt und höchstens zehn am Tisch
	var namen := GAST_NAMEN.duplicate()
	namen.shuffle()
	var dazu_gaeste := clampi(computer_gaeste, maxi(3 - tisch.size(), 0), mini(HOECHSTENS - tisch.size(), namen.size()))
	for i in dazu_gaeste:
		var g := _neuer_gast(0, namen[i][0], namen[i][1])
		g["kopf"] = _neuer_kopf()
		tisch.append(g)
	gang = 0
	_neuer_gang(VORLAUF)
	for nr in spieler:
		sende.emit(nr, "spiel", {"platz": spieler[nr]["platz"], "gaeste": _gaeste(), "gang": gang, "uhr": uhr, "gang_dauer": gang_dauer})


func _gaeste() -> Array:
	return tisch.map(func(g): return {"nr": g["nr"], "name": g["name"], "farbe": g["farbe"]})


func _neuer_gang(vorlauf: float) -> void:
	uhr = -vorlauf
	antraege = 0
	antrag = {}
	dunkel = 0.0
	oma = {"wen": -1, "phase": 0, "uhr": randf_range(2.0, 4.0)}
	_klingel_uhr = randf_range(5.0, 9.0)
	_ereignis_uhr = randf_range(22.0, 38.0)
	for g in tisch:
		_handy_weg(g)
		g.merge({"teller": 0.0, "geschafft": 0, "korb": 0.0, "erlaubt": 0.0, "nachricht": 0.0, "beantragt": false, "brav": true}, true)


# =================================================================
#  WAS MAN TUN KANN
# =================================================================

func befehl(nr: int, art: String, daten: Dictionary) -> void:
	if phase == "spiel" and spieler.has(nr) and spieler[nr]["dabei"]:
		tue(spieler[nr]["platz"], art, daten)


func tue(platz: int, art: String, daten: Dictionary) -> void:
	var g: Dictionary = tisch[platz]
	if art == "stimme":
		if not antrag.is_empty() and not antrag["fertig"] and platz != antrag["platz"] and not antrag["stimmen"].has(platz):
			antrag["stimmen"][platz] = bool(daten.get("ja", false))
			sende.emit(0, "gestimmt", {"platz": platz})
		return
	if art == "handy" and not daten.get("an", false):
		_handy_weg(g)
		return
	if uhr < 0.0 or not antrag.is_empty():   # Pause oder Familienrat
		return
	match art:
		"happs":
			if g["kaut"] <= 0.0 and g["handy"] < 0.0 and g["geschafft"] < portionen:
				g["kaut"] = 0.26
				g["teller"] += happen
				if g["teller"] >= 100.0:
					g["teller"] = 0.0
					g["geschafft"] += 1
					g["gegessen"] += 1
					g["punkte"] += teller_punkte
					_alle("teller", {"platz": platz, "satt": g["geschafft"] >= portionen})
		"handy":
			if g["handy"] < 0.0 and g["korb"] <= 0.0:
				g["handy"] = 0.0
				g["verdient"] = 0.0
				if g["erlaubt"] <= 0.0:
					g["brav"] = false
		"herz":
			if g["handy"] >= 0.0 and g["herz"] <= 0.0:
				g["herz"] = 0.2
				g["verdient"] += herz_punkte
		"petz":
			_petze(platz, int(daten.get("platz", -1)))
		"antrag":
			var text := sauberer_text(str(daten.get("text", "")))
			if not g["beantragt"] and antraege < antraege_pro_gang and text.length() >= 3 and uhr < gang_dauer - 3.0:
				g["beantragt"] = true
				antraege += 1
				for a in tisch:   # Familienrat: alle Handys weg!
					_handy_weg(a)
				antrag = {"platz": platz, "text": text, "alle": bool(daten.get("alle", false)), "uhr": rat_zeit, "stimmen": {}, "fertig": false}
				for a in tisch:   # Computer überlegen auch erst mal
					if a["kopf"] != null:
						a["kopf"]._denkt = randf_range(2.0, 6.0)
				_alle("antrag", {"platz": platz, "text": text, "alle": antrag["alle"], "zeit": rat_zeit, "waehler": _wie_viele_stimmen()})


static func sauberer_text(t: String) -> String:
	var aus := ""
	for z in t.strip_edges().left(80):
		if z.unicode_at(0) >= 32:
			aus += z
	return aus


func _alle(art: String, daten: Dictionary) -> void:
	sende.emit(0, art, daten)


# Handy wegstecken: erst jetzt sind die Punkte sicher
func _handy_weg(g: Dictionary) -> void:
	if g["handy"] >= 0.0:
		g["punkte"] += int(g["verdient"])
		if g["erlaubt"] <= 0.0:
			g["heimlich"] += int(g["verdient"])
	g["handy"] = -1.0
	g["verdient"] = 0.0


func _petze(wer: int, wen: int) -> void:
	var g: Dictionary = tisch[wer]
	if wen < 0 or wen >= tisch.size() or wen == wer or g["sperre"] > 0.0:
		return
	var o: Dictionary = tisch[wen]
	g["sperre"] = 1.5
	if o["handy"] >= 0.0 and o["erlaubt"] <= 0.0:
		g["punkte"] += petz_punkte
		g["gepetzt"] += 1
		_erwischt(wen, wer)
	else:
		g["sperre"] = 4.0
		g["punkte"] -= falsch_minus
		_alle("falsch", {"wer": wer, "wen": wen, "minus": falsch_minus})


# von: Platz des Petzers oder -1 für Oma
func _erwischt(platz: int, von: int) -> void:
	var g: Dictionary = tisch[platz]
	var weg_punkte := int(g["verdient"])
	g["handy"] = -1.0
	g["verdient"] = 0.0
	g["korb"] = korb_zeit
	g["punkte"] -= erwischt_minus
	g["erwischt"] += 1
	_alle("erwischt", {"platz": platz, "von": von, "weg": weg_punkte + erwischt_minus, "plus": petz_punkte})


# =================================================================
#  ABLAUF
# =================================================================

func schritt(delta: float) -> void:
	if phase != "spiel":
		return
	if not antrag.is_empty():   # solange der Familienrat tagt, steht die Zeit still
		_familienrat(delta)
		return
	uhr += delta
	if uhr < 0.0:
		return
	dunkel = maxf(dunkel - delta, 0.0)
	for platz in tisch.size():
		var g: Dictionary = tisch[platz]
		for was in ["kaut", "korb", "erlaubt", "sperre", "nachricht", "herz"]:
			g[was] = maxf(g[was] - delta, 0.0)
		if g["kopf"] != null:
			g["kopf"].schritt(self, platz, delta)
			if not antrag.is_empty():
				return
		if g["handy"] >= 0.0:
			g["handy"] += delta
			g["verdient"] += (handy_punkte + handy_mehr * minf(g["handy"], 8.0)) * delta
			if g["nachricht"] > 0.0 and g["handy"] > 0.7:
				g["nachricht"] = 0.0
				g["verdient"] += nachricht_punkte
				if g["nr"] > 0:
					sende.emit(g["nr"], "gelesen", {"plus": nachricht_punkte})
	_oma(delta)
	_klingel(delta)
	_ereignis_uhr -= delta
	if _ereignis_uhr <= 0.0:
		_ereignis_uhr = 999.0
		if gang > 0 and randf() < 0.55:
			dunkel = 9.0
			_alle("dunkel", {})
		else:
			oma = {"wen": -1, "phase": 3, "uhr": 9.0}
			_alle("oma_weg", {})
	if uhr >= gang_dauer:
		_gang_ende()


# Oma isst, hebt den Kopf (Warnung!), guckt jemanden an, manchmal gleich noch den Nächsten
func _oma(delta: float) -> void:
	oma["uhr"] -= delta
	if oma["phase"] == 2 and oma["wen"] >= 0:
		var g: Dictionary = tisch[oma["wen"]]
		if g["handy"] >= 0.0 and g["erlaubt"] <= 0.0:
			_erwischt(oma["wen"], -1)
			oma["uhr"] = 1.2
	if oma["uhr"] > 0.0:
		return
	match oma["phase"]:
		0, 3:
			oma = {"wen": _wen_guckt_oma_an(), "phase": 1, "uhr": oma_warnt}
			_alle("oma", {"wen": oma["wen"]})
		1:
			oma["phase"] = 2
			oma["uhr"] = oma_guckt
		2:
			if randf() < 0.35 and tisch.size() > 2:
				oma = {"wen": _wen_guckt_oma_an(), "phase": 1, "uhr": oma_warnt}
				_alle("oma", {"wen": oma["wen"]})
			else:
				oma = {"wen": -1, "phase": 0, "uhr": randf_range(2.2, 5.5 - gang * 0.8)}


func _wen_guckt_oma_an() -> int:
	# Wer lange am Handy hängt, fällt eher auf
	var lose := []
	for i in tisch.size():
		if i == oma["wen"]:
			continue
		for n in 2 + (3 if tisch[i]["handy"] > 1.5 else 0):
			lose.append(i)
	return lose.pick_random()


# Bzzz! Bei jemandem kommt eine Nachricht an
func _klingel(delta: float) -> void:
	_klingel_uhr -= delta
	if _klingel_uhr > 0.0:
		return
	_klingel_uhr = randf_range(5.0, 9.0) * clampf(4.0 / tisch.size(), 0.45, 1.0)
	if _klingel_reihe.is_empty():
		_klingel_reihe = range(tisch.size())
		_klingel_reihe.shuffle()
	var platz: int = _klingel_reihe.pop_back()
	if platz >= tisch.size() or tisch[platz]["korb"] > 0.0:
		return
	var g: Dictionary = tisch[platz]
	g["nachricht"] = 6.0
	if randf() < 0.22:   # Stummschalten vergessen!
		_alle("laut", {"platz": platz})
	if g["nr"] > 0:
		sende.emit(g["nr"], "klingel", {"zeit": 6.0})


# Über Ausnahmen entscheiden die Menschen am Tisch. Computer-Gäste stimmen nur ab, wenn sonst niemand da ist.
func _darf_stimmen(platz: int) -> bool:
	if platz == antrag["platz"]:
		return false
	for i in tisch.size():
		if i != antrag["platz"] and tisch[i]["kopf"] == null:
			return tisch[platz]["kopf"] == null
	return true


func _wie_viele_stimmen() -> int:
	return range(tisch.size()).filter(_darf_stimmen).size()


func _familienrat(delta: float) -> void:
	antrag["uhr"] -= delta
	for i in tisch.size():
		if tisch[i]["kopf"] != null and _darf_stimmen(i):
			tisch[i]["kopf"].stimme(self, i, delta)
	if antrag["fertig"]:
		if antrag["uhr"] <= 0.0:
			antrag = {}
		return
	if antrag["uhr"] > 0.0 and antrag["stimmen"].size() < _wie_viele_stimmen():
		return
	# Auszählen: mehr Ja als Nein = genehmigt
	antrag["fertig"] = true
	antrag["uhr"] = 4.5
	var ja: int = antrag["stimmen"].values().count(true)
	var nein: int = antrag["stimmen"].values().count(false)
	var genehmigt := ja > nein
	var g: Dictionary = tisch[antrag["platz"]]
	var plus := 0
	if genehmigt:
		plus = ausnahme_alle_punkte if antrag["alle"] else ausnahme_punkte
		g["punkte"] += plus
		g["genehmigt"] += 1
		regeln.append(antrag["text"])
		for i in tisch.size():
			if antrag["alle"] or i == antrag["platz"]:
				tisch[i]["erlaubt"] = erlaubt_zeit
				tisch[i]["korb"] = 0.0
	for i in antrag["stimmen"]:
		if antrag["stimmen"][i] == genehmigt and ja + nein > 1:
			tisch[i]["punkte"] += stimm_punkte
	_alle("urteil", {"platz": antrag["platz"], "text": antrag["text"], "alle": antrag["alle"], "genehmigt": genehmigt, "ja": ja, "nein": nein,
		"plus": plus, "stimmen": antrag["stimmen"].duplicate(), "zeit": 4.5})


func _gang_ende() -> void:
	var brave := []
	for i in tisch.size():
		_handy_weg(tisch[i])
		if tisch[i]["brav"]:
			tisch[i]["punkte"] += brav_punkte
			tisch[i]["bravs"] += 1
			brave.append(i)
	gang += 1
	if gang < GAENGE.size():
		_neuer_gang(PAUSE)
		_alle("gang", {"gang": gang, "uhr": uhr, "brave": brave, "plus": brav_punkte})
		return
	phase = "ergebnis"
	var tabelle := tisch.map(func(g): return {"nr": g["nr"], "name": g["name"], "farbe": g["farbe"], "punkte": g["punkte"], "preise": []})
	# Preise: wer war worin am besten?
	for p in [["heimlich", "Handy-Ninja"], ["gepetzt", "Adlerauge"], ["genehmigt", "Beste Ausrede"], ["bravs", "Musterkind"], ["gegessen", "Vielfraß"], ["erwischt", "Pechvogel"]]:
		var bester := 0
		for i in tisch.size():
			if tisch[i][p[0]] > tisch[bester][p[0]]:
				bester = i
		if tisch[bester][p[0]] > 0:
			tabelle[bester]["preise"].append(p[1])
	tabelle.sort_custom(func(a, b): return a["punkte"] > b["punkte"])
	for s in spieler:
		if s == tabelle[0]["nr"]:
			spieler[s]["siege"] += 1
	_alle("ergebnis", {"tabelle": tabelle, "regeln": regeln.duplicate()})


# Was sich ständig ändert, als kurze Zahlenreihe (darf auch mal verloren gehen)
func schnell(nr: int) -> PackedFloat32Array:
	if phase != "spiel" or not spieler.has(nr) or not spieler[nr]["dabei"]:
		return PackedFloat32Array()
	var ich: Dictionary = tisch[spieler[nr]["platz"]]
	var z := PackedFloat32Array([uhr, gang, oma["wen"], oma["phase"], dunkel, ich["verdient"], ich["nachricht"], ich["sperre"],
		1 if ich["beantragt"] or antraege >= antraege_pro_gang else 0])
	for g in tisch:
		z.append_array(PackedFloat32Array([g["punkte"], g["teller"], g["geschafft"], g["handy"], g["korb"], g["erlaubt"], 1 if g["kaut"] > 0.0 else 0]))
	return z
