extends Node
# DASSELBE ATELIER AUF MEHREREN GERÄTEN (Autoload "Austausch"). Mit einem vierstelligen Code öffnet man sein Atelier auch woanders.
# Wer keinen Code anlegt, dessen Atelier bleibt nur auf dem eigenen Gerät. Der Dienst dazu: web/ateliers.py
#
# Verschickt wird alles, was zum Atelier gehört, auch das Lookbook (nur die Entwürfe, die Bilder malt das andere Gerät selbst).
# Haben zwei Geräte gleichzeitig gespielt, werden beide Fassungen zusammengeführt: Es geht nichts verloren.
#
# Zum Ausprobieren am Computer:  -- --austausch http://127.0.0.1:9081/bestenliste/atelier

const STUECK := 3000
const LOOKBOOK_MAX := 40
const WARTE := 4.0          # so viele Sekunden nach der letzten Änderung wird gesichert

signal gesichert
signal geaendert            # vom Server kam etwas Neues für das offene Atelier

var fehler := ""
var _schlange := {}         # Nummer vom Atelier -> Zeit bis zum Sichern
var _beschaeftigt := false


static func adresse() -> String:
	var args := OS.get_cmdline_user_args()
	var stelle := args.find("--austausch")
	if stelle >= 0 and stelle + 1 < args.size():
		return args[stelle + 1]
	if OS.has_feature("web"):
		return "%s//%s/bestenliste/atelier" % [JavaScriptBridge.eval("location.protocol"), JavaScriptBridge.eval("location.host")]
	return ""


func _process(delta: float) -> void:
	for id in _schlange.keys():
		_schlange[id] -= delta
		if _schlange[id] <= 0.0 and not _beschaeftigt:
			_schlange.erase(id)
			gleiche_ab(id)
			return


# Etwas hat sich geändert: gleich sichern (falls das Atelier einen Code hat)
func melde(id: String) -> void:
	if Spiel.ateliers.has(id) and Spiel.ateliers[id].has("code"):
		_schlange[id] = WARTE


# Einen Code für dieses Atelier anlegen. Gibt ihn zurück, oder "" (dann steht in "fehler", warum)
func neuer_code(id: String) -> String:
	fehler = ""
	var a: Dictionary = await _frage({"tu": "neu"})
	if not a.has("code"):
		fehler = str(a.get("fehler", "Keine Verbindung."))
		return ""
	var at: Dictionary = Spiel.ateliers[id]
	at["code"] = str(a["code"])
	at["fassung"] = 0
	at["taler_basis"] = 0
	Spiel.schreibe()
	await gleiche_ab(id)
	return at["code"]


# Mit einem Code öffnen. Gibt die Nummer vom Atelier auf diesem Gerät zurück, oder ""
func oeffne(code: String) -> String:
	fehler = ""
	for id in Spiel.ateliers:
		if Spiel.ateliers[id].get("code", "") == code:   # ist schon da
			await gleiche_ab(id)
			return id
	var a: Dictionary = await _frage({"tu": "hole", "code": code, "kennt": -1})
	var fern := _packe_aus(str(a.get("daten", "")))
	if fern.is_empty():
		fehler = str(a.get("fehler", "In diesem Atelier ist noch nichts."))
		return ""
	var id := Spiel.freie_nummer()
	Spiel.ateliers[id] = {"name": str(fern.get("name", "Atelier")), "wer": str(fern.get("wer", "")), "farbe": str(fern.get("farbe", "a3121f")), "stand": Spiel.neuer_stand(), "letzter": {}, "angefangen": {},
		"code": code, "fassung": int(a["fassung"]), "taler_basis": 0}
	_fuehre_zusammen(id, fern)
	Spiel.schreibe()
	return id


# Holen, zusammenführen, sichern. Gibt true zurück, wenn vom Server etwas Neues kam
func gleiche_ab(id: String) -> bool:
	if not Spiel.ateliers.has(id) or not Spiel.ateliers[id].has("code") or adresse().is_empty():
		return false
	if _beschaeftigt:
		_schlange[id] = 1.0   # gleich noch einmal
		return false
	_beschaeftigt = true
	fehler = ""
	var neues := false
	var at: Dictionary = Spiel.ateliers[id]
	for versuch in 4:
		var a: Dictionary = await _frage({"tu": "hole", "code": at["code"], "kennt": at["fassung"]})
		if a.has("fehler") or not a.has("fassung"):
			fehler = str(a.get("fehler", "Keine Verbindung."))
			break
		if a.has("daten"):
			var fern := _packe_aus(str(a["daten"]))
			if not fern.is_empty():
				_fuehre_zusammen(id, fern)
				at["gesichert"] = _abdruck(fern)
				neues = true
			at["fassung"] = int(a["fassung"])
			Spiel.schreibe()
		var inhalt := _sammle(id)
		var fingerabdruck := _abdruck(inhalt)
		if at.get("gesichert", 0) == fingerabdruck and at["fassung"] > 0:
			break   # auf dem Server liegt schon genau das
		var taler := int(at["stand"]["taler"])
		var antwort: Dictionary = await _schicke(at, var_to_bytes(inhalt))
		if antwort.get("veraltet", false):
			continue   # ein anderes Gerät war schneller: noch einmal holen
		if antwort.has("fehler") or not antwort.has("fassung"):
			fehler = str(antwort.get("fehler", "Keine Verbindung."))
			break
		at["fassung"] = int(antwort["fassung"])
		at["gesichert"] = fingerabdruck
		at["taler_basis"] = taler
		at["gesichert_um"] = int(Time.get_unix_time_from_system())
		Spiel.schreibe()
		break
	_beschaeftigt = false
	if not fehler.is_empty():
		_schlange[id] = 30.0   # später noch einmal versuchen
	else:
		gesichert.emit()
	if neues and id == Spiel.aktiv:
		geaendert.emit()
	return neues


# ---------- Was gehört zum Atelier? ----------

# Erkennt, ob zwei Fassungen gleich sind, egal in welcher Reihenfolge alles steht
static func _abdruck(d: Dictionary) -> int:
	return JSON.stringify(d, "", true).hash()


func _sammle(id: String) -> Dictionary:
	var at: Dictionary = Spiel.ateliers[id]
	var buch := {}
	var ordner := Spiel.lookbook_ordner(id)
	if DirAccess.dir_exists_absolute(ordner):
		var namen := Array(DirAccess.get_files_at(ordner)).filter(func(n): return n.ends_with(".json"))
		namen.sort()
		for n in namen.slice(-LOOKBOOK_MAX):
			buch[n.get_basename()] = FileAccess.get_file_as_string(ordner + "/" + n)
	return {"name": at["name"], "wer": at["wer"], "farbe": at["farbe"], "stand": at["stand"], "letzter": at["letzter"], "angefangen": at["angefangen"], "zeiten": at.get("zeiten", {}), "lookbook": buch}


func _packe_aus(daten: String) -> Dictionary:
	if daten.is_empty():
		return {}
	var roh := Marshalls.base64_to_raw(daten).decompress_dynamic(8_000_000, FileAccess.COMPRESSION_GZIP)
	if roh.is_empty():
		return {}
	var d = bytes_to_var(roh)   # kann nur Werte enthalten, keine Programme
	return d if d is Dictionary and d.get("stand") is Dictionary else {}


# Beide Fassungen zusammen: Sterne, Werkstatt und Erfahrung zählen, wo mehr ist. Bei den Talern wird verrechnet, was seit dem letzten Sichern dazukam oder wegging
func _fuehre_zusammen(id: String, fern: Dictionary) -> void:
	var at: Dictionary = Spiel.ateliers[id]
	var hier: Dictionary = at["stand"]
	var dort: Dictionary = fern["stand"]
	hier["taler"] = maxi(int(dort.get("taler", 0)) + int(hier["taler"]) - int(at.get("taler_basis", 0)), 0)
	at["taler_basis"] = int(dort.get("taler", 0))
	for w in ["werkstatt", "maschine", "lampe", "erfahrung", "rekord"]:
		hier[w] = maxi(int(hier[w]), int(dort.get(w, 0)))
	for s in dort.get("sterne", {}):
		hier["sterne"][s] = maxi(int(hier["sterne"].get(s, 0)), int(dort["sterne"][s]))
	# Name, letzter Entwurf und angefangene Aufträge: Es gilt, was zuletzt geändert wurde
	if not at.has("zeiten"):
		at["zeiten"] = {}
	var uhr_hier: Dictionary = at["zeiten"]
	var uhr_dort: Dictionary = fern.get("zeiten", {})
	var fern_angefangen: Dictionary = fern.get("angefangen", {})
	if int(uhr_dort.get("name", 0)) > int(uhr_hier.get("name", 0)):
		for w in ["name", "wer", "farbe"]:
			at[w] = str(fern.get(w, at[w]))
	if int(uhr_dort.get("letzter", 0)) > int(uhr_hier.get("letzter", 0)) or at["letzter"].is_empty():
		_ersetze(at["letzter"], fern.get("letzter", {}))
	for auftrag in fern_angefangen.keys() + uhr_dort.keys():
		if auftrag in ["name", "letzter"] or int(uhr_dort.get(auftrag, 1)) <= int(uhr_hier.get(auftrag, 0)):
			continue
		at["angefangen"].erase(auftrag)   # dort fertig genäht oder neu angefangen
		if fern_angefangen.has(auftrag):
			at["angefangen"][auftrag] = fern_angefangen[auftrag].duplicate(true)
	for w in uhr_dort:
		uhr_hier[w] = maxi(int(uhr_hier.get(w, 0)), int(uhr_dort[w]))
	var ordner := Spiel.lookbook_ordner(id)
	DirAccess.make_dir_recursive_absolute(ordner)
	var buch: Dictionary = fern.get("lookbook", {})
	for n in buch:
		if str(n).is_valid_int() and not FileAccess.file_exists("%s/%s.json" % [ordner, n]):
			var f := FileAccess.open("%s/%s.json" % [ordner, n], FileAccess.WRITE)
			f.store_string(str(buch[n]))
	if id == Spiel.aktiv:
		Spiel.waehle(id, false)


func _ersetze(ziel: Dictionary, quelle: Dictionary) -> void:
	ziel.clear()
	ziel.merge(quelle.duplicate(true))


# ---------- Über die Leitung ----------

func _schicke(at: Dictionary, inhalt: PackedByteArray) -> Dictionary:
	var daten := Marshalls.raw_to_base64(inhalt.compress(FileAccess.COMPRESSION_GZIP))
	var von := ceili(daten.length() / float(STUECK))
	var paket := "%d-%d" % [Time.get_ticks_usec(), randi()]
	var a := {}
	for i in von:
		a = await _frage({"tu": "teil", "code": at["code"], "basis": at["fassung"], "paket": paket, "nr": i, "von": von, "daten": daten.substr(i * STUECK, STUECK)})
		if a.has("fehler") or a.has("veraltet"):
			break
	return a


func _frage(was: Dictionary) -> Dictionary:
	if adresse().is_empty():
		return {"fehler": "Das geht nur im Browser."}
	var anfrage := HTTPRequest.new()
	anfrage.timeout = 12.0
	anfrage.accept_gzip = false
	add_child(anfrage)
	if anfrage.request(adresse(), ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(was)) != OK:
		anfrage.queue_free()
		return {"fehler": "Keine Verbindung."}
	var e: Array = await anfrage.request_completed
	anfrage.queue_free()
	var a = JSON.parse_string((e[3] as PackedByteArray).get_string_from_utf8())
	return a if a is Dictionary else {"fehler": "Keine Verbindung."}
