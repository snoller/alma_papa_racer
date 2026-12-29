extends RefCounted
# EIN HAUS voller Mäuse: Löcher, Köttel, Fallen, Deko und die Familie, die aufräumt.
# Hier stehen alle Regeln (ohne Grafik). Online rechnet das der Server, alleine das eigene Gerät.

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!
# ================================================================
var maeuse_am_anfang := 3        # plus zwei pro Person in der Familie
var loecher_am_anfang := 3       # plus eins pro Person
var koettel_am_anfang := 4       # plus eins pro Person
var koettel_lust := 0.06         # wie oft eine Maus irgendwo hinmacht (0 bis 1)
var hoechstens_maeuse := 12
var loch_pause := 26.0           # so oft kommt aus einem offenen Loch eine neue Maus (Sekunden, alleine seltener)
var lappen_haelt := 38.0         # so lange hält ein Lappen, dann ist er durchgeknabbert
var lebendfallen := 3
var totfallen := 3
var deko_kosten := 3             # Taler
var lebend_fang := 0.6           # wie oft eine Maus in die Falle geht, wenn sie vorbeikommt (0 bis 1)
var tot_fang := 0.8
var lauf_tempo := 270.0
var dauer_von := {"lappen": 1.2, "brett": 4.0, "putzen": 1.8, "wischen": 2.4, "falle": 0.9,
	"holen": 0.7, "leeren": 1.6, "deko": 2.0, "freilassen": 0.7, "geh": 0.0}   # Sekunden pro Arbeit
# ================================================================

const LINKS := 110.0             # Hauswände
const RECHTS := 1010.0
const BREIT := 300.0             # ein Zimmer
const LEITER := 560.0
const NACHBAR := 42.0            # über den Zaun ...
const WIESE := 1225.0            # ... oder weit weg auf die Wiese
const ZIMMER := ["Speicher", "Omas Zimmer", "Musikzimmer", "Bad", "Kinderzimmer", "Schlafzimmer", "Küche", "Flur", "Wohnzimmer"]
# Wo man Köttel findet: x, Höhe über dem Boden, Etage (0 = oben), Text
const KOETTEL_ORTE := [
	[190.0, 46.0, 0, "in der Schatztruhe"], [285.0, 34.0, 0, "im alten Koffer"], [372.0, 40.0, 0, "im Weihnachtsschmuck"],
	[455.0, 66.0, 0, "in Omas Gebissglas"], [625.0, 26.0, 0, "im Strickkorb"], [682.0, 44.0, 0, "auf Omas Sessel"],
	[752.0, 62.0, 0, "in der Trompete"], [868.0, 66.0, 0, "auf den Klaviertasten"], [968.0, 48.0, 0, "auf der Trommel"],
	[160.0, 90.0, 1, "auf der Zahnbürste"], [262.0, 38.0, 1, "in der Badewanne"], [375.0, 46.0, 1, "auf der Klobrille"],
	[452.0, 52.0, 1, "im Puppenhaus"], [630.0, 30.0, 1, "in der Bauklotzkiste"], [690.0, 26.0, 1, "im Gummistiefel"],
	[765.0, 52.0, 1, "auf dem Kopfkissen"], [893.0, 10.0, 1, "im Hausschuh"], [968.0, 56.0, 1, "in der Unterhosenschublade"],
	[165.0, 78.0, 2, "im Müsli"], [235.0, 76.0, 2, "in der Butterdose"], [368.0, 82.0, 2, "im Toaster"],
	[448.0, 10.0, 2, "im Turnschuh"], [632.0, 74.0, 2, "im Fahrradhelm"], [688.0, 58.0, 2, "in der Schultasche"],
	[752.0, 42.0, 2, "in der Chipstüte"], [850.0, 46.0, 2, "unter dem Sofakissen"], [970.0, 60.0, 2, "auf der Fernbedienung"]]
const LOCH_ORTE := [[132.0, 0], [330.0, 0], [500.0, 0], [820.0, 0], [990.0, 0], [212.0, 1], [320.0, 1], [505.0, 1],
	[725.0, 1], [840.0, 1], [990.0, 1], [130.0, 2], [300.0, 2], [505.0, 2], [660.0, 2], [800.0, 2], [920.0, 2]]

var familie := 0
var uhr := 0.0
var loecher := []       # {"x", "e", "zu": 0 offen / 1 Lappen / 2 Brett, "uhr"}
var koettel := []       # {"id", "ort"}   (ort = Nummer in KOETTEL_ORTE)
var matsch := []        # {"id", "x", "e"}
var fallen := []        # {"id", "x", "e", "art": "lebend"/"tot", "voll"}
var deko := {}          # Platz (Zimmer * 3 + 0 Wand / 1 Teppich / 2 Girlande) -> 1 schön / 2 angeknabbert
var maeuse := []        # {"id", "x", "e", "ziel", "nach", "pause", "tempo", "uebersehen"}
var leute := {}         # Nummer -> siehe dazu()
var vorrat := {}
var taler := 0
var frei := 0           # freundlich weggebracht
var erledigt := 0       # Totfalle
var rueber := 0         # zum Nachbarn geschmuggelt
var geputzt := 0
var kurve := []         # alle 5 Sekunden: wie sauber es war (für die "Geister" beim Haus des Tages)
var sauber_zeit := -1.0 # wann das Haus zum ersten Mal blitzblank war

var ereignisse := []    # was gerade passiert ist (für Töne, Sprüche und Effekte)
var geaendert := true
var _id := 0
var _z := RandomNumberGenerator.new()


func _init(nr: int, saat: int, anzahl_leute: int) -> void:
	familie = nr
	loch_pause *= 1.0 + 0.6 / anzahl_leute
	_z.seed = saat
	vorrat = {"lebend": lebendfallen, "tot": totfallen}
	var orte := range(LOCH_ORTE.size())
	_mische(orte)
	for i in mini(loecher_am_anfang + anzahl_leute, 9):
		loecher.append({"x": LOCH_ORTE[orte[i]][0], "e": LOCH_ORTE[orte[i]][1], "zu": 0, "uhr": _z.randf_range(8.0, loch_pause)})
	for i in mini(maeuse_am_anfang + 2 * anzahl_leute, hoechstens_maeuse):
		var l: Dictionary = loecher[i % loecher.size()]
		maus_dazu(l["x"], l["e"])
	var plaetze := range(KOETTEL_ORTE.size())
	_mische(plaetze)
	for i in koettel_am_anfang + anzahl_leute:
		_neuer_koettel(plaetze[i])
	ereignisse.clear()


func _mische(liste: Array) -> void:
	for i in range(liste.size() - 1, 0, -1):
		var j := _z.randi_range(0, i)
		var merk = liste[i]
		liste[i] = liste[j]
		liste[j] = merk


func _neue_id() -> int:
	_id += 1
	return _id


func dazu(nr: int, name: String, farbe: int) -> void:
	var platz := 0
	var belegt := leute.values().map(func(p): return p["platz"])
	while platz in belegt:
		platz += 1
	leute[nr] = {"platz": platz, "name": name, "farbe": farbe, "x": 470.0 + platz * 45.0, "e": 2.0, "auftraege": [],
		"arbeit": -1.0, "traegt": false, "blick": 1.0, "laeuft": false, "tipps": 6.0}
	geaendert = true


func weg(nr: int) -> void:
	leute.erase(nr)
	geaendert = true


func _melde(art: String, x: float, e: float, nr := 0, text := "") -> void:
	ereignisse.append({"art": art, "x": x, "e": e, "nr": nr, "text": text})


# =================================================================
#  FRAGEN
# =================================================================

static func zimmer_bei(x: float, e: int) -> int:
	return clampi(e, 0, 2) * 3 + clampi(int((x - LINKS) / BREIT), 0, 2)


func offene_loecher() -> int:
	return loecher.filter(func(l): return l["zu"] == 0).size()


func ist_sauber() -> bool:
	return maeuse.is_empty() and koettel.is_empty() and matsch.is_empty() and offene_loecher() == 0 \
		and not fallen.any(func(f): return f["voll"]) and not leute.values().any(func(p): return p["traegt"])


# 0 = Saustall, 100 = blitzblank
func sauberkeit() -> int:
	var dreck := 0
	for l in loecher:
		dreck += [8, 1, 0][l["zu"]]
	dreck += maeuse.size() * 6 + koettel.size() * 4 + matsch.size() * 5 + fallen.filter(func(f): return f["voll"]).size() * 4
	return 100 if ist_sauber() else mini(int(100.0 * 40.0 / (40.0 + dreck)), 99)


func zimmer_dreckig(zimmer: int) -> bool:
	return koettel.any(func(k): return zimmer_bei(KOETTEL_ORTE[k["ort"]][0], KOETTEL_ORTE[k["ort"]][2]) == zimmer) \
		or matsch.any(func(m): return zimmer_bei(m["x"], m["e"]) == zimmer)


static func deko_x(platz: int) -> float:
	return LINKS + (int(platz / 3.0) % 3) * BREIT + [225.0, 110.0, 190.0][platz % 3]


func _finde(liste: Array, id: int) -> Dictionary:
	for d in liste:
		if d["id"] == id:
			return d
	return {}


# =================================================================
#  AUFTRÄGE
# =================================================================

# Jemand hat etwas angetippt. Gibt es das noch, geht die Figur hin und macht es.
# Arbeitet sie schon, merkt sie sich bis zu drei Aufträge.
func auftrag(nr: int, art: String, daten: Dictionary) -> void:
	if not leute.has(nr):
		return
	var p: Dictionary = leute[nr]
	if art == "tipp":   # "Schneller!"
		if p["arbeit"] >= 0.0 and p["tipps"] >= 1.0:
			p["tipps"] -= 1.0
			p["arbeit"] += 0.16
		return
	if art == "stopp":
		p["auftraege"].clear()
		p["arbeit"] = -1.0
		return
	var a := {"art": art, "wo": int(daten.get("wo", 0)), "x": clampf(float(daten.get("x", 0.0)), 20.0, 1260.0), "e": clampi(int(daten.get("e", 0)), 0, 2)}
	if not is_finite(a["x"]) or not dauer_von.has(art) or not _ort_von(p, a):
		return
	if art == "geh":
		if p["auftraege"].any(func(b): return b["art"] != "geh"):
			return
		p["auftraege"].clear()
	else:
		p["auftraege"] = p["auftraege"].filter(func(b): return b["art"] != "geh")
		if p["auftraege"].any(func(b): return b["art"] == art and b["wo"] == a["wo"] and b["x"] == a["x"]):
			return
		if p["auftraege"].size() >= 3:
			return
	p["auftraege"].append(a)


# Setzt fest, wohin man dafür laufen muss. false = das geht (nicht mehr)
func _ort_von(p: Dictionary, a: Dictionary) -> bool:
	var wo: int = a["wo"]
	match a["art"]:
		"geh":
			if a["e"] < 2:
				a["x"] = clampf(a["x"], LINKS + 20.0, RECHTS - 20.0)
			return true
		"lappen", "brett":
			if wo < 0 or wo >= loecher.size() or loecher[wo]["zu"] >= (1 if a["art"] == "lappen" else 2):
				return false
			a["x"] = loecher[wo]["x"]
			a["e"] = loecher[wo]["e"]
		"putzen":
			var k := _finde(koettel, wo)
			if k.is_empty():
				return false
			a["x"] = KOETTEL_ORTE[k["ort"]][0]
			a["e"] = KOETTEL_ORTE[k["ort"]][2]
		"wischen":
			var m := _finde(matsch, wo)
			if m.is_empty():
				return false
			a["x"] = m["x"]
			a["e"] = m["e"]
		"falle":   # wo: 0 = lebend, 1 = tot
			if vorrat["lebend" if wo == 0 else "tot"] <= 0:
				return false
			a["x"] = clampf(a["x"], LINKS + 25.0, RECHTS - 25.0)
			if absf(a["x"] - LEITER) < 40.0:
				a["x"] = LEITER + (44.0 if a["x"] > LEITER else -44.0)
		"holen", "leeren":
			var f := _finde(fallen, wo)
			if f.is_empty() or (a["art"] == "leeren" and not f["voll"]):
				return false
			if a["art"] == "holen" and f["voll"] and (f["art"] == "tot" or p["traegt"]):
				return false
			a["x"] = f["x"]
			a["e"] = f["e"]
		"freilassen":   # wo: 0 = Wiese, 1 = Nachbar
			a["x"] = WIESE if wo == 0 else NACHBAR
			a["e"] = 2
			return p["traegt"] or p["auftraege"].any(func(b): return b["art"] == "holen")
		"deko":
			if wo < 0 or wo >= 27 or deko.get(wo, 0) == 1 or taler < deko_kosten or zimmer_dreckig(int(wo / 3.0)):
				return false
			a["x"] = deko_x(wo)
			a["e"] = int(wo / 9.0)
	return true


# =================================================================
#  ABLAUF
# =================================================================

func schritt(delta: float) -> void:
	uhr += delta
	if uhr >= kurve.size() * 5.0:
		kurve.append(sauberkeit())
	for nr in leute:
		_bewege_person(nr, delta)
	for l in loecher:
		_loch(l, delta)
	for m in maeuse.duplicate():
		_bewege_maus(m, delta)
	if sauber_zeit < 0.0 and ist_sauber():
		sauber_zeit = uhr
		_melde("sauber", LEITER, 1.0)


# Läuft (über die Leiter) Richtung Ziel. true = angekommen
func _laufe(p: Dictionary, x: float, e: int, delta: float) -> bool:
	var tempo := lauf_tempo * (0.8 if p["traegt"] else 1.0)
	p["laeuft"] = true
	var richtig_hoch: bool = absf(p["e"] - e) < 0.01
	if not richtig_hoch:
		if absf(p["x"] - LEITER) > 2.0 and absf(p["e"] - roundf(p["e"])) < 0.01:
			p["blick"] = signf(LEITER - p["x"])
			p["x"] = move_toward(p["x"], LEITER, tempo * delta)
		else:
			p["x"] = LEITER
			p["e"] = move_toward(p["e"], float(e), tempo / 190.0 * delta)
		return false
	p["e"] = float(e)
	if absf(p["x"] - x) > 2.0:
		p["blick"] = signf(x - p["x"])
		p["x"] = move_toward(p["x"], x, tempo * delta)
		return false
	p["laeuft"] = false
	return true


func _bewege_person(nr: int, delta: float) -> void:
	var p: Dictionary = leute[nr]
	p["tipps"] = minf(p["tipps"] + delta * 7.0, 6.0)
	p["laeuft"] = false
	if p["auftraege"].is_empty():
		p["arbeit"] = -1.0
		return
	var a: Dictionary = p["auftraege"][0]
	if a["art"] == "holen" and p["traegt"] or not _ort_von(p, a):   # hat schon jemand anders erledigt
		p["auftraege"].pop_front()
		p["arbeit"] = -1.0
		return
	if not _laufe(p, a["x"], a["e"], delta):
		p["arbeit"] = -1.0
		return
	if p["arbeit"] < 0.0:
		p["arbeit"] = 0.0
		if a["art"] != "geh":
			_melde("faengt_an", a["x"], a["e"], nr, a["art"])
	p["arbeit"] += delta
	if p["arbeit"] >= dauer_von[a["art"]]:
		p["auftraege"].pop_front()
		p["arbeit"] = -1.0
		_fertig(nr, p, a)


func _fertig(nr: int, p: Dictionary, a: Dictionary) -> void:
	var wo: int = a["wo"]
	match a["art"]:
		"geh":
			return
		"lappen", "brett":
			var fest: bool = a["art"] == "brett"
			loecher[wo]["zu"] = 2 if fest else 1
			loecher[wo]["uhr"] = lappen_haelt * _z.randf_range(0.8, 1.2)
			_verdiene(2 if fest else 1)
			_melde(a["art"], a["x"], a["e"], nr)
		"putzen":
			var k := _finde(koettel, wo)
			koettel.erase(k)
			geputzt += 1
			_verdiene(1)
			_melde("geputzt", a["x"], a["e"], nr, KOETTEL_ORTE[k["ort"]][3])
		"wischen":
			matsch.erase(_finde(matsch, wo))
			geputzt += 1
			_verdiene(1)
			_melde("gewischt", a["x"], a["e"], nr)
		"falle":
			var art := "lebend" if wo == 0 else "tot"
			vorrat[art] -= 1
			fallen.append({"id": _neue_id(), "x": a["x"], "e": a["e"], "art": art, "voll": false})
			_melde("gestellt", a["x"], a["e"], nr, art)
		"holen":
			var f := _finde(fallen, wo)
			vorrat[f["art"]] += 1
			fallen.erase(f)
			p["traegt"] = f["voll"]
			_melde("geholt", a["x"], a["e"], nr, "voll" if f["voll"] else "")
		"leeren":
			var f := _finde(fallen, wo)
			vorrat[f["art"]] += 1
			fallen.erase(f)
			_melde("geleert", a["x"], a["e"], nr)
		"freilassen":
			if not p["traegt"]:
				return
			p["traegt"] = false
			if wo == 0:
				frei += 1
				_verdiene(3)
				_melde("frei", a["x"], a["e"], nr)
			else:
				rueber += 1
				_melde("rueber", a["x"], a["e"], nr)
		"deko":
			taler -= deko_kosten
			deko[wo] = 1
			_melde("deko", a["x"], a["e"], nr)
	geaendert = true


func _verdiene(wie_viel: int) -> void:
	taler += wie_viel


func _loch(l: Dictionary, delta: float) -> void:
	if l["zu"] == 2:
		return
	l["uhr"] -= delta
	if l["uhr"] > 0.0:
		return
	if l["zu"] == 1:   # Lappen durchgeknabbert!
		l["zu"] = 0
		l["uhr"] = 4.0
		_melde("durchgeknabbert", l["x"], l["e"])
		geaendert = true
		return
	l["uhr"] = loch_pause * _z.randf_range(0.75, 1.25)
	if maeuse.size() < hoechstens_maeuse:
		maus_dazu(l["x"], l["e"])


# Ein neues Loch, und Verwandtschaft kommt zu Besuch
func ueberfall() -> void:
	var orte := range(LOCH_ORTE.size())
	_mische(orte)
	for o in orte:
		var x: float = LOCH_ORTE[o][0]
		var e: int = LOCH_ORTE[o][1]
		if not loecher.any(func(l): return l["x"] == x and l["e"] == e):
			loecher.append({"x": x, "e": e, "zu": 0, "uhr": loch_pause})
			for i in clampi(1 + leute.size(), 2, 4):
				maus_dazu(x, e)
			_melde("ueberfall", x, e)
			break
	geaendert = true


# ---------- Mäuse ----------

func maus_dazu(x: float, e: int) -> void:
	maeuse.append({"id": _neue_id(), "x": x, "e": float(e), "ziel": x, "nach": e, "pause": _z.randf_range(0.0, 1.0),
		"tempo": _z.randf_range(75.0, 125.0), "flucht": 0.0, "uebersehen": 0})
	_melde("maus", x, e)
	geaendert = true


func _bewege_maus(m: Dictionary, delta: float) -> void:
	m["flucht"] = maxf(m["flucht"] - delta, 0.0)
	# klettert gerade in der Wand auf eine andere Etage
	if absf(m["e"] - m["nach"]) > 0.01:
		m["e"] = move_toward(m["e"], float(m["nach"]), delta * 0.9)
		return
	var e: int = m["nach"]
	m["e"] = float(e)
	# Menschen in der Nähe? Nichts wie weg!
	if m["flucht"] <= 0.0:
		for p in leute.values():
			if absf(p["e"] - e) < 0.3 and absf(p["x"] - m["x"]) < 62.0 and p["laeuft"]:
				m["flucht"] = 1.1
				m["pause"] = 0.0
				m["ziel"] = clampf(m["x"] + (260.0 if m["x"] > p["x"] else -260.0), LINKS + 18.0, RECHTS - 18.0)
				_melde("quiek", m["x"], e)
				break
	if m["pause"] > 0.0:
		m["pause"] -= delta
		return
	m["x"] = move_toward(m["x"], m["ziel"], m["tempo"] * (2.1 if m["flucht"] > 0.0 else 1.0) * delta)
	if m["flucht"] <= 0.0 and _in_falle(m, e):
		return
	if absf(m["x"] - m["ziel"]) < 1.0:
		_was_nun(m, e)


func _in_falle(m: Dictionary, e: int) -> bool:
	for f in fallen:
		if f["voll"] or f["e"] != e or absf(f["x"] - m["x"]) > 9.0 or m["uebersehen"] == f["id"]:
			continue
		m["uebersehen"] = f["id"]   # geht sie jetzt nicht hinein, läuft sie erst mal vorbei
		if _z.randf() > (lebend_fang if f["art"] == "lebend" else tot_fang):
			return false
		maeuse.erase(m)
		f["voll"] = true
		if f["art"] == "tot":
			erledigt += 1
			matsch.append({"id": _neue_id(), "x": clampf(f["x"] + _z.randf_range(-34.0, 34.0), LINKS + 20.0, RECHTS - 20.0), "e": e})
			_melde("matsch", f["x"], e)
		else:
			_melde("gefangen", f["x"], e)
		geaendert = true
		return true
	return false


# Am Ziel angekommen: Köttel machen? Deko anknabbern? Wohin als Nächstes?
func _was_nun(m: Dictionary, e: int) -> void:
	m["pause"] = _z.randf_range(0.3, 1.6)
	if m["flucht"] > 0.0:
		m["pause"] = 0.2
	var zimmer := zimmer_bei(m["x"], e)
	if _z.randf() < koettel_lust and koettel.size() < 16:
		for versuch in 4:
			var ort := zimmer * 3 + _z.randi_range(0, 2)
			if _neuer_koettel(ort):
				break
	elif _z.randf() < 0.2:
		for platz in range(zimmer * 3, zimmer * 3 + 3):
			if deko.get(platz, 0) == 1:
				deko[platz] = 2
				_melde("geknabbert", deko_x(platz), e)
				geaendert = true
				break
	if _z.randf() < 0.22:
		m["nach"] = clampi(e + (1 if _z.randf() < 0.5 else -1), 0, 2)
		m["uebersehen"] = 0
	m["ziel"] = _z.randf_range(LINKS + 20.0, RECHTS - 20.0)
	# Käse! Manche Mäuse riechen die Fallen
	if _z.randf() < 0.45:
		var lockt := fallen.filter(func(f): return not f["voll"] and f["e"] == m["nach"])
		if not lockt.is_empty():
			var f: Dictionary = lockt[_z.randi_range(0, lockt.size() - 1)]
			m["ziel"] = f["x"]
			m["uebersehen"] = 0


func _neuer_koettel(ort: int) -> bool:
	if koettel.any(func(k): return k["ort"] == ort):
		return false
	koettel.append({"id": _neue_id(), "ort": ort})
	_melde("koettel", KOETTEL_ORTE[ort][0], KOETTEL_ORTE[ort][2], 0, KOETTEL_ORTE[ort][3])
	geaendert = true
	return true


# =================================================================
#  WERTUNG
# =================================================================

# Vier Preise mit je 0 bis 100 Punkten
func wertung(dauer: float) -> Dictionary:
	var spaeter := maeuse.size() + offene_loecher() * 3 + loecher.filter(func(l): return l["zu"] == 1).size() * 2 + int(koettel.size() / 4.0)
	var schoen := 0
	for d in deko.values():
		schoen += 9 if d == 1 else 4
	return {
		"schnell": int(40.0 + 60.0 * (1.0 - sauber_zeit / dauer)) if sauber_zeit >= 0.0 else int(sauberkeit() * 0.4),
		"dauerhaft": maxi(100 - spaeter * 10, 0),
		"nett": clampi(30 + frei * 10 - erledigt * 6 - rueber * 15, 0, 100),
		"schoen": mini(schoen, 100),
		"spaeter": spaeter, "sauber_zeit": sauber_zeit, "frei": frei, "erledigt": erledigt, "rueber": rueber, "geputzt": geputzt, "kurve": kurve.duplicate()}


# =================================================================
#  FÜRS HANDY (über das Netz oder direkt)
# =================================================================

# Alles, was sich selten ändert
func zustand() -> Dictionary:
	var l := {}
	for nr in leute:
		l[nr] = {"platz": leute[nr]["platz"], "name": leute[nr]["name"], "farbe": leute[nr]["farbe"]}
	return {"loecher": loecher.map(func(o): return {"x": o["x"], "e": o["e"], "zu": o["zu"]}), "koettel": koettel.duplicate(true),
		"matsch": matsch.duplicate(true), "fallen": fallen.duplicate(true), "deko": deko.duplicate(), "vorrat": vorrat.duplicate(),
		"taler": taler, "leute": l, "sauber": sauberkeit()}


# Alles, was sich ständig bewegt, als kurze Zahlenreihe: Mäuse, dann Leute
func bewegung() -> PackedFloat32Array:
	var z := PackedFloat32Array([uhr, maeuse.size()])
	for m in maeuse:
		z.append_array(PackedFloat32Array([m["id"], m["x"], m["e"]]))
	for p in leute.values():
		var a: Dictionary = p["auftraege"][0] if not p["auftraege"].is_empty() else {}
		var anteil: float = p["arbeit"] / dauer_von[a["art"]] if p["arbeit"] >= 0.0 and not a.is_empty() and a["art"] != "geh" else -1.0
		z.append_array(PackedFloat32Array([p["platz"], p["x"], p["e"], p["blick"], (1 if p["laeuft"] else 0) | (2 if p["traegt"] else 0),
			anteil, dauer_von.keys().find(a["art"]) if not a.is_empty() else -1, p["auftraege"].size()]))
	return z
